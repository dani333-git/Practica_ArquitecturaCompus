#!/bin/bash
#SBATCH --job-name=render-C1-AoS
#SBATCH --output=avignon_benchmark_results/slurm-%j.out
#SBATCH --error=avignon_benchmark_results/slurm-%j.err
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=1
#SBATCH --time=00:10:00

set -Eeuo pipefail
cd $HOME/render-2025-a-m80-05
export LD_LIBRARY_PATH="/opt/gcc-14/lib64${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"

PROJECT_DIR=$(pwd)
BUILD_DIR="${PROJECT_DIR}/out/build/default"
RESULTS_DIR="${PROJECT_DIR}/avignon_benchmark_results"
REPETITIONS=5
AOS_BIN="${BUILD_DIR}/aos/Release/render-aos"
SCENE1="${PROJECT_DIR}/test_data/scenes/scene1.txt"
CONFIG1="${PROJECT_DIR}/test_data/configs/config1.txt"

mkdir -p "$RESULTS_DIR"
echo "--- Procesando: C1-S1 (AoS) ---"

# Medir CPU
perf stat -e instructions,cycles,cache-references,cache-misses,branches,branch-misses -r "$REPETITIONS" -o "${RESULTS_DIR}/perf_CPU_aos_config1-scene1.txt" \
    "$AOS_BIN" "$CONFIG1" "$SCENE1" "${RESULTS_DIR}/temp.ppm"

# Medir Energía
perf stat -e power/energy-pkg/ -r "$REPETITIONS" -o "${RESULTS_DIR}/perf_NRG_aos_config1-scene1.txt" \
    "$AOS_BIN" "$CONFIG1" "$SCENE1" "${RESULTS_DIR}/temp.ppm"

rm -f "${RESULTS_DIR}/temp.ppm"
echo "--- COMPLETADO: C1-S1 (AoS) ---"