#!/bin/bash
#SBATCH --job-name=perf-s5
#SBATCH --output=results/perf-s5-%j.out
#SBATCH --error=results/perf-s5-%j.err
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=112
#SBATCH --time=00:10:00
#SBATCH -p stan

# =================================================================
# EVALUACIÓN COMPLETA DE RENDIMIENTO Y ENERGÍA - ESCENARIO 5
#
# Basado en el laboratorio de perf:
# - Ciclos de reloj (cycles)
# - Instrucciones ejecutadas (instructions)
# - IPC (instrucciones por ciclo)
# - Energía consumida (power/energy-pkg/) en Julios
# - Potencia media en Vatios
# - Tiempo de ejecución
#
# Uso: sbatch -p stan bench_perf_completo.sh
# =================================================================

set -Eeuo pipefail
export LC_ALL=C

cd "$HOME/render_project_avignon" || exit 1
mkdir -p results logs

# Configuración del entorno
export PATH="/opt/gcc-14/bin:$PATH"
export LD_LIBRARY_PATH="/opt/gcc-14/lib64${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"

PAR_BIN="./out/build/default/par/Release/render-par"

# Escenario 5 - El importante para la evaluación
CONFIG="./test_data_2/configs/config5.txt"
SCENE="./test_data_2/scenes/scene5.txt"

TIMESTAMP=$(date +%Y%m%d_%H%M%S)
RESULTS_FILE="results/perf_completo_s5_${TIMESTAMP}.csv"
PERF_RAW="results/perf_raw_s5_${TIMESTAMP}.txt"

echo "=============================================="
echo "  EVALUACIÓN DE RENDIMIENTO Y ENERGÍA"
echo "  Escenario 5 (config5/scene5)"
echo "=============================================="
echo "Fecha: $(date)"
echo "Nodo: $(hostname)"
echo ""

# Verificar ejecutable
if [ ! -f "$PAR_BIN" ]; then
    echo "ERROR: Ejecutable no encontrado: $PAR_BIN"
    exit 1
fi

# Mostrar eventos de energía disponibles
echo "=== Eventos de energía disponibles ==="
perf list | grep -i power || echo "No se encontraron eventos power"
echo ""

# Cabecera del CSV con todas las métricas
echo "config,threads,partitioner,grain,run,time_elapsed_s,time_user_s,time_sys_s,cycles,instructions,ipc,branches,branch_misses,cache_refs,cache_misses,energy_pkg_j,power_w" > "$RESULTS_FILE"

# =====================================================
# FUNCIÓN: Ejecutar con perf y extraer métricas
# =====================================================
run_perf_test() {
    local threads=$1
    local partitioner=$2
    local grain=$3
    local run_num=$4
    local output_img="results/temp_perf_s5.ppm"
    
    export TBB_NUM_THREADS=$threads
    export TBB_PARTITIONER=$partitioner
    export TBB_GRAIN_SIZE=$grain
    
    echo "--- Config: $threads hilos | $partitioner | grano $grain | Run $run_num ---"
    
    # Ejecutar con perf stat -a (todas las CPUs) y múltiples eventos
    # Eventos según el laboratorio:
    # - cycles, instructions (rendimiento básico)
    # - branches, branch-misses (predicción de saltos)
    # - cache-references, cache-misses (caché)
    # - power/energy-pkg/ (energía)
    
    perf stat -a -o perf_temp.txt \
        -e cycles,instructions,branches,branch-misses,cache-references,cache-misses,power/energy-pkg/ \
        "$PAR_BIN" "$CONFIG" "$SCENE" "$output_img" 2>&1 | head -20
    
    # Extraer métricas del archivo de perf
    # Tiempo
    TIME_ELAPSED=$(grep "seconds time elapsed" perf_temp.txt | awk '{print $1}' | tr -d ',')
    TIME_USER=$(grep "seconds user" perf_temp.txt | awk '{print $1}' | tr -d ',')
    TIME_SYS=$(grep "seconds sys" perf_temp.txt | awk '{print $1}' | tr -d ',')
    
    # Rendimiento
    CYCLES=$(grep -E "^\s+[0-9].*cycles" perf_temp.txt | head -1 | awk '{print $1}' | tr -d ',.')
    INSTRUCTIONS=$(grep "instructions" perf_temp.txt | awk '{print $1}' | tr -d ',.')
    
    # IPC (instrucciones por ciclo)
    if [ -n "$CYCLES" ] && [ "$CYCLES" != "0" ] && [ -n "$INSTRUCTIONS" ]; then
        IPC=$(awk -v i="$INSTRUCTIONS" -v c="$CYCLES" 'BEGIN {printf "%.3f", i/c}')
    else
        IPC="0"
    fi
    
    # Branches
    BRANCHES=$(grep -E "^\s+[0-9].*branches" perf_temp.txt | head -1 | awk '{print $1}' | tr -d ',.')
    BRANCH_MISSES=$(grep "branch-misses" perf_temp.txt | awk '{print $1}' | tr -d ',.')
    
    # Caché
    CACHE_REFS=$(grep "cache-references" perf_temp.txt | awk '{print $1}' | tr -d ',.')
    CACHE_MISSES=$(grep "cache-misses" perf_temp.txt | awk '{print $1}' | tr -d ',.')
    
    # Energía (Julios)
    ENERGY=$(grep "energy-pkg" perf_temp.txt | awk '{print $1}' | tr -d ',')
    
    # Potencia (Vatios = Julios / segundos)
    if [ -n "$ENERGY" ] && [ -n "$TIME_ELAPSED" ]; then
        POWER=$(awk -v e="$ENERGY" -v t="$TIME_ELAPSED" 'BEGIN {printf "%.2f", (t>0 ? e/t : 0)}')
    else
        POWER="0"
    fi
    
    # Mostrar resumen
    echo "  Tiempo: ${TIME_ELAPSED}s (user: ${TIME_USER}s, sys: ${TIME_SYS}s)"
    echo "  Ciclos: $CYCLES | Instrucciones: $INSTRUCTIONS | IPC: $IPC"
    echo "  Energía: ${ENERGY}J | Potencia: ${POWER}W"
    echo ""
    
    # Guardar en CSV
    echo "s5,$threads,$partitioner,$grain,$run_num,$TIME_ELAPSED,$TIME_USER,$TIME_SYS,$CYCLES,$INSTRUCTIONS,$IPC,$BRANCHES,$BRANCH_MISSES,$CACHE_REFS,$CACHE_MISSES,$ENERGY,$POWER" >> "$RESULTS_FILE"
    
    # Guardar salida raw de perf para referencia
    echo "=== Run: $threads hilos | $partitioner | grano $grain ===" >> "$PERF_RAW"
    cat perf_temp.txt >> "$PERF_RAW"
    echo "" >> "$PERF_RAW"
    
    rm -f "$output_img"
}

# =====================================================
# EVALUACIONES
# =====================================================

echo "=== FASE 1: Evaluación por número de hilos ==="
echo "(Particionador: auto, Grano: 1)"
echo ""

for threads in 1 16 32 64 96 111; do
    run_perf_test $threads "auto" 1 1
done

echo ""
echo "=== FASE 2: Evaluación por particionador ==="
echo "(Hilos: 64, Grano: 1)"
echo ""

for part in simple static auto; do
    run_perf_test 64 "$part" 1 1
done

echo ""
echo "=== FASE 3: Evaluación por tamaño de grano ==="
echo "(Hilos: 64, Particionador: auto)"
echo ""

for grain in 1 4 8 16; do
    run_perf_test 64 "auto" $grain 1
done

# Limpiar
rm -f perf_temp.txt

echo ""
echo "=============================================="
echo "  RESULTADOS GUARDADOS"
echo "=============================================="
echo "CSV: $RESULTS_FILE"
echo "Raw: $PERF_RAW"
echo ""

# Resumen
echo "=== RESUMEN: Mejores configuraciones por tiempo ==="
echo ""
sort -t',' -k6 -n "$RESULTS_FILE" | head -6 | tail -5 | \
    awk -F',' '{printf "Hilos=%3s | Part=%-6s | Grano=%2s | Tiempo=%.2fs | IPC=%.2f | Energía=%.1fJ | Potencia=%.1fW\n", $2, $3, $4, $6, $11, $16, $17}'

echo ""
echo "=== COMPARACIÓN CON REFERENCIA ==="
BEST_TIME=$(sort -t',' -k6 -n "$RESULTS_FILE" | head -2 | tail -1 | cut -d',' -f6)
BEST_ENERGY=$(sort -t',' -k6 -n "$RESULTS_FILE" | head -2 | tail -1 | cut -d',' -f16)
echo "Mejor tiempo: ${BEST_TIME}s"
echo "Energía asociada: ${BEST_ENERGY}J"
echo "Referencia (5/10): 175s"

if [ -n "$BEST_TIME" ]; then
    SPEEDUP=$(awk -v ref=175 -v best="$BEST_TIME" 'BEGIN {printf "%.2f", ref/best}')
    echo "Speedup vs referencia: ${SPEEDUP}x"
fi

echo ""
echo "Fin: $(date)"
