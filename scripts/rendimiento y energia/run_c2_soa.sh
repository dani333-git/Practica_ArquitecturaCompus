#!/bin/bash
#SBATCH --job-name=render-C2-SoA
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
SCENE2="${PROJECT_DIR}/test_data/scenes/scene2.txt"
CONFIG2="${PROJECT_DIR}/test_data/configs/config2.txt"

mkdir -p "$RESULTS_DIR"
echo "--- Procesando: C2-S2 (SoA) ---"

perf stat -e instructions,cycles,cache-references,cache-misses,branches,branch-misses -r "$REPETITIONS" -o "${RESULTS_DIR}/perf_CPU_soa_config2-scene2.txt" \
    "$SOA_BIN" "$CONFIG2" "$SCENE2" "${RESULTS_DIR}/temp.ppm"
perf stat -e power/energy-pkg/ -r "$REPETITIONS" -o "${RESULTS_DIR}/perf_NRG_soa_config2-scene2.txt" \
    "$SOA_BIN" "$CONFIG2" "$SCENE2" "${RESULTS_DIR}/temp.ppm"

rm -f "${RESULTS_DIR}/temp.ppm"
echo "--- COMPLETADO: C2-S2 (SoA) ---"