#!/bin/bash
#SBATCH --job-name=all-scenes
#SBATCH --output=results/all-scenes-%j.out
#SBATCH --error=results/all-scenes-%j.err
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=112
#SBATCH --time=00:10:00
#SBATCH -p stan

# =================================================================
# EVALUACIÓN DE TODAS LAS ESCENAS (1-5)
#
# Ejecuta todas las configuraciones con los parámetros óptimos
# para generar datos de rendimiento y energía de cada escena.
# =================================================================

set -Eeuo pipefail
export LC_ALL=C

cd "$HOME/render_project_avignon" || exit 1
mkdir -p results validation_output

export PATH="/opt/gcc-14/bin:$PATH"
export LD_LIBRARY_PATH="/opt/gcc-14/lib64${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"

PAR_BIN="./out/build/default/par/Release/render-par"

# Configuración óptima
export TBB_NUM_THREADS=64
export TBB_PARTITIONER=auto
export TBB_GRAIN_SIZE=1

TIMESTAMP=$(date +%Y%m%d_%H%M%S)
RESULTS_FILE="results/todas_escenas_${TIMESTAMP}.csv"

echo "=============================================="
echo "  EVALUACIÓN DE TODAS LAS ESCENAS"
echo "=============================================="
echo "Fecha: $(date)"
echo "Config: $TBB_NUM_THREADS hilos | $TBB_PARTITIONER | grano $TBB_GRAIN_SIZE"
echo ""

# Cabecera
echo "scene,time_s,cycles,instructions,ipc,energy_j,power_w" > "$RESULTS_FILE"

for scene_num in 1 2 3 4 5; do
    CONFIG="./test_data_2/configs/config${scene_num}.txt"
    SCENE="./test_data_2/scenes/scene${scene_num}.txt"
    IMG_OUT="validation_output/scene${scene_num}_opt.ppm"
    
    if [ ! -f "$CONFIG" ] || [ ! -f "$SCENE" ]; then
        echo "⚠ Escena $scene_num no encontrada, saltando..."
        continue
    fi
    
    echo "=== Escena $scene_num ==="
    echo "Config: $CONFIG"
    echo "Scene: $SCENE"
    
    perf stat -a -o perf_temp.txt \
        -e cycles,instructions,power/energy-pkg/ \
        "$PAR_BIN" "$CONFIG" "$SCENE" "$IMG_OUT" 2>&1 | grep "✓" || true
    
    TIME=$(grep "seconds time elapsed" perf_temp.txt | awk '{print $1}' | tr -d ',')
    CYCLES=$(grep -E "^\s+[0-9].*cycles\s" perf_temp.txt | head -1 | awk '{print $1}' | tr -d ',.')
    INSTRUCTIONS=$(grep "instructions" perf_temp.txt | awk '{print $1}' | tr -d ',.')
    IPC=$(grep "insn per cycle" perf_temp.txt | awk -F'#' '{print $2}' | awk '{print $1}')
    ENERGY=$(grep "energy-pkg" perf_temp.txt | awk '{print $1}' | tr -d ',')
    POWER=$(awk -v e="${ENERGY:-0}" -v t="${TIME:-1}" 'BEGIN {printf "%.2f", (t>0 ? e/t : 0)}')
    
    echo "  Tiempo: ${TIME}s | Energía: ${ENERGY}J | IPC: ${IPC:-N/A}"
    echo ""
    
    echo "$scene_num,$TIME,$CYCLES,$INSTRUCTIONS,${IPC:-0},${ENERGY:-0},$POWER" >> "$RESULTS_FILE"
done

rm -f perf_temp.txt

echo ""
echo "=== RESUMEN ==="
echo ""
cat "$RESULTS_FILE" | column -t -s','
echo ""
echo "Resultados guardados en: $RESULTS_FILE"
echo "Imágenes generadas en: validation_output/"
echo ""
echo "Fin: $(date)"
