#!/bin/bash

# =================================================================
# Script de Despliegue y Ejecución para Avignon
#
# Este script automatiza el despliegue del proyecto render-par
# al clúster Avignon y lanza los trabajos de compilación y benchmark.
#
# Uso: ./scripts/avignon/deploy_to_avignon.sh [usuario]
#
# Ejemplo: ./scripts/avignon/deploy_to_avignon.sh a0525972
# =================================================================

set -e

# --- Configuración ---
AVIGNON_USER="${1:-a0525972}"  # Usuario por defecto o pasado como argumento
AVIGNON_HOST="avignon.lab.inf.uc3m.es"
REMOTE_PROJECT_DIR="~/render_project_avignon"
LOCAL_PROJECT_DIR=$(pwd)
TARBALL_NAME="render-project.tar.gz"

# Colores para la salida
GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m'

echo -e "${BLUE}==================================================================="
echo "    DESPLIEGUE DE RENDER-PAR A AVIGNON"
echo "===================================================================${NC}"
echo ""
echo "Usuario: ${AVIGNON_USER}"
echo "Host: ${AVIGNON_HOST}"
echo "Directorio remoto: ${REMOTE_PROJECT_DIR}"
echo ""

# 1. Limpiar y Comprimir el proyecto
echo -e "${YELLOW}1. Comprimiendo el proyecto...${NC}"
rm -f "${TARBALL_NAME}"
tar --exclude-from=.gitignore \
    --exclude='*.tar.gz' \
    --exclude='build' \
    --exclude='out' \
    --exclude='*results*' \
    --exclude='cmake-build-*' \
    --exclude='.git' \
    --exclude='.vscode' \
    --exclude='.devcontainer' \
    --exclude='comparison_results' \
    --exclude='image-diff' \
    -czf "${TARBALL_NAME}" .

echo -e "${GREEN}✓ Proyecto comprimido ($(du -h ${TARBALL_NAME} | cut -f1))${NC}"

# 2. Subir el proyecto a Avignon
echo ""
echo -e "${YELLOW}2. Subiendo proyecto a Avignon...${NC}"
scp "${TARBALL_NAME}" "${AVIGNON_USER}@${AVIGNON_HOST}:~/"
echo -e "${GREEN}✓ Archivo subido${NC}"

# 3. Conectar y preparar en Avignon
echo ""
echo -e "${YELLOW}3. Preparando entorno en Avignon...${NC}"
ssh "${AVIGNON_USER}@${AVIGNON_HOST}" << 'EOF'
    set -e
    
    REMOTE_PROJECT_DIR="$HOME/render_project_avignon"
    TARBALL_NAME="render-project.tar.gz"

    echo "--- Conectado a Avignon ---"
    
    # Limpiar directorio anterior
    rm -rf "${REMOTE_PROJECT_DIR}"
    mkdir -p "${REMOTE_PROJECT_DIR}"
    
    # Descomprimir
    echo "Descomprimiendo proyecto..."
    tar -xzf "${TARBALL_NAME}" -C "${REMOTE_PROJECT_DIR}"
    cd "${REMOTE_PROJECT_DIR}"
    
    # Crear directorios necesarios
    mkdir -p logs results
    
    # Dar permisos de ejecución a scripts
    chmod +x "scripts practica 2/avignon/"*.sh 2>/dev/null || true
    chmod +x scripts/avignon/*.sh 2>/dev/null || true
    chmod +x scripts/*.sh 2>/dev/null || true
    
    echo "--- Preparación completada ---"
    echo "Contenido del proyecto:"
    ls -la
EOF

echo -e "${GREEN}✓ Entorno preparado${NC}"

# 4. Instrucciones para el usuario
echo ""
echo -e "${BLUE}==================================================================="
echo "                    DESPLIEGUE COMPLETADO"
echo "===================================================================${NC}"
echo ""
echo -e "${YELLOW}SIGUIENTE PASO - Conectar a Avignon y lanzar trabajos:${NC}"
echo ""
echo -e "  ${BLUE}ssh ${AVIGNON_USER}@${AVIGNON_HOST}${NC}"
echo ""
echo "Una vez conectado, ejecutar:"
echo ""
echo "  cd ~/render_project_avignon"
echo ""
echo -e "${YELLOW}Para COMPILAR:${NC}"
echo "  sbatch -p stan 'scripts practica 2/avignon/build_avignon.sh'"
echo ""
echo -e "${YELLOW}Para BENCHMARK COMPLETO (después de compilar):${NC}"
echo "  sbatch -p stan --dependency=afterok:<JOB_ID_BUILD> 'scripts practica 2/avignon/benchmark_completo.sh'"
echo ""
echo -e "${YELLOW}Para BENCHMARKS INDIVIDUALES:${NC}"
echo "  sbatch -p stan 'scripts practica 2/avignon/bench_hilos.sh'"
echo "  sbatch -p stan 'scripts practica 2/avignon/bench_part.sh'"
echo "  sbatch -p stan 'scripts practica 2/avignon/bench_grano.sh'"
echo ""
echo -e "${YELLOW}Para ver estado de trabajos:${NC}"
echo "  squeue -u ${AVIGNON_USER}"
echo ""
echo -e "${YELLOW}Para ver características del nodo stan:${NC}"
echo "  srun -p stan lscpu"
echo ""

# Limpiar tarball local
rm -f "${TARBALL_NAME}"
