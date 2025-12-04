#!/bin/bash
#SBATCH --job-name=bench-all-scenes
#SBATCH --output=results/all_scenes-%j.out
#SBATCH --error=results/all_scenes-%j.err
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=256
#SBATCH --time=04:00:00
#SBATCH -p stan

# =================================================================
# Script de Benchmark para todas las escenas y configuraciones
#
# Este script evalúa render-par con todas las combinaciones de:
# - config1..config4
# - scene1..scene4
#
# Usa la configuración óptima de paralelización.
# Mide rendimiento (tiempo, CPU) y energía.
#
# Uso: sbatch -p stan scripts/avignon/benchmark_all_scenes.sh
# =================================================================

set -Eeuo pipefail

# --- CONFIGURACIÓN ---
cd "$HOME/render_project_avignon" || exit 1

# Crear directorios
mkdir -p results logs

# Configurar entorno
export PATH="/opt/.old/cmake3.30.4/bin:$PATH"
export PATH="/opt/gcc-14/bin:$PATH"
export LD_LIBRARY_PATH="/opt/gcc-14/lib64${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"

# Rutas
PROJECT_DIR=$(pwd)
BUILD_DIR="${PROJECT_DIR}/out/build/default/par/Release"
RESULTS_DIR="${PROJECT_DIR}/results"
PAR_BIN="${BUILD_DIR}/render-par"
TEST_DATA="${PROJECT_DIR}/test_data"

# Configuración de paralelización óptima (ajustar según resultados de benchmark_full.sh)
export TBB_NUM_THREADS=0      # 0 = automático
export TBB_PARTITIONER=auto   # auto, simple, static
export TBB_GRAIN_SIZE=1       # Tamaño de grano

REPETITIONS=5

echo "==================================================================="
echo "    BENCHMARK DE TODAS LAS ESCENAS - RENDER-PAR (STAN)"
echo "==================================================================="
echo "Fecha: $(date)"
echo "Nodo: $(hostname)"
echo "Configuración de paralelización:"
echo "  TBB_NUM_THREADS: ${TBB_NUM_THREADS}"
echo "  TBB_PARTITIONER: ${TBB_PARTITIONER}"
echo "  TBB_GRAIN_SIZE: ${TBB_GRAIN_SIZE}"
echo "Repeticiones: ${REPETITIONS}"
echo "==================================================================="

# Verificar ejecutable
if [ ! -f "${PAR_BIN}" ]; then
    echo "ERROR: No se encuentra el ejecutable ${PAR_BIN}"
    exit 1
fi

# Archivo de resultados
TIMESTAMP=$(date +%Y%m%d_%H%M%S)
RESULTS_FILE="${RESULTS_DIR}/all_scenes_${TIMESTAMP}.csv"
echo "config,scene,run,time_seconds,instructions,cycles,cache_misses,energy_joules" > "${RESULTS_FILE}"

# Función de benchmark
run_scene_benchmark() {
    local config_num=$1
    local scene_num=$2
    local run_num=$3
    
    local config_file="${TEST_DATA}/configs/config${config_num}.txt"
    local scene_file="${TEST_DATA}/scenes/scene${scene_num}.txt"
    local output_ppm="${RESULTS_DIR}/temp_c${config_num}_s${scene_num}_r${run_num}.ppm"
    local perf_cpu="${RESULTS_DIR}/perf_c${config_num}_s${scene_num}_r${run_num}_cpu.txt"
    local perf_nrg="${RESULTS_DIR}/perf_c${config_num}_s${scene_num}_r${run_num}_nrg.txt"
    
    # Verificar archivos
    if [ ! -f "$config_file" ] || [ ! -f "$scene_file" ]; then
        echo "SKIP: config${config_num}/scene${scene_num} - archivos no encontrados"
        return
    fi
    
    echo "[$(date +%H:%M:%S)] Config ${config_num}, Scene ${scene_num}, Run ${run_num}"
    
    # Medir CPU
    perf stat -e instructions,cycles,cache-misses \
        -o "${perf_cpu}" \
        "${PAR_BIN}" "${config_file}" "${scene_file}" "${output_ppm}" 2>&1 > /dev/null
    
    # Extraer métricas
    local time_sec=$(grep "seconds time elapsed" "${perf_cpu}" 2>/dev/null | awk '{print $1}' | tr -d ',' || echo "0")
    local instructions=$(grep "instructions" "${perf_cpu}" 2>/dev/null | awk '{print $1}' | tr -d ',' || echo "0")
    local cycles=$(grep "cycles" "${perf_cpu}" 2>/dev/null | head -1 | awk '{print $1}' | tr -d ',' || echo "0")
    local cache_misses=$(grep "cache-misses" "${perf_cpu}" 2>/dev/null | awk '{print $1}' | tr -d ',' || echo "0")
    
    # Medir energía
    local energy="0"
    perf stat -e power/energy-pkg/ -o "${perf_nrg}" \
        "${PAR_BIN}" "${config_file}" "${scene_file}" "${output_ppm}" 2>&1 > /dev/null || true
    
    if grep -q "energy-pkg" "${perf_nrg}" 2>/dev/null; then
        energy=$(grep "energy-pkg" "${perf_nrg}" | awk '{print $1}' | tr -d ',' || echo "0")
    fi
    
    # Escribir al CSV
    echo "config${config_num},scene${scene_num},${run_num},${time_sec},${instructions},${cycles},${cache_misses},${energy}" >> "${RESULTS_FILE}"
    
    # Limpiar
    rm -f "${output_ppm}" "${perf_cpu}" "${perf_nrg}"
    
    echo "   Tiempo: ${time_sec}s | Energía: ${energy}J"
}

# Ejecutar benchmarks
for config_num in 1 2 3 4; do
    for scene_num in 1 2 3 4; do
        echo ""
        echo "=== Config ${config_num} + Scene ${scene_num} ==="
        for run in $(seq 1 ${REPETITIONS}); do
            run_scene_benchmark "${config_num}" "${scene_num}" "${run}"
        done
    done
done

echo ""
echo "==================================================================="
echo "                    BENCHMARK COMPLETADO"
echo "==================================================================="
echo "Resultados: ${RESULTS_FILE}"
echo "Fecha fin: $(date)"
