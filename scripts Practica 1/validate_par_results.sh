#!/bin/bash

# =================================================================
# Script de Validación de Resultados para render-par
#
# Uso: ./scripts/validate_par_results.sh
#
# Este script:
# 1. Compila render-par (si no está compilado)
# 2. Ejecuta render-par con cada config/scene
# 3. Compara las imágenes generadas con las de referencia
# =================================================================

set -e

# Colores para la salida
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Directorio base del proyecto
PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$PROJECT_DIR"

# Directorios
REFERENCE_DIR="$PROJECT_DIR/test_data/reference"
OUTPUT_DIR="$PROJECT_DIR/test_data/output_par"
BUILD_DIR="$PROJECT_DIR/out/build/default/Release"

echo -e "${BLUE}=== Validación de Resultados render-par ===${NC}\n"

# Verificar que existen los archivos de referencia
echo -e "${YELLOW}1. Verificando archivos de referencia...${NC}"
MISSING_FILES=0
for i in 1 2 3 4 5; do
    if [[ ! -f "$REFERENCE_DIR/config$i.txt" ]]; then
        echo -e "  ${RED}✗ Falta: config$i.txt${NC}"
        MISSING_FILES=1
    fi
    if [[ ! -f "$REFERENCE_DIR/scene$i.txt" ]]; then
        echo -e "  ${RED}✗ Falta: scene$i.txt${NC}"
        MISSING_FILES=1
    fi
    if [[ ! -f "$REFERENCE_DIR/s$i-par.ppm" ]]; then
        echo -e "  ${RED}✗ Falta: s$i-par.ppm (imagen de referencia)${NC}"
        MISSING_FILES=1
    fi
done

if [[ $MISSING_FILES -eq 1 ]]; then
    echo -e "\n${RED}ERROR: Faltan archivos de referencia.${NC}"
    echo -e "Por favor, copia los archivos de referencia a: $REFERENCE_DIR"
    echo -e "  - config1.txt ... config5.txt"
    echo -e "  - scene1.txt ... scene5.txt"
    echo -e "  - s1-par.ppm ... s5-par.ppm"
    exit 1
fi
echo -e "  ${GREEN}✓ Todos los archivos de referencia encontrados${NC}\n"

# Compilar si es necesario
echo -e "${YELLOW}2. Verificando/Compilando render-par...${NC}"
if [[ ! -f "$BUILD_DIR/render-par" ]]; then
    echo "  Compilando..."
    cmake --preset default
    cmake --build --preset gcc-release --target render-par --parallel
fi

if [[ ! -f "$BUILD_DIR/render-par" ]]; then
    echo -e "  ${RED}✗ Error: No se pudo compilar render-par${NC}"
    exit 1
fi
echo -e "  ${GREEN}✓ render-par compilado${NC}\n"

# Crear directorio de salida
mkdir -p "$OUTPUT_DIR"

# Ejecutar tests
echo -e "${YELLOW}3. Ejecutando render-par para cada escena...${NC}\n"

TOTAL_TESTS=5
PASSED_TESTS=0
FAILED_TESTS=0

for i in 1 2 3 4 5; do
    CONFIG="$REFERENCE_DIR/config$i.txt"
    SCENE="$REFERENCE_DIR/scene$i.txt"
    OUTPUT="$OUTPUT_DIR/s$i-generated.ppm"
    REFERENCE="$REFERENCE_DIR/s$i-par.ppm"
    
    echo -e "  ${BLUE}Test $i: config$i + scene$i${NC}"
    
    # Ejecutar render-par
    echo -n "    Renderizando... "
    START_TIME=$(date +%s.%N)
    
    if "$BUILD_DIR/render-par" "$CONFIG" "$SCENE" "$OUTPUT" > /dev/null 2>&1; then
        END_TIME=$(date +%s.%N)
        ELAPSED=$(echo "$END_TIME - $START_TIME" | bc)
        echo -e "${GREEN}OK${NC} (${ELAPSED}s)"
    else
        echo -e "${RED}FAILED${NC}"
        ((FAILED_TESTS++))
        continue
    fi
    
    # Comparar con referencia
    echo -n "    Comparando con referencia... "
    
    if [[ ! -f "$OUTPUT" ]]; then
        echo -e "${RED}No se generó la imagen${NC}"
        ((FAILED_TESTS++))
        continue
    fi
    
    # Comparación byte a byte
    if diff -q "$OUTPUT" "$REFERENCE" > /dev/null 2>&1; then
        echo -e "${GREEN}✓ IDÉNTICO${NC}"
        ((PASSED_TESTS++))
    else
        # Si no son idénticos, contar diferencias
        DIFF_LINES=$(diff "$OUTPUT" "$REFERENCE" 2>/dev/null | wc -l)
        
        # Obtener tamaños
        SIZE_OUT=$(wc -c < "$OUTPUT")
        SIZE_REF=$(wc -c < "$REFERENCE")
        
        if [[ "$SIZE_OUT" -eq "$SIZE_REF" ]]; then
            # Mismo tamaño pero diferente contenido
            echo -e "${YELLOW}⚠ DIFERENTE (mismo tamaño, $DIFF_LINES líneas diferentes)${NC}"
        else
            echo -e "${RED}✗ DIFERENTE (tamaño: $SIZE_OUT vs $SIZE_REF bytes)${NC}"
        fi
        ((FAILED_TESTS++))
    fi
    echo ""
done

# Resumen
echo -e "${BLUE}=== RESUMEN ===${NC}"
echo -e "  Tests pasados:  ${GREEN}$PASSED_TESTS${NC}/$TOTAL_TESTS"
echo -e "  Tests fallidos: ${RED}$FAILED_TESTS${NC}/$TOTAL_TESTS"

if [[ $PASSED_TESTS -eq $TOTAL_TESTS ]]; then
    echo -e "\n${GREEN}🎉 ¡TODOS LOS TESTS PASARON!${NC}"
    echo -e "Tu implementación genera resultados idénticos a la referencia."
    exit 0
else
    echo -e "\n${YELLOW}⚠ Algunos tests no pasaron.${NC}"
    echo -e "Revisa las diferencias en: $OUTPUT_DIR"
    exit 1
fi
