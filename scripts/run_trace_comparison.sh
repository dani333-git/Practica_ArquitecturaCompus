#!/bin/bash

# Directorios
AOS_BIN="./build/aos/render-aos"
SOA_BIN="./build/soa/render-soa"
IMAGE_DIFF_BIN="./image-diff/build/image-diff"
CONFIG_DIR="./test_data/traces/configs"
SCENE_DIR="./test_data/scenes"
EXPECTED_DIR="./test_data/traces/expected"
OUTPUT_DIR="./trace_results"

# Configuraciones
CONFIGS=("config1lite.txt" "config2lite.txt" "config3lite.txt" "config4lite.txt")
SCENES=("scene1.txt" "scene2.txt" "scene3.txt" "scene4.txt")
EXPECTED_TRACES=("scene1lite.ppm" "scene2lite.ppm" "scene3lite.ppm" "scene4lite.ppm")

# Crear directorio de salida
mkdir -p "$OUTPUT_DIR"

# Función para imprimir encabezados
print_header() {
    echo "========================================================================"
    echo "$1"
    echo "========================================================================"
}

# --- Compilar renderers ---
print_header "Compilando renderers AoS y SoA"
cmake -B build -S . && cmake --build build
if [ $? -ne 0 ]; then
    echo "Error al compilar los renderers. Abortando."
    exit 1
fi
echo "Renderers compilados con éxito."

# --- Ejecutar pruebas ---
for i in {0..3}; do
    CONFIG_FILE="${CONFIGS[$i]}"
    SCENE_FILE="${SCENES[$i]}"
    EXPECTED_FILE="${EXPECTED_TRACES[$i]}"
    TEST_NAME="Test $((i+1)) (${CONFIG_FILE} / ${SCENE_FILE})"

    print_header "$TEST_NAME"

    # Rutas de archivos
    CONFIG_PATH="$CONFIG_DIR/$CONFIG_FILE"
    SCENE_PATH="$SCENE_DIR/$SCENE_FILE"
    EXPECTED_PATH="$EXPECTED_DIR/$EXPECTED_FILE"
    AOS_OUT_PATH="$OUTPUT_DIR/output_aos_$((i+1)).ppm"
    SOA_OUT_PATH="$OUTPUT_DIR/output_soa_$((i+1)).ppm"

    # Verificar que los archivos de entrada existen
    if [ ! -f "$CONFIG_PATH" ] || [ ! -f "$SCENE_PATH" ] || [ ! -f "$EXPECTED_PATH" ]; then
        echo "Error: No se encontraron los archivos necesarios para la prueba."
        echo "Config: $CONFIG_PATH"
        echo "Scene: $SCENE_PATH"
        echo "Expected: $EXPECTED_PATH"
        continue
    fi

    # Ejecutar render-aos
    echo "Ejecutando render-aos..."
    "$AOS_BIN" "$CONFIG_PATH" "$SCENE_PATH" "$AOS_OUT_PATH"
    echo "Salida de AoS guardada en: $AOS_OUT_PATH"

    # Ejecutar render-soa
    echo "Ejecutando render-soa..."
    "$SOA_BIN" "$CONFIG_PATH" "$SCENE_PATH" "$SOA_OUT_PATH"
    echo "Salida de SoA guardada en: $SOA_OUT_PATH"

    # Comparar AoS vs SoA
    echo ""
    echo "--- Comparando AoS vs SoA ---"
    "$IMAGE_DIFF_BIN" "$AOS_OUT_PATH" "$SOA_OUT_PATH"
    
    # Comparar AoS con la salida esperada
    echo ""
    echo "--- Comparando AoS vs Esperada ---"
    "$IMAGE_DIFF_BIN" "$AOS_OUT_PATH" "$EXPECTED_PATH"

    # Comparar SoA con la salida esperada
    echo ""
    echo "--- Comparando SoA vs Esperada ---"
    "$IMAGE_DIFF_BIN" "$SOA_OUT_PATH" "$EXPECTED_PATH"
done

print_header "Pruebas de trazas completadas."
echo "Los resultados se encuentran en el directorio: $OUTPUT_DIR"
