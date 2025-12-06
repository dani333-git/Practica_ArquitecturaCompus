#!/bin/bash
#SBATCH --job-name=validate-s5
#SBATCH --output=results/validate-s5-%j.out
#SBATCH --error=results/validate-s5-%j.err
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=4
#SBATCH --time=00:05:00
#SBATCH -p stan

# =================================================================
# VALIDACIÓN DE IMÁGENES - ESCENARIO 5
#
# Compara la imagen generada con la imagen de referencia
# y calcula las métricas de diferencia (max_diff, RMS)
#
# IMPORTANTE: El foro menciona que RMS debería ser bajo (~16 o menos)
# =================================================================

set -Eeuo pipefail

cd "$HOME/render_project_avignon" || exit 1
mkdir -p validation_output

# Configuración del entorno
export PATH="/opt/gcc-14/bin:$PATH"
export LD_LIBRARY_PATH="/opt/gcc-14/lib64${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"

PAR_BIN="./out/build/default/par/Release/render-par"
IMAGE_DIFF="./image-diff/image-diff"  # Si tienes el comparador

# Archivos
CONFIG="./test_data_2/configs/config5.txt"
SCENE="./test_data_2/scenes/scene5.txt"
OUTPUT_IMG="validation_output/scene5_test.ppm"

# Configuración óptima
export TBB_NUM_THREADS=64
export TBB_PARTITIONER=auto
export TBB_GRAIN_SIZE=1

echo "=============================================="
echo "  VALIDACIÓN DE IMAGEN - ESCENARIO 5"
echo "=============================================="
echo "Fecha: $(date)"
echo ""

# Generar imagen
echo "Generando imagen..."
"$PAR_BIN" "$CONFIG" "$SCENE" "$OUTPUT_IMG"

echo ""
echo "Imagen generada: $OUTPUT_IMG"
ls -la "$OUTPUT_IMG"

# Si existe el comparador de imágenes, usarlo
if [ -f "$IMAGE_DIFF" ]; then
    echo ""
    echo "=== Comparación con referencia ==="
    
    # Buscar imagen de referencia
    REF_IMG="./test_data_2/expected/scene5.ppm"
    if [ -f "$REF_IMG" ]; then
        "$IMAGE_DIFF" "$REF_IMG" "$OUTPUT_IMG"
    else
        echo "No se encontró imagen de referencia en: $REF_IMG"
        echo "Listando archivos de referencia disponibles:"
        find ./test_data_2 -name "*.ppm" 2>/dev/null || echo "No hay archivos .ppm"
    fi
else
    echo ""
    echo "Nota: No se encontró el comparador de imágenes."
    echo "Para validar manualmente, puedes usar ImageMagick:"
    echo "  compare -metric RMSE imagen_generada.ppm imagen_referencia.ppm diff.ppm"
fi

# Mostrar primeras líneas del PPM para verificar formato
echo ""
echo "=== Verificación del formato PPM ==="
head -3 "$OUTPUT_IMG"
echo "..."
echo "(Total de bytes: $(wc -c < "$OUTPUT_IMG"))"

echo ""
echo "Fin: $(date)"
