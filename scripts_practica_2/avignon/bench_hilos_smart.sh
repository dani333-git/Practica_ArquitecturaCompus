#!/bin/bash
#SBATCH --job-name=smart-bench
#SBATCH --output=results/smart-%j.out
#SBATCH --error=results/smart-%j.err
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=112
#SBATCH --time=00:10:00
#SBATCH -p stan

set -e
cd ~/render_project_avignon || exit 1

# --- Configuración ---
PAR_BIN="./out/build/default/par/Release/render-par"
CONFIG="./test_data_2/configs/config5.txt"  # Usamos la config ORIGINAL
SCENE="./test_data_2/scenes/scene5.txt"
CSV_FILE="results/datos_finales_hilos.csv"

# Crear carpeta results si no existe
mkdir -p results

# Cabecera del CSV
echo "hilos,tiempo_s,speedup_estimado,energia_j,potencia_w" > "$CSV_FILE"

echo "=========================================================="
echo " BENCHMARK INTELIGENTE - ESCENA 5"
echo "=========================================================="

# ---------------------------------------------------------
# PASO 1: Medir BASELINE seguro (4 hilos)
# ---------------------------------------------------------
echo ">>> [1/2] Midiendo base con 4 hilos (Seguro)..."
export TBB_NUM_THREADS=4
export TBB_PARTITIONER=auto
export TBB_GRAIN_SIZE=1

# Ejecutamos con perf para sacar energía también
perf stat -a -o perf_base.txt \
    -e power/energy-pkg/ \
    "$PAR_BIN" "$CONFIG" "$SCENE" "results/temp_base.ppm" 2>&1 | head -5

# Extraer tiempo y energía
TIME_4T=$(grep "seconds time elapsed" perf_base.txt | awk '{print $1}' | tr -d ',')
ENERGY_4T=$(grep "energy-pkg" perf_base.txt | awk '{print $1}' | tr -d ',')
POWER_4T=$(awk -v e="${ENERGY_4T:-0}" -v t="${TIME_4T:-1}" 'BEGIN {printf "%.2f", (t>0 ? e/t : 0)}')

echo "   -> Tiempo real (4 hilos): $TIME_4T segundos"

# ---------------------------------------------------------
# PASO 2: Calcular el Secuencial Teórico
# ---------------------------------------------------------
# Asumimos escalado lineal perfecto en hilos bajos: T_seq = T_4hilos * 4
TIME_SEQ_PROYECTADO=$(echo "$TIME_4T * 4" | bc -l)
echo "   -> Tiempo Secuencial Proyectado (1 hilo): $TIME_SEQ_PROYECTADO segundos"

# Guardamos el dato de 4 hilos en el CSV (Speedup = 4.00 por definición aquí)
echo "4,$TIME_4T,4.00,$ENERGY_4T,$POWER_4T" >> "$CSV_FILE"

# ---------------------------------------------------------
# PASO 3: Medir el resto de hilos (Saltando el 1 y el 4)
# ---------------------------------------------------------
# Lista: 2, 8, 16, 32, 64, 112, 128, 256
HILOS="2 8 16 32 64 112 128 256"

echo ">>> [2/2] Probando resto de configuraciones..."

for h in $HILOS; do
    echo "    Testing $h hilos..."
    export TBB_NUM_THREADS=$h
    
    perf stat -a -o perf_temp.txt \
        -e power/energy-pkg/ \
        "$PAR_BIN" "$CONFIG" "$SCENE" "results/temp_$h.ppm" 2>&1 | head -5
    
    TIME=$(grep "seconds time elapsed" perf_temp.txt | awk '{print $1}' | tr -d ',')
    ENERGY=$(grep "energy-pkg" perf_temp.txt | awk '{print $1}' | tr -d ',')
    
    # Cálculos
    POWER=$(awk -v e="${ENERGY:-0}" -v t="${TIME:-1}" 'BEGIN {printf "%.2f", (t>0 ? e/t : 0)}')
    SPEEDUP=$(awk -v seq="$TIME_SEQ_PROYECTADO" -v par="$TIME" 'BEGIN {printf "%.2f", (par>0 ? seq/par : 0)}')
    
    echo "$h,$TIME,$SPEEDUP,$ENERGY,$POWER" >> "$CSV_FILE"
done

# Limpieza
rm -f perf_temp.txt perf_base.txt results/temp_*.ppm

echo "------------------------------------------------"
echo "TERMINADO. Resultados en $CSV_FILE"
echo "El tiempo secuencial ($TIME_SEQ_PROYECTADO s) ha sido"
echo "proyectado desde la ejecución de 4 hilos."