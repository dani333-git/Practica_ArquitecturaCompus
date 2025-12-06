#!/bin/bash
#SBATCH --job-name=render-c4-SOA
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
SOA_BIN="${BUILD_DIR}/soa/Release/render-soa"
SCENE4="${PROJECT_DIR}/test_data/scenes/scene4.txt"
CONFIG4="${PROJECT_DIR}/test_data/configs/config4.txt"

mkdir -p "$RESULTS_DIR"
echo "--- Procesando: config4 con scene4 (SOLO SoA) ---"
perf stat -e instructions,cycles,cache-references,cache-misses,branches,branch-misses,power/energy-pkg/ -r "$REPETITIONS" -o "${RESULTS_DIR}/perf_soa_config4-scene4.txt" \
    "$SOA_BIN" "$CONFIG4" "$SCENE4" "${RESULTS_DIR}/temp_image_c4_soa.ppm"
rm -f "${RESULTS_DIR}/temp_image_c4_soa.ppm"
echo "--- COMPLETADO: config4 (SoA) ---"