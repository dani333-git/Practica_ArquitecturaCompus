#!/bin/bash
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=112
#SBATCH --time=00:10:00
#SBATCH -p stan

# ======================================================
# WORKER (LANZADOR) - Ejecuta UNA sola prueba
# ======================================================

# --- IMPORTANTE: Forzar inglés y punto decimal ---
export LC_ALL=C 

cd ~/render_project_avignon
export PATH="/opt/gcc-14/bin:$PATH"
export LD_LIBRARY_PATH="/opt/gcc-14/lib64"
BIN="./out/build/default/par/Release/render-par"

# 1. Selección de Escena (La 5 está en otra carpeta)
if [ "$SCENE_ID" -eq 5 ]; then
    CFG="./test_data_2/configs/config5.txt"
    SCN="./test_data_2/scenes/scene5.txt"
else
    CFG="./test_data/configs/config${SCENE_ID}.txt"
    SCN="./test_data/scenes/scene${SCENE_ID}.txt"
fi

# 2. Configurar TBB con las variables recibidas
export TBB_NUM_THREADS=$THREADS
export TBB_PARTITIONER=$PART
export TBB_GRAIN_SIZE=$GRAIN

# 3. Nombres de archivo únicos (para no machacar resultados)
# Formato: Tipo_Escena_Hilos_Part_Grano.csv
OUT_CSV="results/${TYPE}_S${SCENE_ID}_T${THREADS}_${PART}_G${GRAIN}.csv"
TEMP_IMG="results/temp_${SLURM_JOB_ID}.ppm"

# 4. Ejecutar y Medir (perf)
OUTPUT=$(perf stat -a -e power/energy-pkg/ $BIN $CFG $SCN $TEMP_IMG 2>&1)

# 5. Extraer datos (Con LC_ALL=C los decimales serán puntos)
TIME=$(echo "$OUTPUT" | grep "seconds time elapsed" | awk '{print $1}' | tr -d ',')
ENERGY=$(echo "$OUTPUT" | grep "energy-pkg" | awk '{print $1}' | tr -d ',')
POWER=$(awk -v e="${ENERGY:-0}" -v t="${TIME:-1}" 'BEGIN {printf "%.2f", (t>0 ? e/t : 0)}')

# 6. Guardar (Sin cabecera para facilitar la unión posterior)
# Tipo,Escena,Hilos,Part,Grano,Tiempo,Energía,Potencia
echo "$TYPE,$SCENE_ID,$THREADS,$PART,$GRAIN,$TIME,$ENERGY,$POWER" > "$OUT_CSV"

# Limpiar imagen
rm -f $TEMP_IMG