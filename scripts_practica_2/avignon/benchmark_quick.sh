#!/bin/bash
#SBATCH --job-name=bench-quick
#SBATCH --output=results/quick-%j.out
#SBATCH --error=results/quick-%j.err
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=256
#SBATCH --time=01:00:00
#SBATCH -p stan

# =================================================================
# Script de Benchmark RÁPIDO para render-par
#
# Versión simplificada para verificar que todo funciona antes
# de lanzar el benchmark completo.
#
# Uso: sbatch -p stan scripts/avignon/benchmark_quick.sh
# =================================================================

set -Eeuo pipefail

cd "$HOME/render_project_avignon" || exit 1
mkdir -p results logs

# Configurar entorno
export PATH="/opt/.old/cmake3.30.4/bin:$PATH"
export PATH="/opt/gcc-14/bin:$PATH"
export LD_LIBRARY_PATH="/opt/gcc-14/lib64${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"

PROJECT_DIR=$(pwd)
PAR_BIN="${PROJECT_DIR}/out/build/default/par/Release/render-par"
RESULTS_DIR="${PROJECT_DIR}/results"
CONFIG="${PROJECT_DIR}/test_data/configs/config1.txt"
SCENE="${PROJECT_DIR}/test_data/scenes/scene1.txt"

echo "==================================================================="
echo "    BENCHMARK RÁPIDO - VERIFICACIÓN"
echo "==================================================================="
echo "Fecha: $(date)"
echo "Nodo: $(hostname)"

# Verificar ejecutable
if [ ! -f "${PAR_BIN}" ]; then
    echo "ERROR: No se encuentra ${PAR_BIN}"
    exit 1
fi

TIMESTAMP=$(date +%Y%m%d_%H%M%S)
RESULTS_FILE="${RESULTS_DIR}/quick_${TIMESTAMP}.csv"
echo "threads,partitioner,grain_size,time_seconds" > "${RESULTS_FILE}"

run_test() {
    local threads=$1
    local partitioner=$2
    local grain=$3
    
    export TBB_NUM_THREADS=${threads}
    export TBB_PARTITIONER=${partitioner}
    export TBB_GRAIN_SIZE=${grain}
    
    local output="/tmp/test_${threads}_${partitioner}_${grain}.ppm"
    
    echo -n "Testing: threads=${threads}, part=${partitioner}, grain=${grain}..."
    
    local start=$(date +%s.%N)
    "${PAR_BIN}" "${CONFIG}" "${SCENE}" "${output}" > /dev/null 2>&1
    local end=$(date +%s.%N)
    local time=$(echo "$end - $start" | bc)
    
    echo " ${time}s"
    echo "${threads},${partitioner},${grain},${time}" >> "${RESULTS_FILE}"
    rm -f "${output}"
}

echo ""
echo "=== Test de número de hilos ==="
for threads in 1 4 16 64 256; do
    run_test "${threads}" "auto" "1"
done

echo ""
echo "=== Test de particionadores ==="
for part in "simple" "static" "auto"; do
    run_test "128" "${part}" "1"
done

echo ""
echo "=== Test de tamaño de grano ==="
for grain in 1 10 50; do
    run_test "128" "auto" "${grain}"
done

echo ""
echo "==================================================================="
echo "BENCHMARK RÁPIDO COMPLETADO"
echo "Resultados: ${RESULTS_FILE}"
echo "==================================================================="
cat "${RESULTS_FILE}"
