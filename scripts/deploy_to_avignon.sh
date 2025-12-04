#!/bin/bash

# =================================================================
# Script de Despliegue y Ejecución para Avignon
#
# Uso: ./deploy_to_avignon.sh
#
# Este script automatiza los siguientes pasos:
# 1. Comprime el proyecto en un archivo .tar.gz.
# 2. Sube el archivo al clúster Avignon.
# 3. Se conecta por SSH para:
#    a. Descomprimir el proyecto.
#    b. Lanzar el trabajo de compilación (build.sh).
#    c. Lanzar el trabajo de benchmark (benchmark_avignon.sh)
#       que se ejecutará solo si la compilación tiene éxito.
# =================================================================

set -e

# --- Configuración ---
AVIGNON_USER="a0525972"
AVIGNON_HOST="avignon.lab.inf.uc3m.es"
REMOTE_PROJECT_DIR="~/render_project_avignon"
LOCAL_PROJECT_DIR=$(pwd)
TARBALL_NAME="render-project.tar.gz"

# Colores para la salida
GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
NC='\033[0m'

echo -e "${BLUE}--- Iniciando despliegue en Avignon ---${NC}"

# 1. Limpiar y Comprimir el proyecto
echo "1. Comprimiendo el proyecto en '${TARBALL_NAME}'..."
rm -f "${TARBALL_NAME}"
tar --exclude-from=.gitignore \
    --exclude='*.tar.gz' \
    --exclude='build' \
    --exclude='out' \
    --exclude='*results' \
    --exclude='cmake-build-debug' \
    --exclude='.git' \
    --exclude='.vscode' \
    --exclude='.devcontainer' \
    -czf "${TARBALL_NAME}" .
echo -e "${GREEN}✓ Proyecto comprimido.${NC}"

# 2. Subir el proyecto a Avignon
echo -e "\n2. Subiendo '${TARBALL_NAME}' a ${AVIGNON_USER}@${AVIGNON_HOST}..."
scp "${TARBALL_NAME}" "${AVIGNON_USER}@${AVIGNON_HOST}:~/"
echo -e "${GREEN}✓ Archivo subido con éxito.${NC}"

# 3. Conectar, descomprimir y lanzar trabajos
echo -e "\n3. Conectando a Avignon para ejecutar los trabajos..."
ssh "${AVIGNON_USER}@${AVIGNON_HOST}" << 'EOF'
    set -euxo pipefail
    
    REMOTE_PROJECT_DIR="$HOME/render_project_avignon"
    TARBALL_NAME="render-project.tar.gz"

    echo "--- Conectado a Avignon ---"
    
    # Limpiar directorio anterior y crearlo de nuevo
    echo "Limpiando directorio remoto anterior (si existe)..."
    rm -rf "${REMOTE_PROJECT_DIR}"
    mkdir -p "${REMOTE_PROJECT_DIR}"
    
    # Descomprimir
    echo "Descomprimiendo proyecto en el directorio remoto..."
    tar -xzf "${TARBALL_NAME}" -C "${REMOTE_PROJECT_DIR}"
    cd "${REMOTE_PROJECT_DIR}"
    
    # Dar permisos de ejecución
    chmod +x build.sh scripts/avignon/benchmark_avignon.sh
    
    # Lanzar trabajo de compilación
    echo "Lanzando trabajo de compilación (build.sh)..."
    BUILD_JOB_ID=$(sbatch --parsable build.sh)
    echo "Trabajo de compilación enviado con ID: $BUILD_JOB_ID"
    
    # Lanzar trabajo de benchmark con dependencia
    echo "Lanzando trabajo de benchmark (benchmark_avignon.sh)..."
    BENCHMARK_JOB_ID=$(sbatch --parsable --dependency=afterok:$BUILD_JOB_ID scripts/avignon/benchmark_avignon.sh)
    echo "Trabajo de benchmark enviado con ID: $BENCHMARK_JOB_ID"
    
    echo "--- Desconectando de Avignon ---"
EOF

# 4. Instrucciones finales
echo -e "\n${GREEN}✓ Proceso de despliegue completado.${NC}"
echo -e "${YELLOW}--- Pasos a seguir ---${NC}"
echo "1. Conéctate a Avignon para monitorizar los trabajos:"
echo -e "   ${BLUE}ssh ${AVIGNON_USER}@${AVIGNON_HOST}${NC}"
echo ""
echo "2. Una vez dentro, comprueba el estado de tus trabajos con:"
echo -e "   ${BLUE}squeue -u ${AVIGNON_USER}${NC}"
echo "   (El trabajo de benchmark aparecerá como 'PD' (Pending) con dependencia (Dependency) hasta que la compilación termine)"
echo ""
echo "3. Cuando los trabajos terminen, los resultados estarán en el clúster, en la carpeta:"
echo -e "   ${BLUE}${REMOTE_PROJECT_DIR}/avignon_benchmark_results/${NC}"
echo ""
echo "4. Para descargar los resultados a tu máquina local, ejecuta desde ${YELLOW}TU TERMINAL LOCAL${NC} (no desde Avignon):"
echo -e "   ${BLUE}scp -r ${AVIGNON_USER}@${AVIGNON_HOST}:${REMOTE_PROJECT_DIR}/avignon_benchmark_results ./${NC}"

