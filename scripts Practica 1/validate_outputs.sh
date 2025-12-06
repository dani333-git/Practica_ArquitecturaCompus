#!/bin/bash

# Script para validar que las implementaciones AoS y SoA generan imágenes
# correctas comparándolas con las referencias en test_data/Salidas/

echo "=========================================="
echo "  Validación de Implementaciones"
echo "  AoS vs SoA vs Referencias"
echo "=========================================="
echo ""

# Configuración
AOS_BIN="./out/build/default/aos/Release/render-aos"
SOA_BIN="./out/build/default/soa/Release/render-soa"
COMPARE_BIN="./image_compare"

# Verificar que los ejecutables existen
if [ ! -f "$AOS_BIN" ]; then
    echo "❌ Error: No se encuentra $AOS_BIN"
    echo "   Ejecuta primero: cmake --build --preset gcc-release"
    exit 1
fi

if [ ! -f "$SOA_BIN" ]; then
    echo "❌ Error: No se encuentra $SOA_BIN"
    echo "   Ejecuta primero: cmake --build --preset gcc-release"
    exit 1
fi

if [ ! -f "$COMPARE_BIN" ]; then
    echo "⚠️  Compilando herramienta de comparación..."
    g++ -std=c++20 -O3 -o image_compare image_compare.cpp common/src/image_diff.cpp -I.
    if [ $? -ne 0 ]; then
        echo "❌ Error al compilar image_compare"
        exit 1
    fi
fi

# Crear directorio para resultados
mkdir -p validation_results

echo "Generando imágenes con ambas implementaciones..."
echo ""

# Las combinaciones son:
# s1: config1 + scene2
# s2: config2 + scene2
# s3: config3 + scene2
# s4: config4 + scene2

TESTS=(
    "1:test_data/configs/config1.txt:test_data/scenes/scene2.txt"
    "2:test_data/configs/config2.txt:test_data/scenes/scene2.txt"
    "3:test_data/configs/config3.txt:test_data/scenes/scene2.txt"
    "4:test_data/configs/config4.txt:test_data/scenes/scene2.txt"
)

TOTAL_TESTS=${#TESTS[@]}
PASSED_AOS=0
PASSED_SOA=0
FAILED_AOS=0
FAILED_SOA=0

for test in "${TESTS[@]}"; do
    IFS=':' read -r num config scene <<< "$test"
    
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    echo "📋 Test $num: Config $num + Scene 2"
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    
    REFERENCE="test_data/Salidas/s${num}.ppm"
    AOS_OUTPUT="validation_results/aos_s${num}.ppm"
    SOA_OUTPUT="validation_results/soa_s${num}.ppm"
    
    # Verificar que existe la referencia
    if [ ! -f "$REFERENCE" ]; then
        echo "❌ No se encuentra la imagen de referencia: $REFERENCE"
        echo ""
        continue
    fi
    
    # Generar con AoS
    echo "🔄 Generando con AoS..."
    $AOS_BIN "$config" "$scene" "$AOS_OUTPUT" > /dev/null 2>&1
    if [ $? -ne 0 ]; then
        echo "❌ Error al generar con AoS"
        ((FAILED_AOS++))
    else
        echo "✓ Imagen AoS generada"
    fi
    
    # Generar con SoA
    echo "🔄 Generando con SoA..."
    $SOA_BIN "$config" "$scene" "$SOA_OUTPUT" > /dev/null 2>&1
    if [ $? -ne 0 ]; then
        echo "❌ Error al generar con SoA"
        ((FAILED_SOA++))
    else
        echo "✓ Imagen SoA generada"
    fi
    
    echo ""
    
    # Comparar AoS con referencia
    if [ -f "$AOS_OUTPUT" ]; then
        echo "📊 Comparando AoS vs Referencia:"
        $COMPARE_BIN "$AOS_OUTPUT" "$REFERENCE"
        if [ $? -eq 0 ]; then
            echo "✅ AoS: CORRECTO"
            ((PASSED_AOS++))
        else
            echo "⚠️  AoS: Diferencias encontradas"
            ((FAILED_AOS++))
        fi
        echo ""
    fi
    
    # Comparar SoA con referencia
    if [ -f "$SOA_OUTPUT" ]; then
        echo "📊 Comparando SoA vs Referencia:"
        $COMPARE_BIN "$SOA_OUTPUT" "$REFERENCE"
        if [ $? -eq 0 ]; then
            echo "✅ SoA: CORRECTO"
            ((PASSED_SOA++))
        else
            echo "⚠️  SoA: Diferencias encontradas"
            ((FAILED_SOA++))
        fi
        echo ""
    fi
    
    # Comparar AoS vs SoA entre sí
    if [ -f "$AOS_OUTPUT" ] && [ -f "$SOA_OUTPUT" ]; then
        echo "📊 Comparando AoS vs SoA (deben ser iguales):"
        $COMPARE_BIN "$AOS_OUTPUT" "$SOA_OUTPUT"
        if [ $? -eq 0 ]; then
            echo "✅ AoS y SoA son consistentes"
        else
            echo "⚠️  AoS y SoA tienen diferencias"
        fi
    fi
    
    echo ""
done

echo "=========================================="
echo "  RESUMEN DE VALIDACIÓN"
echo "=========================================="
echo ""
echo "📊 Resultados AoS:"
echo "   ✅ Correctos: $PASSED_AOS / $TOTAL_TESTS"
echo "   ⚠️  Con diferencias: $FAILED_AOS / $TOTAL_TESTS"
echo ""
echo "📊 Resultados SoA:"
echo "   ✅ Correctos: $PASSED_SOA / $TOTAL_TESTS"
echo "   ⚠️  Con diferencias: $FAILED_SOA / $TOTAL_TESTS"
echo ""

if [ $PASSED_AOS -eq $TOTAL_TESTS ] && [ $PASSED_SOA -eq $TOTAL_TESTS ]; then
    echo "🎉 ¡TODAS LAS PRUEBAS PASARON!"
    echo "   Tus implementaciones AoS y SoA son correctas."
    exit 0
elif [ $FAILED_AOS -gt 0 ] || [ $FAILED_SOA -gt 0 ]; then
    echo "⚠️  Algunas pruebas tienen diferencias con las referencias."
    echo "   Esto puede deberse a:"
    echo "   - Diferencias en la semilla aleatoria (ray_rng_seed)"
    echo "   - Diferencias en parámetros de configuración"
    echo "   - Pequeñas variaciones por antialiasing"
    echo ""
    echo "   Revisa los detalles arriba para más información."
    exit 1
fi
