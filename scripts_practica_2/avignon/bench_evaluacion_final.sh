#!/bin/bash
#SBATCH --job-name=eval-final
#SBATCH --output=results/eval-final-%j.out
#SBATCH --error=results/eval-final-%j.err
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=112
#SBATCH --time=00:10:00
#SBATCH -p stan

# =================================================================
# EVALUACIÓN FINAL DE RENDIMIENTO Y ENERGÍA
#
# Script para la entrega final del proyecto.
# Ejecuta la configuración óptima múltiples veces y genera
# estadísticas completas según el laboratorio de perf.
#
# IMPORTANTE: Modifica TBB_* con los valores óptimos encontrados
# =================================================================

set -Eeuo pipefail
export LC_ALL=C

cd "$HOME/render_project_avignon" || exit 1
mkdir -p results validation_output

export PATH="/opt/gcc-14/bin:$PATH"
export LD_LIBRARY_PATH="/opt/gcc-14/lib64${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"

PAR_BIN="./out/build/default/par/Release/render-par"
CONFIG="./test_data_2/configs/config5.txt"
SCENE="./test_data_2/scenes/scene5.txt"

# =========================================================
# CONFIGURACIÓN ÓPTIMA - MODIFICA ESTOS VALORES
# según los resultados de bench_perf_completo.sh
# =========================================================
export TBB_NUM_THREADS=64
export TBB_PARTITIONER=auto
export TBB_GRAIN_SIZE=1
# =========================================================

TIMESTAMP=$(date +%Y%m%d_%H%M%S)
RESULTS_FILE="results/evaluacion_final_${TIMESTAMP}.csv"
SUMMARY_FILE="results/resumen_final_${TIMESTAMP}.txt"
RUNS=3

echo "=============================================="
echo "  EVALUACIÓN FINAL - PROYECTO PARALELO"
echo "=============================================="
echo "Fecha: $(date)"
echo "Nodo: $(hostname)"
echo ""
echo "Configuración óptima seleccionada:"
echo "  Hilos: $TBB_NUM_THREADS"
echo "  Particionador: $TBB_PARTITIONER"
echo "  Tamaño de grano: $TBB_GRAIN_SIZE"
echo "  Número de ejecuciones: $RUNS"
echo ""

# Cabecera CSV
echo "run,time_elapsed_s,time_user_s,time_sys_s,cpus_used,cycles,instructions,ipc,ghz,branches,branch_misses,branch_miss_pct,cache_refs,cache_misses,cache_miss_pct,energy_pkg_j,power_w" > "$RESULTS_FILE"

# Variables para estadísticas
declare -a times=()
declare -a energies=()
declare -a powers=()
declare -a ipcs=()

for run in $(seq 1 $RUNS); do
    echo "=== Ejecución $run de $RUNS ==="
    
    IMG_OUT="validation_output/final_s5_run${run}.ppm"
    
    # Ejecutar con perf stat -a (importante: -a para todas las CPUs)
    perf stat -a -o perf_temp.txt \
        -e cycles,instructions,branches,branch-misses,cache-references,cache-misses,power/energy-pkg/ \
        "$PAR_BIN" "$CONFIG" "$SCENE" "$IMG_OUT" 2>&1 | grep -E "^(✓|Parámetros|Config)" || true
    
    # Extraer todas las métricas
    TIME_ELAPSED=$(grep "seconds time elapsed" perf_temp.txt | awk '{print $1}' | tr -d ',')
    TIME_USER=$(grep "seconds user" perf_temp.txt | awk '{print $1}' | tr -d ',')
    TIME_SYS=$(grep "seconds sys" perf_temp.txt | awk '{print $1}' | tr -d ',')
    
    # CPUs utilizadas
    CPUS_USED=$(grep "CPUs utilized" perf_temp.txt | awk '{print $5}' | tr -d '#')
    
    # Ciclos e instrucciones
    CYCLES=$(grep -E "^\s+[0-9].*cycles\s" perf_temp.txt | head -1 | awk '{print $1}' | tr -d ',.')
    INSTRUCTIONS=$(grep "instructions" perf_temp.txt | awk '{print $1}' | tr -d ',.')
    
    # IPC y GHz
    IPC=$(grep "insn per cycle" perf_temp.txt | awk -F'#' '{print $2}' | awk '{print $1}')
    GHZ=$(grep "GHz" perf_temp.txt | awk -F'#' '{print $2}' | awk '{print $1}')
    
    # Branches
    BRANCHES=$(grep -E "^\s+[0-9].*branches\s" perf_temp.txt | head -1 | awk '{print $1}' | tr -d ',.')
    BRANCH_MISSES=$(grep "branch-misses" perf_temp.txt | awk '{print $1}' | tr -d ',.')
    BRANCH_MISS_PCT=$(grep "branch-misses" perf_temp.txt | awk -F'#' '{print $2}' | awk '{print $1}' | tr -d ' %')
    
    # Caché
    CACHE_REFS=$(grep "cache-references" perf_temp.txt | awk '{print $1}' | tr -d ',.')
    CACHE_MISSES=$(grep "cache-misses" perf_temp.txt | awk '{print $1}' | tr -d ',.')
    CACHE_MISS_PCT=$(grep "cache-misses" perf_temp.txt | awk -F'#' '{print $2}' | awk '{print $1}' | tr -d ' %')
    
    # Energía
    ENERGY=$(grep "energy-pkg" perf_temp.txt | awk '{print $1}' | tr -d ',')
    
    # Potencia
    if [ -n "$ENERGY" ] && [ -n "$TIME_ELAPSED" ]; then
        POWER=$(awk -v e="$ENERGY" -v t="$TIME_ELAPSED" 'BEGIN {printf "%.2f", (t>0 ? e/t : 0)}')
    else
        POWER="0"
    fi
    
    # Mostrar resumen de esta ejecución
    echo "  Tiempo: ${TIME_ELAPSED}s"
    echo "  CPUs utilizadas: ${CPUS_USED:-N/A}"
    echo "  IPC: ${IPC:-N/A} | Frecuencia: ${GHZ:-N/A} GHz"
    echo "  Energía: ${ENERGY:-N/A}J | Potencia: ${POWER}W"
    echo "  Cache miss: ${CACHE_MISS_PCT:-N/A}%"
    echo ""
    
    # Guardar en CSV
    echo "$run,$TIME_ELAPSED,$TIME_USER,$TIME_SYS,${CPUS_USED:-0},$CYCLES,$INSTRUCTIONS,${IPC:-0},${GHZ:-0},$BRANCHES,$BRANCH_MISSES,${BRANCH_MISS_PCT:-0},$CACHE_REFS,$CACHE_MISSES,${CACHE_MISS_PCT:-0},${ENERGY:-0},$POWER" >> "$RESULTS_FILE"
    
    # Acumular para estadísticas
    times+=("$TIME_ELAPSED")
    energies+=("${ENERGY:-0}")
    powers+=("$POWER")
    ipcs+=("${IPC:-0}")
done

rm -f perf_temp.txt

# =====================================================
# CÁLCULO DE ESTADÍSTICAS
# =====================================================

# Calcular promedios y min/max
calc_stats() {
    local -n arr=$1
    local sum=0
    local min=${arr[0]}
    local max=${arr[0]}
    
    for val in "${arr[@]}"; do
        sum=$(awk -v s="$sum" -v v="$val" 'BEGIN {print s+v}')
        min=$(awk -v m="$min" -v v="$val" 'BEGIN {print (v<m ? v : m)}')
        max=$(awk -v m="$max" -v v="$val" 'BEGIN {print (v>m ? v : m)}')
    done
    
    local avg=$(awk -v s="$sum" -v n="${#arr[@]}" 'BEGIN {printf "%.3f", s/n}')
    echo "$avg $min $max"
}

read time_avg time_min time_max <<< $(calc_stats times)
read energy_avg energy_min energy_max <<< $(calc_stats energies)
read power_avg power_min power_max <<< $(calc_stats powers)
read ipc_avg ipc_min ipc_max <<< $(calc_stats ipcs)

# =====================================================
# GENERAR RESUMEN
# =====================================================

{
echo "=============================================="
echo "  RESUMEN DE EVALUACIÓN FINAL"
echo "=============================================="
echo ""
echo "Fecha: $(date)"
echo "Escenario: config5/scene5 (1800px, 30 samples)"
echo ""
echo "CONFIGURACIÓN ÓPTIMA:"
echo "  Hilos: $TBB_NUM_THREADS"
echo "  Particionador: $TBB_PARTITIONER"
echo "  Tamaño de grano: $TBB_GRAIN_SIZE"
echo ""
echo "RENDIMIENTO (${RUNS} ejecuciones):"
echo "  Tiempo promedio: ${time_avg}s"
echo "  Tiempo mínimo:   ${time_min}s"
echo "  Tiempo máximo:   ${time_max}s"
echo ""
echo "ENERGÍA:"
echo "  Energía promedio: ${energy_avg}J"
echo "  Energía mínima:   ${energy_min}J"
echo "  Energía máxima:   ${energy_max}J"
echo ""
echo "POTENCIA:"
echo "  Potencia promedio: ${power_avg}W"
echo "  Potencia mínima:   ${power_min}W"
echo "  Potencia máxima:   ${power_max}W"
echo ""
echo "IPC (Instrucciones por Ciclo):"
echo "  IPC promedio: ${ipc_avg}"
echo "  IPC mínimo:   ${ipc_min}"
echo "  IPC máximo:   ${ipc_max}"
echo ""
echo "=============================================="
echo "  COMPARACIÓN CON REFERENCIA"
echo "=============================================="
echo ""
echo "Tiempo de referencia (5/10): 175 segundos"
echo "Tu mejor tiempo: ${time_min}s"

SPEEDUP=$(awk -v ref=175 -v best="$time_min" 'BEGIN {printf "%.2f", ref/best}')
echo "Speedup vs referencia: ${SPEEDUP}x"
echo ""

# Estimación de nota
echo "ESTIMACIÓN DE RENDIMIENTO:"
if (( $(echo "$time_min < 17.5" | bc -l) )); then
    echo "  ✓✓✓ EXCELENTE: >10x más rápido que referencia"
elif (( $(echo "$time_min < 35" | bc -l) )); then
    echo "  ✓✓ MUY BUENO: 5-10x más rápido que referencia"
elif (( $(echo "$time_min < 87.5" | bc -l) )); then
    echo "  ✓ BUENO: 2-5x más rápido que referencia"
elif (( $(echo "$time_min < 175" | bc -l) )); then
    echo "  ✓ ACEPTABLE: Mejor que referencia (5/10)"
else
    echo "  ⚠ MEJORAR: Por debajo de la referencia"
fi

echo ""
echo "=============================================="
echo "  ARCHIVOS GENERADOS"
echo "=============================================="
echo "Datos CSV: $RESULTS_FILE"
echo "Resumen: $SUMMARY_FILE"
echo "Imágenes: validation_output/final_s5_run*.ppm"

} | tee "$SUMMARY_FILE"

echo ""
echo "Fin: $(date)"
