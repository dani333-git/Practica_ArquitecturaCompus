#!/bin/bash
#SBATCH --job-name=energy-s5
#SBATCH --output=results/energy-s5-%j.out
#SBATCH --error=results/energy-s5-%j.err
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=64
#SBATCH --time=00:10:00
#SBATCH -p stan

# =================================================================
# BENCHMARK DE ENERGÍA - Escena 5 (grande, 1800px, más objetos)
# =================================================================

set -Eeuo pipefail
export LC_ALL=C

cd "$HOME/render_project_avignon" || exit 1
mkdir -p results validation_output

export PATH="/opt/gcc-14/bin:$PATH"
export LD_LIBRARY_PATH="/opt/gcc-14/lib64${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"

# Parámetros óptimos
export TBB_NUM_THREADS=64
export TBB_PARTITIONER=auto
export TBB_GRAIN_SIZE=1

PAR_BIN="./out/build/default/par/Release/render-par"
CONFIG="./test_data_2/configs/config5.txt"
SCENE="./test_data_2/scenes/scene5.txt"
IMG_OUT="validation_output/final_s5.ppm"
RESULTS_FILE="results/energy_s5.csv"

echo "Scene,Run,Time(s),Energy(J),Power(W),Instructions,Cycles" > "$RESULTS_FILE"

echo "=== BENCHMARK ENERGÍA - ESCENA 5 ==="
echo "Config: $TBB_NUM_THREADS hilos | $TBB_PARTITIONER | Grano $TBB_GRAIN_SIZE"

perf stat -o perf_temp.txt -e power/energy-pkg/,instructions,cycles \
     "$PAR_BIN" "$CONFIG" "$SCENE" "$IMG_OUT" > /dev/null 2>&1

TIME=$(grep "seconds time elapsed" perf_temp.txt | awk '{print $1}')
ENERGY=$(grep "energy-pkg" perf_temp.txt | awk '{print $1}' | tr -d ',')
POWER=$(awk -v e="$ENERGY" -v t="$TIME" 'BEGIN {print (t>0 ? e/t : 0)}')
INSTR=$(grep "instructions" perf_temp.txt | awk '{print $1}' | tr -d ',')
CYCLES=$(grep "cycles" perf_temp.txt | awk '{print $1}' | tr -d ',')

echo "5,1,$TIME,$ENERGY,$POWER,$INSTR,$CYCLES" >> "$RESULTS_FILE"

rm -f perf_temp.txt
echo "Resultados en: $RESULTS_FILE"
