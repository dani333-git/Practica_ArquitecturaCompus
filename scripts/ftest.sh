#!/bin/bash

# ==============================================================================
# Script: ftest.sh
# Descripción: Pruebas funcionales para render-aos y render-soa
# Verifica que los programas manejen correctamente casos de éxito y error
# ==============================================================================

set +e  # No salir automáticamente en errores (queremos capturarlos)

# Colores para output
GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

echo "========================================"
echo " PRUEBAS FUNCIONALES - render-2025"
echo "========================================"
echo ""

# Directorios
BUILD_DIR="/workspace/out/build/default"
TEST_DATA_DIR="/workspace/test_data"
OUTPUT_DIR="/tmp/ftest_output"

# Ejecutables
RENDER_AOS="$BUILD_DIR/aos/Release/render-aos"
RENDER_SOA="$BUILD_DIR/soa/Release/render-soa"

# Contadores
TOTAL_TESTS=0
PASSED_TESTS=0
FAILED_TESTS=0

# Crear directorio de salida temporal
mkdir -p "$OUTPUT_DIR"

# ==============================================================================
# Función para ejecutar un test de éxito
# ==============================================================================
test_success() {
  local test_name="$1"
  local executable="$2"
  local config_file="$3"
  local scene_file="$4"
  local output_file="$5"
  
  TOTAL_TESTS=$((TOTAL_TESTS + 1))
  
  echo -n "  [$TOTAL_TESTS] $test_name... "
  
  # Ejecutar el programa
  "$executable" "$config_file" "$scene_file" "$output_file" > /dev/null 2>&1
  exit_code=$?
  
  # Verificar que el código de salida sea 0
  if [ $exit_code -ne 0 ]; then
    echo -e "${RED}✗ FALLÓ (exit code: $exit_code)${NC}"
    FAILED_TESTS=$((FAILED_TESTS + 1))
    return 1
  fi
  
  # Verificar que el archivo de salida se creó
  if [ ! -f "$output_file" ]; then
    echo -e "${RED}✗ FALLÓ (archivo no generado)${NC}"
    FAILED_TESTS=$((FAILED_TESTS + 1))
    return 1
  fi
  
  # Verificar que el archivo tiene contenido válido (cabecera PPM)
  if ! head -n 1 "$output_file" | grep -q "P3"; then
    echo -e "${RED}✗ FALLÓ (formato PPM inválido)${NC}"
    FAILED_TESTS=$((FAILED_TESTS + 1))
    return 1
  fi
  
  echo -e "${GREEN}✓ PASÓ${NC}"
  PASSED_TESTS=$((PASSED_TESTS + 1))
  return 0
}

# ==============================================================================
# Función para ejecutar un test de error
# ==============================================================================
test_failure() {
  local test_name="$1"
  local executable="$2"
  shift 2
  local args=("$@")
  
  TOTAL_TESTS=$((TOTAL_TESTS + 1))
  
  echo -n "  [$TOTAL_TESTS] $test_name... "
  
  # Ejecutar el programa (esperamos que falle)
  "$executable" "${args[@]}" > /dev/null 2>&1
  exit_code=$?
  
  # Verificar que el código de salida sea 1 (error)
  if [ $exit_code -eq 1 ]; then
    echo -e "${GREEN}✓ PASÓ (detectó error correctamente)${NC}"
    PASSED_TESTS=$((PASSED_TESTS + 1))
    return 0
  else
    echo -e "${RED}✗ FALLÓ (exit code: $exit_code, esperado: 1)${NC}"
    FAILED_TESTS=$((FAILED_TESTS + 1))
    return 1
  fi
}

# ==============================================================================
# Verificar que los ejecutables existen
# ==============================================================================
echo "Verificando ejecutables..."

if [ ! -f "$RENDER_AOS" ]; then
  echo -e "${RED}✗ ERROR: No se encontró render-aos en $RENDER_AOS${NC}"
  exit 1
fi

if [ ! -f "$RENDER_SOA" ]; then
  echo -e "${RED}✗ ERROR: No se encontró render-soa in $RENDER_SOA${NC}"
  exit 1
fi

echo -e "${GREEN}✓ Ejecutables encontrados${NC}"
echo ""

# ==============================================================================
# PRUEBAS DE ÉXITO
# ==============================================================================

echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo -e "${BLUE}  PRUEBAS DE ÉXITO${NC}"
echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo ""

echo "render-aos:"
test_success \
  "Configuración y escena válidas" \
  "$RENDER_AOS" \
  "$TEST_DATA_DIR/configs/valid_config.txt" \
  "$TEST_DATA_DIR/scenes/valid_scene.txt" \
  "$OUTPUT_DIR/test_aos_valid.ppm"

test_success \
  "Escena y config originales" \
  "$RENDER_AOS" \
  "/workspace/config.txt" \
  "$TEST_DATA_DIR/scenes/valid_scene.txt" \
  "$OUTPUT_DIR/test_aos_original.ppm"

echo ""
echo "render-soa:"
test_success \
  "Configuración y escena válidas" \
  "$RENDER_SOA" \
  "$TEST_DATA_DIR/configs/valid_config.txt" \
  "$TEST_DATA_DIR/scenes/valid_scene.txt" \
  "$OUTPUT_DIR/test_soa_valid.ppm"

test_success \
  "Escena y config originales" \
  "$RENDER_SOA" \
  "/workspace/config.txt" \
  "$TEST_DATA_DIR/scenes/valid_scene.txt" \
  "$OUTPUT_DIR/test_soa_original.ppm"

echo ""

# ==============================================================================
# PRUEBAS DE ERROR
# ==============================================================================

echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo -e "${BLUE}  PRUEBAS DE ERROR${NC}"
echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo ""

echo "render-aos:"
test_failure \
  "Sin argumentos" \
  "$RENDER_AOS"

test_failure \
  "Un solo argumento" \
  "$RENDER_AOS" \
  "$TEST_DATA_DIR/configs/valid_config.txt"

test_failure \
  "Dos argumentos" \
  "$RENDER_AOS" \
  "$TEST_DATA_DIR/configs/valid_config.txt" \
  "$TEST_DATA_DIR/scenes/valid_scene.txt"

test_failure \
  "Config con clave desconocida" \
  "$RENDER_AOS" \
  "$TEST_DATA_DIR/configs/invalid_unknown_key.txt" \
  "$TEST_DATA_DIR/scenes/valid_scene.txt" \
  "$OUTPUT_DIR/test_aos_error1.ppm"

test_failure \
  "Config con datos extra" \
  "$RENDER_AOS" \
  "$TEST_DATA_DIR/configs/invalid_extra_data.txt" \
  "$TEST_DATA_DIR/scenes/valid_scene.txt" \
  "$OUTPUT_DIR/test_aos_error2.ppm"

test_failure \
  "Escena con etiqueta desconocida" \
  "$RENDER_AOS" \
  "$TEST_DATA_DIR/configs/valid_config.txt" \
  "$TEST_DATA_DIR/scenes/invalid_unknown_tag.txt" \
  "$OUTPUT_DIR/test_aos_error3.ppm"

test_failure \
  "Escena con parámetros insuficientes" \
  "$RENDER_AOS" \
  "$TEST_DATA_DIR/configs/valid_config.txt" \
  "$TEST_DATA_DIR/scenes/invalid_insufficient_params.txt" \
  "$OUTPUT_DIR/test_aos_error4.ppm"

test_failure \
  "Escena con material no definido" \
  "$RENDER_AOS" \
  "$TEST_DATA_DIR/configs/valid_config.txt" \
  "$TEST_DATA_DIR/scenes/invalid_undefined_material.txt" \
  "$OUTPUT_DIR/test_aos_error5.ppm"

echo ""
echo "render-soa:"
test_failure \
  "Sin argumentos" \
  "$RENDER_SOA"

test_failure \
  "Un solo argumento" \
  "$RENDER_SOA" \
  "$TEST_DATA_DIR/configs/valid_config.txt"

test_failure \
  "Dos argumentos" \
  "$RENDER_SOA" \
  "$TEST_DATA_DIR/configs/valid_config.txt" \
  "$TEST_DATA_DIR/scenes/valid_scene.txt"

test_failure \
  "Config con clave desconocida" \
  "$RENDER_SOA" \
  "$TEST_DATA_DIR/configs/invalid_unknown_key.txt" \
  "$TEST_DATA_DIR/scenes/valid_scene.txt" \
  "$OUTPUT_DIR/test_soa_error1.ppm"

test_failure \
  "Config con datos extra" \
  "$RENDER_SOA" \
  "$TEST_DATA_DIR/configs/invalid_extra_data.txt" \
  "$TEST_DATA_DIR/scenes/valid_scene.txt" \
  "$OUTPUT_DIR/test_soa_error2.ppm"

test_failure \
  "Escena con etiqueta desconocida" \
  "$RENDER_SOA" \
  "$TEST_DATA_DIR/configs/valid_config.txt" \
  "$TEST_DATA_DIR/scenes/invalid_unknown_tag.txt" \
  "$OUTPUT_DIR/test_soa_error3.ppm"

test_failure \
  "Escena con parámetros insuficientes" \
  "$RENDER_SOA" \
  "$TEST_DATA_DIR/configs/valid_config.txt" \
  "$TEST_DATA_DIR/scenes/invalid_insufficient_params.txt" \
  "$OUTPUT_DIR/test_soa_error4.ppm"

test_failure \
  "Escena con material no definido" \
  "$RENDER_SOA" \
  "$TEST_DATA_DIR/configs/valid_config.txt" \
  "$TEST_DATA_DIR/scenes/invalid_undefined_material.txt" \
  "$OUTPUT_DIR/test_soa_error5.ppm"

echo ""

# ==============================================================================
# RESUMEN
# ==============================================================================

echo "========================================"
echo " RESUMEN DE PRUEBAS FUNCIONALES"
echo "========================================"
echo ""
echo "Total de pruebas ejecutadas: $TOTAL_TESTS"
echo -e "${GREEN}Pruebas exitosas: $PASSED_TESTS${NC}"

if [ $FAILED_TESTS -gt 0 ]; then
  echo -e "${RED}Pruebas fallidas: $FAILED_TESTS${NC}"
  echo ""
  echo -e "${RED}✗ ALGUNAS PRUEBAS FALLARON${NC}"
  exit 1
else
  echo -e "${GREEN}✓ TODAS LAS PRUEBAS FUNCIONALES PASARON${NC}"
  exit 0
fi

# chmod +x /workspace/out/build/default/aos/Release/render-aos /workspace/out/build/default/soa/Release/render-soa
# bash /workspace/scripts/ftest.sh