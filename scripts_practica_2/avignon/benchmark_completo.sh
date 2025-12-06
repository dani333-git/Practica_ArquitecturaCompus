#!/bin/bash
#SBATCH --job-name=bench-full
#SBATCH --output=results/full-%j.out
#SBATCH --error=results/full-%j.err
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=64
#SBATCH --time=00:10:00
#SBATCH -p stan

# =================================================================
# BENCHMARK COMPLETO (REDUCIDO) - Evaluación de Rendimiento
#
# NOTA: Límite de 10 min en Avignon, así que usamos:
# - Config1/Scene1 (más pequeña)
# - Menos combinaciones de grano
# - Solo 1 run por configuración
#
# Para evaluación completa, lanzar múltiples jobs o usar
# los scripts individuales (bench_hilos, bench_part, bench_grano)
# =================================================================

set -Eeuo pipefail
export LC_ALL=C

cd "$HOME/render_project_avignon" || exit 1
mkdir -p results

# Configuración del entorno
export PATH="/opt/gcc-14/bin:$PATH"
export LD_LIBRARY_PATH="/opt/gcc-14/lib64${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"

PAR_BIN="./out/build/default/par/Release/render-par"

# Usar config1/scene1 que es más rápido para caber en 10 minutos
CONFIG="./test_data_2/configs/config1.txt"
SCENE="./test_data_2/scenes/scene1.txt"

RESULTS_FILE="results/benchmark_completo_$(date +%Y%m%d_%H%M%S).csv"
ENERGY_FILE="results/energy_completo_$(date +%Y%m%d_%H%M%S).csv"

# Cabeceras
echo "partitioner,threads,grain_size,run,time_s" > "$RESULTS_FILE"
echo "partitioner,threads,grain_size,run,time_s,energy_j,power_w,instructions,cycles" > "$ENERGY_FILE"

echo "=== BENCHMARK COMPLETO RENDER-PAR ==="
echo "Fecha: $(date)"
echo "Config: $CONFIG"
echo "Scene: $SCENE"
echo ""

# Número de repeticiones por configuración (reducido para caber en 10 min)
RUNS=1

# Arrays de configuración (reducidos para 10 min)
PARTITIONERS=("simple" "static" "auto")
THREADS=(1 4 16 64 256)  # Reducido: solo 5 valores clave
GRAINS=(1 10 50)         # Reducido: solo 3 valores

total_configs=$((${#PARTITIONERS[@]} * ${#THREADS[@]} * ${#GRAINS[@]} * RUNS))
current=0

echo "Total de ejecuciones: $total_configs"
echo ""

# ====== BUCLE PRINCIPAL ======
for part in "${PARTITIONERS[@]}"; do
    for threads in "${THREADS[@]}"; do
        for grain in "${GRAINS[@]}"; do
            
            export TBB_PARTITIONER=$part
            export TBB_NUM_THREADS=$threads
            export TBB_GRAIN_SIZE=$grain
            
            for run in $(seq 1 $RUNS); do
                current=$((current + 1))
                progress=$((current * 100 / total_configs))
                
                echo -ne "\r[$progress%] Part=$part, Hilos=$threads, Grano=$grain, Run=$run    "
                
                # Ejecutar con perf para medir energía
                perf stat -o perf_temp.txt -e power/energy-pkg/,instructions,cycles \
                     "$PAR_BIN" "$CONFIG" "$SCENE" "results/temp.ppm" > /dev/null 2>&1
                
                # Extraer métricas
                TIME=$(grep "seconds time elapsed" perf_temp.txt | awk '{print $1}')
                ENERGY=$(grep "energy-pkg" perf_temp.txt | awk '{print $1}' | tr -d ',')
                INSTR=$(grep "instructions" perf_temp.txt | awk '{print $1}' | tr -d ',')
                CYCLES=$(grep "cycles" perf_temp.txt | awk '{print $1}' | tr -d ',')
                
                # Calcular potencia
                POWER=$(awk -v e="$ENERGY" -v t="$TIME" 'BEGIN {print (t>0 ? e/t : 0)}')
                
                # Guardar resultados
                echo "$part,$threads,$grain,$run,$TIME" >> "$RESULTS_FILE"
                echo "$part,$threads,$grain,$run,$TIME,$ENERGY,$POWER,$INSTR,$CYCLES" >> "$ENERGY_FILE"
            done
        done
    done
done

echo ""
echo ""
echo "=== BENCHMARK COMPLETADO ==="
echo "Resultados guardados en:"
echo "  - $RESULTS_FILE (tiempos)"
echo "  - $ENERGY_FILE (energía completa)"

# Limpiar archivos temporales
rm -f perf_temp.txt results/temp.ppm

echo ""
echo "=== RESUMEN RÁPIDO ==="
echo "Mejor configuración (menor tiempo promedio):"
# Calcular promedios y mostrar el mejor
awk -F',' 'NR>1 {
    key=$1","$2","$3;
    sum[key]+=$5;
    count[key]++
}
END {
    best_time=999999;
    for(k in sum) {
        avg=sum[k]/count[k];
        if(avg < best_time) {
            best_time=avg;
            best_key=k;
        }
    }
    print "  " best_key " -> " best_time "s (promedio)"
}' "$RESULTS_FILE"

echo ""
echo "Fin: $(date)"
