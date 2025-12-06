#!/bin/bash
#SBATCH --job-name=final-s5
#SBATCH --output=results/final-s5-%j.out
#SBATCH --error=results/final-s5-%j.err
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=112
#SBATCH --time=00:10:00
#SBATCH -p stan

# =================================================================
# EVALUACIÓN FINAL - ESCENARIO 5
#
# Este script ejecuta la configuración óptima múltiples veces
# para obtener estadísticas fiables de rendimiento y energía.
#
# IMPORTANTE: Modifica los valores TBB_* según los resultados
# obtenidos en bench_scene5_optimizado.sh
# =================================================================

set -Eeuo pipefail
export LC_ALL=C

cd "$HOME/render_project_avignon" || exit 1
mkdir -p results validation_output

# Configuración del entorno
export PATH="/opt/gcc-14/bin:$PATH"
export LD_LIBRARY_PATH="/opt/gcc-14/lib64${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"

PAR_BIN="./out/build/default/par/Release/render-par"
CONFIG="./test_data_2/configs/config5.txt"
SCENE="./test_data_2/scenes/scene5.txt"

# =========================================================
# CONFIGURACIÓN ÓPTIMA - MODIFICA ESTOS VALORES
# =========================================================
export TBB_NUM_THREADS=64      # Número de hilos óptimo
export TBB_PARTITIONER=auto    # simple, static, auto
export TBB_GRAIN_SIZE=1        # Tamaño de grano óptimo
# =========================================================

TIMESTAMP=$(date +%Y%m%d_%H%M%S)
RESULTS_FILE="results/final_scene5_${TIMESTAMP}.csv"
RUNS=3  # Número de ejecuciones para estadísticas

echo "=============================================="
echo "  EVALUACIÓN FINAL - ESCENARIO 5"
echo "=============================================="
echo "Fecha: $(date)"
echo "Nodo: $(hostname)"
echo ""
echo "Configuración:"
echo "  Hilos: $TBB_NUM_THREADS"
echo "  Particionador: $TBB_PARTITIONER"
echo "  Tamaño de grano: $TBB_GRAIN_SIZE"
echo "  Ejecuciones: $RUNS"
echo ""

# Cabecera
echo "run,time_s,energy_j,power_w,instructions,cycles" > "$RESULTS_FILE"

# Variables para calcular estadísticas
total_time=0
total_energy=0
min_time=999999
max_time=0

for run in $(seq 1 $RUNS); do
    echo "=== Ejecución $run de $RUNS ==="
    
    IMG_OUT="validation_output/final_s5_run${run}.ppm"
    
    perf stat -o perf_temp.txt -e power/energy-pkg/,instructions,cycles \
         "$PAR_BIN" "$CONFIG" "$SCENE" "$IMG_OUT" 2>&1 | grep -v "^$"
    
    # Extraer métricas
    TIME=$(grep "seconds time elapsed" perf_temp.txt | awk '{print $1}')
    ENERGY=$(grep "energy-pkg" perf_temp.txt | awk '{print $1}' | tr -d ',')
    INSTR=$(grep "instructions" perf_temp.txt | awk '{print $1}' | tr -d ',')
    CYCLES=$(grep "cycles" perf_temp.txt | awk '{print $1}' | tr -d ',')
    POWER=$(awk -v e="${ENERGY:-0}" -v t="${TIME:-1}" 'BEGIN {print (t>0 ? e/t : 0)}')
    
    echo "  Tiempo: ${TIME}s"
    echo "  Energía: ${ENERGY}J"
    echo "  Potencia: ${POWER}W"
    echo ""
    
    echo "$run,$TIME,$ENERGY,$POWER,$INSTR,$CYCLES" >> "$RESULTS_FILE"
    
    # Acumular para estadísticas
    total_time=$(awk -v t="$total_time" -v new="$TIME" 'BEGIN {print t+new}')
    total_energy=$(awk -v e="$total_energy" -v new="$ENERGY" 'BEGIN {print e+new}')
    
    # Min/Max
    min_time=$(awk -v min="$min_time" -v t="$TIME" 'BEGIN {print (t<min ? t : min)}')
    max_time=$(awk -v max="$max_time" -v t="$TIME" 'BEGIN {print (t>max ? t : max)}')
done

rm -f perf_temp.txt

# Calcular promedios
avg_time=$(awk -v t="$total_time" -v n="$RUNS" 'BEGIN {printf "%.3f", t/n}')
avg_energy=$(awk -v e="$total_energy" -v n="$RUNS" 'BEGIN {printf "%.1f", e/n}')
avg_power=$(awk -v e="$avg_energy" -v t="$avg_time" 'BEGIN {printf "%.1f", e/t}')

echo "=============================================="
echo "  RESUMEN ESTADÍSTICO"
echo "=============================================="
echo ""
echo "Configuración óptima:"
echo "  Hilos: $TBB_NUM_THREADS"
echo "  Particionador: $TBB_PARTITIONER"
echo "  Tamaño de grano: $TBB_GRAIN_SIZE"
echo ""
echo "Tiempo de ejecución:"
echo "  Promedio: ${avg_time}s"
echo "  Mínimo:   ${min_time}s"
echo "  Máximo:   ${max_time}s"
echo ""
echo "Energía:"
echo "  Promedio: ${avg_energy}J"
echo "  Potencia media: ${avg_power}W"
echo ""
echo "=============================================="
echo "  COMPARACIÓN CON REFERENCIA"
echo "=============================================="
echo "Tiempo referencia (5/10): 175s"
echo "Tu mejor tiempo: ${min_time}s"
SPEEDUP=$(awk -v ref=175 -v best="$min_time" 'BEGIN {printf "%.2f", ref/best}')
echo "Speedup: ${SPEEDUP}x más rápido que la referencia"
echo ""

# Estimación de nota (simplificada)
if (( $(echo "$min_time < 17.5" | bc -l) )); then
    echo "✓ Estimación: Muy por encima del 5/10"
elif (( $(echo "$min_time < 35" | bc -l) )); then
    echo "✓ Estimación: Muy buen rendimiento"
elif (( $(echo "$min_time < 87.5" | bc -l) )); then
    echo "✓ Estimación: Buen rendimiento"
elif (( $(echo "$min_time < 175" | bc -l) )); then
    echo "✓ Estimación: Por encima del 5/10"
else
    echo "⚠ Estimación: Por debajo del 5/10, optimizar más"
fi

echo ""
echo "Resultados guardados en: $RESULTS_FILE"
echo "Imágenes generadas en: validation_output/"
echo ""
echo "Fin: $(date)"
