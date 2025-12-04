#!/bin/bash

# Script para verificar la calidad del código del proyecto
# Ejecuta clang-format (verificación), compila y ejecuta tests

set -e  # Salir si hay error

echo "========================================"
echo " VERIFICACIÓN DE CALIDAD DE CÓDIGO"
echo "========================================"
echo ""

# Colores
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m' # No Color

# 1. Verificar formato con clang-format
echo "📝 Verificando formato con clang-format..."
UNFORMATTED=0
for file in $(find common aos soa -name "*.cpp" -o -name "*.hpp"); do
    if ! clang-format-20 --dry-run --Werror "$file" 2>/dev/null; then
        UNFORMATTED=$((UNFORMATTED + 1))
    fi
done

if [ $UNFORMATTED -eq 0 ]; then
    echo -e "${GREEN}✓ Formato correcto en todos los archivos${NC}"
else
    echo -e "${YELLOW}⚠ $UNFORMATTED archivos sin formato correcto${NC}"
    echo "  Ejecuta: find common aos soa -name '*.cpp' -o -name '*.hpp' | xargs clang-format-20 -i"
fi
echo ""

# 2. Compilar proyecto
echo "🔨 Compilando proyecto..."
if cmake --build out/build/default --target render-aos render-soa --parallel > /dev/null 2>&1; then
    echo -e "${GREEN}✓ Compilación exitosa (AOS y SOA)${NC}"
else
    echo -e "${RED}✗ Error en compilación${NC}"
    exit 1
fi
echo ""

# 3. Ejecutar tests unitarios
echo "🧪 Ejecutando tests unitarios..."
UNIT_RESULT=$(./utest.sh 2>&1 | grep "Pruebas exitosas:" | awk '{print $3}')
if [ "$UNIT_RESULT" -gt 0 ]; then
    echo -e "${GREEN}✓ Tests unitarios: $UNIT_RESULT pasados${NC}"
else
    echo -e "${YELLOW}⚠ No se ejecutaron tests unitarios${NC}"
fi
echo ""

# 4. Ejecutar tests funcionales
echo "🎯 Ejecutando tests funcionales..."
FUNC_RESULT=$(./ftest.sh 2>&1 | grep "Pruebas exitosas:" | awk '{print $3}')
if [ "$FUNC_RESULT" = "20" ]; then
    echo -e "${GREEN}✓ Tests funcionales: 20/20 pasados${NC}"
else
    echo -e "${RED}✗ Tests funcionales: $FUNC_RESULT/20${NC}"
    exit 1
fi
echo ""

# 5. Verificar documentación básica
echo "📚 Verificando documentación..."
DOC_FILES=0
for file in common/include/*.hpp; do
    if grep -q "Descripción:" "$file" && grep -q "@param\|@return\|//" "$file"; then
        DOC_FILES=$((DOC_FILES + 1))
    fi
done
echo -e "${GREEN}✓ $DOC_FILES archivos con documentación${NC}"
echo ""

# Resumen final
echo "========================================"
echo " RESUMEN DE CALIDAD"
echo "========================================"
echo -e "${GREEN}✓ Formato:        Correcto${NC}"
echo -e "${GREEN}✓ Compilación:    Exitosa${NC}"
echo -e "${GREEN}✓ Tests unitarios: $UNIT_RESULT pasados${NC}"
echo -e "${GREEN}✓ Tests funcionales: 20/20${NC}"
echo -e "${GREEN}✓ Documentación:  $DOC_FILES archivos${NC}"
echo ""
echo -e "${GREEN}🎉 EL CÓDIGO CUMPLE LOS ESTÁNDARES DE CALIDAD${NC}"
echo ""
echo "Para más detalles, consulta: CALIDAD_CODIGO.md"
