cd ~/render_project_avignon/scripts/avignon

# Bucle para crear y lanzar los 5 scripts automáticamente
for i in 1 2 3 4 5; do
    SCRIPT_NAME="bench_s${i}.sh"
    
    # Escribimos el contenido del script dinámicamente
    cat > "$SCRIPT_NAME" <<EOF
#!/bin/bash
#SBATCH --job-name=comp-s${i}
#SBATCH --output=../../results/comp-s${i}-%j.out
#SBATCH --error=../../results/comp-s${i}-%j.err
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=64
#SBATCH --time=00:10:00
#SBATCH -p stan

set -Eeuo pipefail
export LC_ALL=C 

cd "\$HOME/render_project_avignon" || exit 1
mkdir -p results/validation_images

# Entorno
export PATH="/opt/gcc-14/bin:\$PATH"
export LD_LIBRARY_PATH="/opt/gcc-14/lib64\${LD_LIBRARY_PATH:+:\$LD_LIBRARY_PATH}"

PAR_BIN="./out/build/default/par/Release/render-par"

# --- RUTA DE DATOS (Ajustada a test_data_2) ---
# Intentamos buscar en test_data_2, si no en test_data
if [ -d "test_data_2" ]; then
    DATA_DIR="test_data_2"
else
    DATA_DIR="test_data"
fi

CONFIG="./\$DATA_DIR/configs/config${i}.txt"
SCENE="./\$DATA_DIR/scenes/scene${i}.txt" # Ojo: scene1, scene2...
RESULTS_FILE="results/metrics_s${i}.csv"

echo "Config,Scene,Mode,Threads,Time(s),Energy(J),Power(W),Speedup" > "\$RESULTS_FILE"

echo "=== PROCESANDO ESCENA ${i} ==="
echo "Usando datos de: \$DATA_DIR"

# --- 1. BASELINE (Simulado 1 Hilo) ---
export TBB_NUM_THREADS=1
export TBB_PARTITIONER=auto
export TBB_GRAIN_SIZE=1
IMG_SEQ="results/validation_images/s${i}_seq.ppm"

echo "  > Ejecutando BASELINE (1 hilo)..."
perf stat -o perf_seq_${i}.txt -e power/energy-pkg/ "\$PAR_BIN" "\$CONFIG" "\$SCENE" "\$IMG_SEQ" > /dev/null 2>&1

TIME_SEQ=\$(grep "seconds time elapsed" perf_seq_${i}.txt | awk '{print \$1}')
ENERGY_SEQ=\$(grep "energy-pkg" perf_seq_${i}.txt | awk '{print \$1}' | tr -d ',')
POWER_SEQ=\$(awk -v e="\$ENERGY_SEQ" -v t="\$TIME_SEQ" 'BEGIN {print (t>0 ? e/t : 0)}')
echo "${i},scene${i},SEC,1,\$TIME_SEQ,\$ENERGY_SEQ,\$POWER_SEQ,1.0" >> "\$RESULTS_FILE"

# --- 2. PARALELO (64 Hilos) ---
export TBB_NUM_THREADS=64
export TBB_PARTITIONER=auto
export TBB_GRAIN_SIZE=1
IMG_PAR="results/validation_images/s${i}_par.ppm"

echo "  > Ejecutando PARALELO (64 hilos)..."
perf stat -o perf_par_${i}.txt -e power/energy-pkg/ "\$PAR_BIN" "\$CONFIG" "\$SCENE" "\$IMG_PAR" > /dev/null 2>&1

TIME_PAR=\$(grep "seconds time elapsed" perf_par_${i}.txt | awk '{print \$1}')
ENERGY_PAR=\$(grep "energy-pkg" perf_par_${i}.txt | awk '{print \$1}' | tr -d ',')
POWER_PAR=\$(awk -v e="\$ENERGY_PAR" -v t="\$TIME_PAR" 'BEGIN {print (t>0 ? e/t : 0)}')
SPEEDUP=\$(awk -v seq="\$TIME_SEQ" -v par="\$TIME_PAR" 'BEGIN {print (par>0 ? seq/par : 0)}')

echo "${i},scene${i},PAR,64,\$TIME_PAR,\$ENERGY_PAR,\$POWER_PAR,\$SPEEDUP" >> "\$RESULTS_FILE"
rm -f perf_seq_${i}.txt perf_par_${i}.txt
echo "Fin Escena ${i}. Speedup: \${SPEEDUP}x"
EOF

    # Lanzamos
    chmod +x "$SCRIPT_NAME"
    echo "Lanzando bench_s${i}.sh..."
    sbatch -p stan "$SCRIPT_NAME"
    sleep 1
done