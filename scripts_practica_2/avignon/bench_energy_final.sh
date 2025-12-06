#!/bin/bash
#SBATCH --job-name=final-energy
#SBATCH --output=results/energy-%j.out
#SBATCH --error=results/energy-%j.err
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=64
#SBATCH --time=00:10:00
#SBATCH -p stan

# =================================================================
# BENCHMARK DE ENERGÍA - Solo escenas 1-3 (las más rápidas)
# Para escenas 4-5, usar bench_energy_s4.sh y bench_energy_s5.sh
# =================================================================

set -Eeuo pipefail
export LC_ALL=C  # Para que los decimales sean puntos y no comas

cd "$HOME/render_project_avignon" || exit 1
mkdir -p validation_output

# Configuración del entorno
export PATH="/opt/gcc-14/bin:$PATH"
export LD_LIBRARY_PATH="/opt/gcc-14/lib64${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"

# === TUS PARÁMETROS ÓPTIMOS (Pon aquí lo que te dio mejor resultado) ===
export TBB_NUM_THREADS=64
export TBB_PARTITIONER=auto
export TBB_GRAIN_SIZE=1

# Rutas
PAR_BIN="./out/build/default/par/Release/render-par"
RESULTS_FILE="results/final_energy_metrics.csv"

# Cabecera del CSV
echo "Scene,Run,Time(s),Energy(J),Power(W),Instructions,Cycles" > "$RESULTS_FILE"

echo "=== INICIANDO BENCHMARK FINAL DE ENERGÍA ==="
echo "Configuración: $TBB_NUM_THREADS hilos | $TBB_PARTITIONER | Grano $TBB_GRAIN_SIZE"

# Bucle para las escenas 1-3 (más rápidas, caben en 10 min)
# Para escenas 4-5 (más grandes), usar scripts separados
for i in {1..3}; do
    CONFIG="./test_data_2/configs/config$i.txt"
    SCENE="./test_data_2/scenes/scene$i.txt"
    # Salida de imagen (para comprobar que se ve bien)
    IMG_OUT="validation_output/final_s$i.ppm"
    
    # Comprobar si existen los archivos de entrada
    if [ ! -f "$CONFIG" ]; then
        echo "Saltando Config $i (Archivo no encontrado)"
        continue
    fi

    echo "--- Procesando Escena $i ---"

    # Hacemos 1 repetición por escena (para caber en 10 min)
    for run in {1..1}; do
        echo "  Ejecución $run..."
        
        # EJECUCIÓN CON PERF (Igual que en tu práctica 1, pero adaptado)
        # Medimos: energy-pkg (Joules), instructions, cycles
        perf stat -o perf_temp.txt -e power/energy-pkg/,instructions,cycles \
             "$PAR_BIN" "$CONFIG" "$SCENE" "$IMG_OUT" > /dev/null 2>&1
        
        # --- EXTRACCIÓN DE DATOS (Parsing) ---
        # 1. Tiempo
        TIME=$(grep "seconds time elapsed" perf_temp.txt | awk '{print $1}')
        
        # 2. Energía (Joules)
        ENERGY=$(grep "energy-pkg" perf_temp.txt | awk '{print $1}' | tr -d ',')
        
        # 3. Potencia (Watts) = Energía / Tiempo
        # Usamos awk para dividir porque bash no maneja decimales bien
        POWER=$(awk -v e="$ENERGY" -v t="$TIME" 'BEGIN {print (t>0 ? e/t : 0)}')
        
        # 4. Otros contadores
        INSTR=$(grep "instructions" perf_temp.txt | awk '{print $1}' | tr -d ',')
        CYCLES=$(grep "cycles" perf_temp.txt | awk '{print $1}' | tr -d ',')

        # Guardar en CSV
        echo "$i,$run,$TIME,$ENERGY,$POWER,$INSTR,$CYCLES" >> "$RESULTS_FILE"
    done
done

rm -f perf_temp.txt
echo "=== FIN DEL BENCHMARK ==="
echo "Resultados guardados en: $RESULTS_FILE"
echo "Imágenes generadas en: validation_output/"