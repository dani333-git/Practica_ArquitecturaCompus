#!/bin/bash
#SBATCH --job-name=render-part1
#SBATCH --output=avignon_benchmark_results/slurm-%j.out
#SBATCH --error=avignon_benchmark_results/slurm-%j.err
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=1
#SBATCH --time=00:10:00

set -Eeuo pipefail
# IMPORTANTE: Nos movemos al directorio de trabajo
cd $HOME/render-2025-a-m80-05

export LD_LIBRARY_PATH="/opt/gcc-14/lib64${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"

# --- Configuración ---
PROJECT_DIR=$(pwd)
BUILD_DIR="${PROJECT_DIR}/out/build/default"
RESULTS_DIR="${PROJECT_DIR}/avignon_benchmark_results"
REPETITIONS=5

# Rutas a los ejecutables (¡corregidas!)
AOS_BIN="${BUILD_DIR}/aos/Release/render-aos"
SOA_BIN="${BUILD_DIR}/soa/Release/render-soa"

# Rutas a las escenas
SCENE1="${PROJECT_DIR}/test_data/scenes/scene1.txt"
SCENE2="${PROJECT_DIR}/test_data/scenes/scene2.txt"
CONFIG1="${PROJECT_DIR}/test_data/configs/config1.txt"
CONFIG2="${PROJECT_DIR}/test_data/configs/config2.txt"

# --- Preparación ---
mkdir -p "$RESULTS_DIR"

echo "================================================="
echo "INICIANDO BENCHMARK (PARTE 1/2) EN AVIGNON"
echo "================================================="
echo "Nodo: $(hostname)"
echo "Ejecutables en: $BUILD_DIR"
echo "-------------------------------------------------"

# --- Verificación de ejecutables ---
if [ ! -f "$AOS_BIN" ] || [ ! -f "$SOA_BIN" ]; then
    echo "ERROR: Ejecutables no encontrados en $BUILD_DIR"
    exit 1
fi
echo "Ejecutables encontrados."

# --- Ejecución de Benchmarks (config1 y config2) ---

echo "--- Procesando: config1 con scene1 ---"
perf stat -e instructions,cycles,cache-references,cache-misses,branches,branch-misses,power/energy-pkg/ -r "$REPETITIONS" -o "${RESULTS_DIR}/perf_aos_config1-scene1.txt" \
    "$AOS_BIN" "$CONFIG1" "$SCENE1" "${RESULTS_DIR}/temp_image.ppm"
perf stat -e instructions,cycles,cache-references,cache-misses,branches,branch-misses,power/energy-pkg/ -r "$REPETITIONS" -o "${RESULTS_DIR}/perf_soa_config1-scene1.txt" \
    "$SOA_BIN" "$CONFIG1" "$SCENE1" "${RESULTS_DIR}/temp_image.ppm"

echo "--- Procesando: config2 con scene2 ---"
perf stat -e instructions,cycles,cache-references,cache-misses,branches,branch-misses,power/energy-pkg/ -r "$REPETITIONS" -o "${RESULTS_DIR}/perf_aos_config2-scene2.txt" \
    "$AOS_BIN" "$CONFIG2" "$SCENE2" "${RESULTS_DIR}/temp_image.ppm"
perf stat -e instructions,cycles,cache-references,cache-misses,branches,branch-misses,power/energy-pkg/ -r "$REPETITIONS" -o "${RESULTS_DIR}/perf_soa_config2-scene2.txt" \
    "$SOA_BIN" "$CONFIG2" "$SCENE2" "${RESULTS_DIR}/temp_image.ppm"

# --- Limpieza ---
rm -f "${RESULTS_DIR}/temp_image.ppm"

echo "================================================="
echo "BENCHMARK (PARTE 1/2) COMPLETADO"
echo "================================================="