#!/bin/bash
#SBATCH --job-name=bench-s5-opt
#SBATCH --output=results/scene5-opt-%j.out
#SBATCH --error=results/scene5-opt-%j.err
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=112
#SBATCH --time=00:10:00
#SBATCH -p stan

# =================================================================
# BENCHMARK ESCENARIO 5 - OPTIMIZACIÓN DE PARÁMETROS
#
# Este script evalúa config5/scene5 (el escenario grande) con
# diferentes configuraciones para encontrar los parámetros óptimos.
#
# Referencia: 175s para 5/10 en la nota
# Objetivo: Conseguir el menor tiempo posible
#
# NOTA: El nodo stan tiene ~112 cores. TBB limita a 111 hilos.
# =================================================================

set -Eeuo pipefail
export LC_ALL=C

cd "$HOME/render_project_avignon" || exit 1
mkdir -p results logs

# Configuración del entorno
export PATH="/opt/gcc-14/bin:$PATH"
export LD_LIBRARY_PATH="/opt/gcc-14/lib64${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"

PAR_BIN="./out/build/default/par/Release/render-par"

# ESCENA 5 - La importante para la evaluación
CONFIG="./test_data_2/configs/config5.txt"
SCENE="./test_data_2/scenes/scene5.txt"

TIMESTAMP=$(date +%Y%m%d_%H%M%S)
RESULTS_FILE="results/scene5_optimization_${TIMESTAMP}.csv"

# Cabecera del CSV
echo "partitioner,threads,grain_size,time_s,energy_j,power_w" > "$RESULTS_FILE"

echo "=============================================="
echo "  BENCHMARK ESCENARIO 5 - OPTIMIZACIÓN"
echo "=============================================="
echo "Fecha: $(date)"
echo "Nodo: $(hostname)"
echo "Config: $CONFIG"
echo "Scene: $SCENE"
echo "Referencia para 5/10: 175 segundos"
echo ""

# Verificar que el ejecutable existe
if [ ! -f "$PAR_BIN" ]; then
    echo "ERROR: Ejecutable no encontrado: $PAR_BIN"
    echo "Ejecuta primero: sbatch -p stan build_avignon.sh"
    exit 1
fi

# =====================================================
# FASE 1: Encontrar el número óptimo de hilos
# Usamos auto_partitioner y grano=1 como baseline
# =====================================================
echo "=== FASE 1: Optimización de número de hilos ==="
echo "Particionador: auto | Grano: 1"
echo ""

# Probar potencias de 2 + valores cercanos al límite de TBB
for threads in 32 64 96 111 128; do
    export TBB_NUM_THREADS=$threads
    export TBB_PARTITIONER=auto
    export TBB_GRAIN_SIZE=1
    
    echo -n "  Hilos=$threads ... "
    
    # Ejecutar con perf para medir energía
    perf stat -o perf_temp.txt -e power/energy-pkg/ \
         "$PAR_BIN" "$CONFIG" "$SCENE" "results/temp_s5.ppm" > /dev/null 2>&1
    
    # Extraer tiempo y energía
    TIME=$(grep "seconds time elapsed" perf_temp.txt | awk '{print $1}')
    ENERGY=$(grep "energy-pkg" perf_temp.txt | awk '{print $1}' | tr -d ',')
    POWER=$(awk -v e="${ENERGY:-0}" -v t="${TIME:-1}" 'BEGIN {print (t>0 ? e/t : 0)}')
    
    echo "Tiempo: ${TIME}s | Energía: ${ENERGY}J"
    echo "auto,$threads,1,$TIME,$ENERGY,$POWER" >> "$RESULTS_FILE"
done

# =====================================================
# FASE 2: Comparar particionadores con mejor # hilos
# =====================================================
echo ""
echo "=== FASE 2: Comparación de particionadores ==="
echo "Hilos: 64 y 111 | Grano: 1"
echo ""

for part in simple static auto; do
    for threads in 64 111; do
        export TBB_NUM_THREADS=$threads
        export TBB_PARTITIONER=$part
        export TBB_GRAIN_SIZE=1
        
        echo -n "  Part=$part, Hilos=$threads ... "
        
        perf stat -o perf_temp.txt -e power/energy-pkg/ \
             "$PAR_BIN" "$CONFIG" "$SCENE" "results/temp_s5.ppm" > /dev/null 2>&1
        
        TIME=$(grep "seconds time elapsed" perf_temp.txt | awk '{print $1}')
        ENERGY=$(grep "energy-pkg" perf_temp.txt | awk '{print $1}' | tr -d ',')
        POWER=$(awk -v e="${ENERGY:-0}" -v t="${TIME:-1}" 'BEGIN {print (t>0 ? e/t : 0)}')
        
        echo "Tiempo: ${TIME}s"
        echo "$part,$threads,1,$TIME,$ENERGY,$POWER" >> "$RESULTS_FILE"
    done
done

# =====================================================
# FASE 3: Optimizar tamaño de grano
# =====================================================
echo ""
echo "=== FASE 3: Optimización de tamaño de grano ==="
echo "Particionador: auto | Hilos: 64"
echo ""

for grain in 1 2 4 8 16; do
    export TBB_NUM_THREADS=64
    export TBB_PARTITIONER=auto
    export TBB_GRAIN_SIZE=$grain
    
    echo -n "  Grano=$grain ... "
    
    perf stat -o perf_temp.txt -e power/energy-pkg/ \
         "$PAR_BIN" "$CONFIG" "$SCENE" "results/temp_s5.ppm" > /dev/null 2>&1
    
    TIME=$(grep "seconds time elapsed" perf_temp.txt | awk '{print $1}')
    ENERGY=$(grep "energy-pkg" perf_temp.txt | awk '{print $1}' | tr -d ',')
    POWER=$(awk -v e="${ENERGY:-0}" -v t="${TIME:-1}" 'BEGIN {print (t>0 ? e/t : 0)}')
    
    echo "Tiempo: ${TIME}s"
    echo "auto,64,$grain,$TIME,$ENERGY,$POWER" >> "$RESULTS_FILE"
done

# Limpiar archivos temporales
rm -f perf_temp.txt results/temp_s5.ppm

echo ""
echo "=============================================="
echo "  RESULTADOS GUARDADOS"
echo "=============================================="
echo "Archivo: $RESULTS_FILE"
echo ""

# Mostrar resumen ordenado por tiempo
echo "=== TOP 5 MEJORES CONFIGURACIONES ==="
echo "(Ordenadas por tiempo ascendente)"
echo ""
sort -t',' -k4 -n "$RESULTS_FILE" | head -6 | tail -5 | \
    awk -F',' '{printf "  %s | %3s hilos | grano %2s | %.2fs | %.1fJ\n", $1, $2, $3, $4, $5}'

echo ""
echo "=== COMPARACIÓN CON REFERENCIA ==="
BEST_TIME=$(sort -t',' -k4 -n "$RESULTS_FILE" | head -2 | tail -1 | cut -d',' -f4)
echo "Mejor tiempo obtenido: ${BEST_TIME}s"
echo "Tiempo referencia (5/10): 175s"
SPEEDUP=$(awk -v ref=175 -v best="$BEST_TIME" 'BEGIN {printf "%.2f", ref/best}')
echo "Speedup vs referencia: ${SPEEDUP}x"

echo ""
echo "Fin: $(date)"
