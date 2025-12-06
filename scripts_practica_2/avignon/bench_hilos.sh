#!/bin/bash
#SBATCH --job-name=bench-hilos
#SBATCH --output=results/hilos-%j.out
#SBATCH --error=results/hilos-%j.err
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=64
#SBATCH --time=00:10:00
#SBATCH -p stan

set -Eeuo pipefail
cd "$HOME/render_project_avignon" || exit 1
mkdir -p results logs

# Configuración
export PATH="/opt/gcc-14/bin:$PATH"
export LD_LIBRARY_PATH="/opt/gcc-14/lib64${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
PAR_BIN="./out/build/default/par/Release/render-par"
# Usar config1/scene1 que es más rápido para caber en 10 minutos
CONFIG="./test_data_2/configs/config1.txt"
SCENE="./test_data_2/scenes/scene1.txt"
RESULTS_FILE="results/res_hilos_$(date +%H%M%S).csv"

echo "threads,partitioner,grain_size,run,time" > "$RESULTS_FILE"

# --- BUCLE DE HILOS ---
echo "=== Benchmarking Hilos ==="
# NOTA: TBB lanzará warnings con >64 hilos, es NORMAL y CORRECTO según el profesor.
RUNS=3  # Número de repeticiones para obtener resultados estables

for threads in 1 2 4 8 16 32 64 128 256; do
    export TBB_NUM_THREADS=$threads
    export TBB_PARTITIONER=auto
    export TBB_GRAIN_SIZE=1
    
    echo "Probando $threads hilos..."
    
    for run in $(seq 1 $RUNS); do
        START=$(date +%s.%N)
        "$PAR_BIN" "$CONFIG" "$SCENE" "results/temp.ppm" > /dev/null 2>&1
        END=$(date +%s.%N)
        ELAPSED=$(echo "$END - $START" | bc)
        
        echo "$threads,auto,1,$run,$ELAPSED" >> "$RESULTS_FILE"
    done
done

rm -f results/temp.ppm
echo "Hecho. Resultados en $RESULTS_FILE"