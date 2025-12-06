#!/bin/bash
#SBATCH --job-name=bench-hilos
#SBATCH --output=results/hilos-%j.out
#SBATCH --error=results/hilos-%j.err
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=112
#SBATCH --time=00:10:00
#SBATCH -p stan

# =================================================================
# BENCHMARK DE HILOS - Con métricas de rendimiento y energía
# Evalúa potencias de 2 desde 1 hasta 256 hilos
# =================================================================

set -Eeuo pipefail
export LC_ALL=C

cd "$HOME/render_project_avignon" || exit 1
mkdir -p results logs

# Configuración
export PATH="/opt/gcc-14/bin:$PATH"
export LD_LIBRARY_PATH="/opt/gcc-14/lib64${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"

PAR_BIN="./out/build/default/par/Release/render-par"
CONFIG="./test_data_2/configs/config1.txt"
SCENE="./test_data_2/scenes/scene1.txt"

TIMESTAMP=$(date +%H%M%S)
RESULTS_FILE="results/res_hilos_${TIMESTAMP}.csv"

echo "threads,partitioner,grain_size,run,time_s,cycles,instructions,ipc,energy_j,power_w" > "$RESULTS_FILE"

echo "=== Benchmark de Hilos (con perf) ==="
echo "Config: $CONFIG"
echo "Particionador: auto | Grano: 1"
echo ""

# NOTA: TBB lanzará warnings con >111 hilos, es NORMAL según el profesor
RUNS=2

for threads in 1 2 4 8 16 32 64 128 256; do
    export TBB_NUM_THREADS=$threads
    export TBB_PARTITIONER=auto
    export TBB_GRAIN_SIZE=1
    
    echo "Probando $threads hilos..."
    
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
        
        echo "$threads,auto,1,$run,$TIME,$CYCLES,$INSTRUCTIONS,${IPC:-0},${ENERGY:-0},$POWER" >> "$RESULTS_FILE"
    done
    
    echo "  -> ${TIME}s | ${ENERGY}J | IPC: ${IPC:-N/A}"
done

rm -f results/temp.ppm perf_temp.txt

echo ""
echo "Resultados en: $RESULTS_FILE"