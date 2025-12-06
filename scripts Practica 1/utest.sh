#!/bin/bash

# ==============================================================================
# Script: utest.sh
# Descripción: Ejecuta todas las pruebas unitarias del proyecto render-2025
# ==============================================================================

set -e  # Salir si algún comando falla

# Colores para output
GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

echo "========================================"
echo " PRUEBAS UNITARIAS - render-2025"
echo "========================================"
echo ""

# Directorio de build
PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
BUILD_DIR="${PROJECT_DIR}/out/build/default"

# Contador de resultados
TOTAL_TESTS=0
PASSED_TESTS=0
FAILED_TESTS=0

# ==============================================================================
# Función para ejecutar un test
# ==============================================================================
run_test() {
  local test_name=$1
  local test_path=$2
  
  echo "----------------------------------------"
  echo "Ejecutando: $test_name"
  echo "----------------------------------------"
  
  if [ ! -f "$test_path" ]; then
    echo -e "${RED}✗ ERROR: No se encontró el ejecutable $test_path${NC}"
    echo ""
    return 1
  fi
  
  # Ejecutar el test y capturar la salida
  if output=$("$test_path" 2>&1); then
    # Extraer el número de tests pasados
    tests_passed=$(echo "$output" | grep -oP '\[\s+PASSED\s+\]\s+\K\d+' || echo "0")
    
    echo -e "${GREEN}✓ $test_name: $tests_passed pruebas pasadas${NC}"
    echo ""
    
    TOTAL_TESTS=$((TOTAL_TESTS + tests_passed))
    PASSED_TESTS=$((PASSED_TESTS + tests_passed))
    return 0
  else
    echo -e "${RED}✗ $test_name: FALLÓ${NC}"
    echo ""
    echo "Salida del error:"
    echo "$output"
    echo ""
    
    FAILED_TESTS=$((FAILED_TESTS + 1))
    return 1
  fi
}

# ==============================================================================
# Ejecutar todas las pruebas
# ==============================================================================

echo "Buscando ejecutables de prueba..."
echo ""

# 1. Pruebas de common
run_test "utcommon" "$BUILD_DIR/utcommon/Release/utcommon" || true

# 2. Pruebas de SOA
run_test "utsoa" "$BUILD_DIR/utsoa/Release/utsoa" || true

# 3. Pruebas de AOS
run_test "utaos" "$BUILD_DIR/utaos/Release/utaos" || true

# ==============================================================================
# Resumen
# ==============================================================================

echo "========================================"
echo " RESUMEN DE PRUEBAS UNITARIAS"
echo "========================================"
echo ""
echo "Total de pruebas ejecutadas: $TOTAL_TESTS"
echo -e "${GREEN}Pruebas exitosas: $PASSED_TESTS${NC}"

if [ $FAILED_TESTS -gt 0 ]; then
  echo -e "${RED}Suites fallidas: $FAILED_TESTS${NC}"
  echo ""
  echo -e "${RED}✗ ALGUNAS PRUEBAS FALLARON${NC}"
  exit 1
else
  echo -e "${GREEN}✓ TODAS LAS PRUEBAS PASARON EXITOSAMENTE${NC}"
  exit 0
fi

# cmake --preset default && cmake --build --preset gcc-release --target utcommon utsoa utaos --parallel
# bash /workspace/scripts/utest.sh