#!/bin/bash

# =================================================================
# Script de Despliegue para Avignon - Práctica 2
#
# Este script automatiza el despliegue del proyecto render-par
# al clúster Avignon.
#
# Uso: ./deploy_to_avignon.sh [usuario]
# Ejemplo: ./deploy_to_avignon.sh a0525972
# =================================================================

set -e

# --- Configuración ---
AVIGNON_USER="${1:-a0525972}"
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
    --exclude='avignon_benchmark_results' \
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
    
    # Dar permisos de ejecución a scripts y convertir finales de línea
    find scripts_practica_2 -name "*.sh" -exec chmod +x {} \; 2>/dev/null || true
    find scripts_practica_2 -name "*.sh" -exec sed -i 's/\r$//' {} \; 2>/dev/null || true
    
    echo "--- Preparación completada ---"
    echo "Contenido del proyecto:"
    ls -la
EOF

echo -e "${GREEN}✓ Entorno preparado${NC}"

# 4. Instrucciones para el usuario
echo ""
echo -e "${BLUE}===================================================================""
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
echo "  sbatch scripts_practica_2/avignon/build_avignon.sh"
echo ""
echo -e "${YELLOW}Para BENCHMARKS (después de compilar):${NC}"
echo "  sbatch scripts_practica_2/avignon/bench_hilos.sh   # Evaluación de hilos (escena 5)"
echo "  sbatch scripts_practica_2/avignon/bench_part.sh    # Evaluación de particionadores"  
echo "  sbatch scripts_practica_2/avignon/bench_grano.sh   # Evaluación de tamaño de grano"
echo ""
echo -e "${YELLOW}Para ver estado de trabajos:${NC}"
echo "  squeue -u ${AVIGNON_USER}"
echo ""
echo -e "${YELLOW}Para ver resultados:${NC}"
echo "  cat results/*.csv"
echo ""

# Limpiar tarball local
rm -f "${TARBALL_NAME}"
