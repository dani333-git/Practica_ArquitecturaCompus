#!/bin/bash
#SBATCH --job-name=bench-part
#SBATCH --output=results/part-%j.out
#SBATCH --error=results/part-%j.err
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=112
#SBATCH --time=00:10:00
#SBATCH -p stan

# =================================================================
# BENCHMARK DE PARTICIONADORES - Con métricas de rendimiento y energía
# Evalúa: simple, static, auto
# =================================================================

set -Eeuo pipefail
export LC_ALL=C

cd "$HOME/render_project_avignon" || exit 1
mkdir -p results logs

export PATH="/opt/gcc-14/bin:$PATH"
export LD_LIBRARY_PATH="/opt/gcc-14/lib64${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"

PAR_BIN="./out/build/default/par/Release/render-par"
CONFIG="./test_data_2/configs/config1.txt"
SCENE="./test_data_2/scenes/scene1.txt"

TIMESTAMP=$(date +%H%M%S)
RESULTS_FILE="results/res_part_${TIMESTAMP}.csv"

echo "threads,partitioner,grain_size,run,time_s,cycles,instructions,ipc,energy_j,power_w" > "$RESULTS_FILE"

echo "=== Benchmark de Particionadores (con perf) ==="
echo "Hilos: 64 | Grano: 1"
echo ""

RUNS=2

for part in simple static auto; do
    export TBB_NUM_THREADS=64
    export TBB_PARTITIONER=$part
    export TBB_GRAIN_SIZE=1
    
    echo "Probando particionador: $part"
    
    for run in $(seq 1 $RUNS); do
        perf stat -a -o perf_temp.txt \
            -e cycles,instructions,power/energy-pkg/ \
            "$PAR_BIN" "$CONFIG" "$SCENE" "results/temp.ppm" > /dev/null 2>&1
        
        TIME=$(grep "seconds time elapsed" perf_temp.txt | awk '{print $1}' | tr -d ',')
        CYCLES=$(grep -E "^\s+[0-9].*cycles\s" perf_temp.txt | head -1 | awk '{print $1}' | tr -d ',.')
        INSTRUCTIONS=$(grep "instructions" perf_temp.txt | awk '{print $1}' | tr -d ',.')
        IPC=$(grep "insn per cycle" perf_temp.txt | awk -F'#' '{print $2}' | awk '{print $1}')
        ENERGY=$(grep "energy-pkg" perf_temp.txt | awk '{print $1}' | tr -d ',')
        POWER=$(awk -v e="${ENERGY:-0}" -v t="${TIME:-1}" 'BEGIN {printf "%.2f", (t>0 ? e/t : 0)}')
        
        echo "64,$part,1,$run,$TIME,$CYCLES,$INSTRUCTIONS,${IPC:-0},${ENERGY:-0},$POWER" >> "$RESULTS_FILE"
    done
    
    echo "  -> ${TIME}s | ${ENERGY}J | IPC: ${IPC:-N/A}"
done

rm -f results/temp.ppm perf_temp.txt

echo ""
echo "Resultados en: $RESULTS_FILE"