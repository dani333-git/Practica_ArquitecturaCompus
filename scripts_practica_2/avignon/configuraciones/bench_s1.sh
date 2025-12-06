#!/bin/bash
#SBATCH --job-name=comp-s1
#SBATCH --output=results/comp-s1-%j.out
#SBATCH --error=results/comp-s1-%j.err
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=64
#SBATCH --time=00:10:00
#SBATCH -p stan

set -Eeuo pipefail
export LC_ALL=C 

cd "$HOME/render_project_avignon" || exit 1
mkdir -p results/validation_images

# Entorno
export PATH="/opt/gcc-14/bin:$PATH"
export LD_LIBRARY_PATH="/opt/gcc-14/lib64${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"

PAR_BIN="./out/build/default/par/Release/render-par"
# Configuración específica Escena 1
CONFIG="./test_data/configs/config1.txt"
SCENE="./test_data/scenes/scene1.txt"
RESULTS_FILE="results/metrics_s1.csv"

echo "Config,Scene,Mode,Threads,Time(s),Energy(J),Power(W),Speedup" > "$RESULTS_FILE"

echo "=== PROCESANDO ESCENA 1 ==="

# --- 1. BASELINE (1 Hilo) ---
export TBB_NUM_THREADS=1
export TBB_PARTITIONER=auto
export TBB_GRAIN_SIZE=1
IMG_SEQ="results/validation_images/s1_seq.ppm"

echo "  > Ejecutando BASELINE (1 hilo)..."
perf stat -o perf_seq_1.txt -e power/energy-pkg/ "$PAR_BIN" "$CONFIG" "$SCENE" "$IMG_SEQ" > /dev/null 2>&1

TIME_SEQ=$(grep "seconds time elapsed" perf_seq_1.txt | awk '{print $1}')
ENERGY_SEQ=$(grep "energy-pkg" perf_seq_1.txt | awk '{print $1}' | tr -d ',')
POWER_SEQ=$(awk -v e="$ENERGY_SEQ" -v t="$TIME_SEQ" 'BEGIN {print (t>0 ? e/t : 0)}')
echo "1,scene1,SEC,1,$TIME_SEQ,$ENERGY_SEQ,$POWER_SEQ,1.0" >> "$RESULTS_FILE"

# --- 2. PARALELO (64 Hilos) ---
export TBB_NUM_THREADS=64
export TBB_PARTITIONER=auto
export TBB_GRAIN_SIZE=1
IMG_PAR="results/validation_images/s1_par.ppm"

echo "  > Ejecutando PARALELO (64 hilos)..."
perf stat -o perf_par_1.txt -e power/energy-pkg/ "$PAR_BIN" "$CONFIG" "$SCENE" "$IMG_PAR" > /dev/null 2>&1

TIME_PAR=$(grep "seconds time elapsed" perf_par_1.txt | awk '{print $1}')
ENERGY_PAR=$(grep "energy-pkg" perf_par_1.txt | awk '{print $1}' | tr -d ',')
POWER_PAR=$(awk -v e="$ENERGY_PAR" -v t="$TIME_PAR" 'BEGIN {print (t>0 ? e/t : 0)}')
SPEEDUP=$(awk -v seq="$TIME_SEQ" -v par="$TIME_PAR" 'BEGIN {print (par>0 ? seq/par : 0)}')

echo "1,scene1,PAR,64,$TIME_PAR,$ENERGY_PAR,$POWER_PAR,$SPEEDUP" >> "$RESULTS_FILE"
rm -f perf_seq_1.txt perf_par_1.txt