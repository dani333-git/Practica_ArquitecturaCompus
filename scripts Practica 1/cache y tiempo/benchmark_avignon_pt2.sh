#!/bin/bash
#SBATCH --job-name=render-c3-AOS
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
SCENE3="${PROJECT_DIR}/test_data/scenes/scene3.txt"
CONFIG3="${PROJECT_DIR}/test_data/configs/config3.txt"

mkdir -p "$RESULTS_DIR"
echo "--- Procesando: config3 con scene3 (SOLO AoS) ---"
perf stat -e instructions,cycles,cache-references,cache-misses,branches,branch-misses,power/energy-pkg/ -r "$REPETITIONS" -o "${RESULTS_DIR}/perf_aos_config3-scene3.txt" \
    "$AOS_BIN" "$CONFIG3" "$SCENE3" "${RESULTS_DIR}/temp_image_c3_aos.ppm"
rm -f "${RESULTS_DIR}/temp_image_c3_aos.ppm"
echo "--- COMPLETADO: config3 (AoS) ---"