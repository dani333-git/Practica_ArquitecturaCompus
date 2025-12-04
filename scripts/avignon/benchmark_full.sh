#!/bin/bash
#SBATCH --job-name=bench-par-full
#SBATCH --output=results/benchmark-%j.out
#SBATCH --error=results/benchmark-%j.err
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=256
#SBATCH --time=08:00:00
#SBATCH -p stan

# =================================================================
# Script de Benchmark Completo para render-par en Avignon
#
# Este script evalúa sistemáticamente según el enunciado del proyecto:
# 1. Diferentes números de hilos (potencias de 2: 1, 2, 4, ..., 256)
# 2. Diferentes estrategias de particionamiento (simple, static, auto)
# 3. Diferentes tamaños de grano
#
# Se mide rendimiento (tiempo, ciclos, instrucciones) y energía.
# Las evaluaciones se realizan en el nodo STAN del clúster Avignon.
#
# Uso: sbatch -p stan scripts/avignon/benchmark_full.sh
# =================================================================

set -Eeuo pipefail

# --- CONFIGURACIÓN ---
cd "$HOME/render_project_avignon" || exit 1

# Crear directorios
mkdir -p results logs

# Configurar entorno
export PATH="/opt/.old/cmake3.30.4/bin:$PATH"
export PATH="/opt/gcc-14/bin:$PATH"
export LD_LIBRARY_PATH="/opt/gcc-14/lib64${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"

# Rutas
PROJECT_DIR=$(pwd)
BUILD_DIR="${PROJECT_DIR}/out/build/default/par/Release"
RESULTS_DIR="${PROJECT_DIR}/results"
PAR_BIN="${BUILD_DIR}/render-par"

# Archivos de prueba - Usar la escena más representativa
CONFIG="${PROJECT_DIR}/test_data/configs/config1.txt"
SCENE="${PROJECT_DIR}/test_data/scenes/scene1.txt"

# Número de repeticiones por configuración
REPETITIONS=5

echo "==================================================================="
echo "    BENCHMARK COMPLETO DE RENDER-PAR EN AVIGNON (STAN)"
echo "==================================================================="
echo "Fecha: $(date)"
echo "Nodo: $(hostname)"
echo "Ejecutable: ${PAR_BIN}"
echo "Config: ${CONFIG}"
echo "Escena: ${SCENE}"
echo "Repeticiones por configuración: ${REPETITIONS}"
echo "==================================================================="

# Verificar que el ejecutable existe
if [ ! -f "${PAR_BIN}" ]; then
    echo "ERROR: No se encuentra el ejecutable ${PAR_BIN}"
    echo "Por favor, ejecuta primero: sbatch -p stan scripts/avignon/build_avignon.sh"
    exit 1
fi

# Crear archivo de resultados consolidados con timestamp
TIMESTAMP=$(date +%Y%m%d_%H%M%S)
RESULTS_FILE="${RESULTS_DIR}/benchmark_results_${TIMESTAMP}.csv"
echo "threads,partitioner,grain_size,run,time_seconds,instructions,cycles,cache_refs,cache_misses,branches,branch_misses,energy_pkg_joules" > "${RESULTS_FILE}"

# --- FUNCIÓN DE BENCHMARK ---
run_benchmark() {
    local threads=$1
    local partitioner=$2
    local grain_size=$3
    local run_num=$4
    
    local output_ppm="${RESULTS_DIR}/temp_${threads}_${partitioner}_${grain_size}_${run_num}.ppm"
    local perf_cpu="${RESULTS_DIR}/perf_cpu_${threads}_${partitioner}_${grain_size}_${run_num}.txt"
    local perf_nrg="${RESULTS_DIR}/perf_nrg_${threads}_${partitioner}_${grain_size}_${run_num}.txt"
    
    echo ""
    echo "--- [$(date +%H:%M:%S)] threads=${threads}, partitioner=${partitioner}, grain=${grain_size}, run=${run_num} ---"
    
    # Configurar variables de entorno para TBB
    export TBB_NUM_THREADS=${threads}
    export TBB_PARTITIONER=${partitioner}
    export TBB_GRAIN_SIZE=${grain_size}
    
    # Medir con perf stat (CPU)
    perf stat -e instructions,cycles,cache-references,cache-misses,branches,branch-misses \
        -o "${perf_cpu}" \
        "${PAR_BIN}" "${CONFIG}" "${SCENE}" "${output_ppm}" 2>&1 | grep -E "(Tiempo|Render|píxeles|Hilos)"
    
    # Extraer métricas del archivo perf (CPU)
    local time_sec=$(grep "seconds time elapsed" "${perf_cpu}" 2>/dev/null | awk '{print $1}' | tr -d ',' || echo "0")
    local instructions=$(grep " instructions" "${perf_cpu}" 2>/dev/null | awk '{print $1}' | tr -d ',' || echo "0")
    local cycles=$(grep " cycles" "${perf_cpu}" 2>/dev/null | head -1 | awk '{print $1}' | tr -d ',' || echo "0")
    local cache_refs=$(grep "cache-references" "${perf_cpu}" 2>/dev/null | awk '{print $1}' | tr -d ',' || echo "0")
    local cache_misses=$(grep "cache-misses" "${perf_cpu}" 2>/dev/null | awk '{print $1}' | tr -d ',' || echo "0")
    local branches=$(grep " branches" "${perf_cpu}" 2>/dev/null | head -1 | awk '{print $1}' | tr -d ',' || echo "0")
    local branch_misses=$(grep "branch-misses" "${perf_cpu}" 2>/dev/null | awk '{print $1}' | tr -d ',' || echo "0")
    
    # Medir energía
    local energy_pkg="0"
    perf stat -e power/energy-pkg/ -o "${perf_nrg}" \
        "${PAR_BIN}" "${CONFIG}" "${SCENE}" "${output_ppm}" 2>&1 > /dev/null || true
    
    if grep -q "energy-pkg" "${perf_nrg}" 2>/dev/null; then
        energy_pkg=$(grep "energy-pkg" "${perf_nrg}" | awk '{print $1}' | tr -d ',' || echo "0")
    fi
    
    # Escribir al CSV
    echo "${threads},${partitioner},${grain_size},${run_num},${time_sec},${instructions},${cycles},${cache_refs},${cache_misses},${branches},${branch_misses},${energy_pkg}" >> "${RESULTS_FILE}"
    
    # Limpiar archivos temporales
    rm -f "${output_ppm}" "${perf_cpu}" "${perf_nrg}"
    
    echo "   Tiempo: ${time_sec}s | Energía: ${energy_pkg}J"
}

# --- EJECUCIÓN DE BENCHMARKS ---

echo ""
echo "==================================================================="
echo "FASE 1: Evaluación de número de hilos (auto_partitioner, grain=1)"
echo "Probando potencias de 2: 1, 2, 4, 8, 16, 32, 64, 128, 256"
echo "==================================================================="

THREAD_COUNTS="1 2 4 8 16 32 64 128 256"
for threads in ${THREAD_COUNTS}; do
    for run in $(seq 1 ${REPETITIONS}); do
        run_benchmark "${threads}" "auto" "1" "${run}"
    done
done

echo ""
echo "==================================================================="
echo "FASE 2: Evaluación de estrategias de particionamiento"
echo "Usando 128 hilos y grain_size=1"
echo "==================================================================="

PARTITIONERS="simple static auto"
for partitioner in ${PARTITIONERS}; do
    for run in $(seq 1 ${REPETITIONS}); do
        run_benchmark "128" "${partitioner}" "1" "${run}"
    done
done

echo ""
echo "==================================================================="
echo "FASE 3: Evaluación de tamaño de grano (auto_partitioner)"
echo "Usando 128 hilos"
echo "==================================================================="

GRAIN_SIZES="1 2 5 10 25 50 100"
for grain in ${GRAIN_SIZES}; do
    for run in $(seq 1 ${REPETITIONS}); do
        run_benchmark "128" "auto" "${grain}" "${run}"
    done
done

echo ""
echo "==================================================================="
echo "FASE 4: Evaluación cruzada (partitioner × grain_size)"
echo "Usando 128 hilos, tamaños de grano representativos"
echo "==================================================================="

for partitioner in "simple" "static" "auto"; do
    for grain in 1 10 50; do
        for run in $(seq 1 ${REPETITIONS}); do
            run_benchmark "128" "${partitioner}" "${grain}" "${run}"
        done
    done
done

echo ""
echo "==================================================================="
echo "                    BENCHMARK COMPLETADO"
echo "==================================================================="
echo "Resultados guardados en: ${RESULTS_FILE}"
echo "Fecha fin: $(date)"
echo ""

# Crear script de análisis básico
ANALYSIS_FILE="${RESULTS_DIR}/analyze_${TIMESTAMP}.sh"
cat > "${ANALYSIS_FILE}" << 'ANALYSIS'
#!/bin/bash
# Script de análisis básico de resultados
CSV_FILE="$1"
if [ -z "$CSV_FILE" ]; then
    echo "Uso: $0 <archivo_csv>"
    exit 1
fi

echo "=== Resumen de tiempos por número de hilos ==="
awk -F',' 'NR>1 && $2=="auto" && $3==1 {
    sum[$1]+=$5; count[$1]++
} END {
    for(t in sum) printf "Hilos %3d: %.3f s (promedio de %d ejecuciones)\n", t, sum[t]/count[t], count[t]
}' "$CSV_FILE" | sort -t':' -k1 -n

echo ""
echo "=== Resumen de tiempos por particionador (128 hilos, grain=1) ==="
awk -F',' 'NR>1 && $1==128 && $3==1 {
    sum[$2]+=$5; count[$2]++
} END {
    for(p in sum) printf "%s: %.3f s (promedio de %d ejecuciones)\n", p, sum[p]/count[p], count[p]
}' "$CSV_FILE"

echo ""
echo "=== Resumen de energía por número de hilos ==="
awk -F',' 'NR>1 && $2=="auto" && $3==1 && $12>0 {
    sum[$1]+=$12; count[$1]++
} END {
    for(t in sum) printf "Hilos %3d: %.2f J (promedio de %d ejecuciones)\n", t, sum[t]/count[t], count[t]
}' "$CSV_FILE" | sort -t':' -k1 -n
ANALYSIS

chmod +x "${ANALYSIS_FILE}"
echo "Script de análisis creado: ${ANALYSIS_FILE}"
echo "Ejecutar: ${ANALYSIS_FILE} ${RESULTS_FILE}"
