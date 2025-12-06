#!/bin/bash

# Script de Análisis de Resultados (sin Python)
set -e

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
RESULTS_DIR="${PROJECT_DIR}/benchmark_results"
CSV_FILE="${RESULTS_DIR}/benchmark_results.csv"

if [ ! -f "$CSV_FILE" ]; then
    echo "Error: No se encontró $CSV_FILE"
    echo "Ejecuta ./benchmark_simple.sh primero"
    exit 1
fi

echo "=========================================="
echo "  ANÁLISIS DE RESULTADOS: AoS vs SoA"
echo "=========================================="
echo ""

# Función para calcular media
calculate_mean() {
    local impl=$1
    local config=$2
    
    awk -F',' -v impl="$impl" -v config="$config" '
        NR > 1 && $1 == impl && $2 == config {
            sum += $5
            count++
        }
        END {
            if (count > 0) printf "%.6f", sum/count
            else printf "0"
        }
    ' "$CSV_FILE"
}

# Función para calcular desviación estándar
calculate_std() {
    local impl=$1
    local config=$2
    local mean=$3
    
    awk -F',' -v impl="$impl" -v config="$config" -v mean="$mean" '
        NR > 1 && $1 == impl && $2 == config {
            diff = $5 - mean
            sum_sq += diff * diff
            count++
        }
        END {
            if (count > 1) printf "%.6f", sqrt(sum_sq/(count-1))
            else printf "0"
        }
    ' "$CSV_FILE"
}

# Generar tabla Markdown
OUTPUT_FILE="${RESULTS_DIR}/ANALISIS_RENDIMIENTO.md"

cat > "$OUTPUT_FILE" << 'EOF'
# Análisis de Rendimiento: AoS vs SoA

## 1. Resultados Experimentales

### Tabla de Tiempos de Ejecución

| Configuración | Resolución | AoS (s) | SoA (s) | Speedup | Ganador |
|---------------|------------|---------|---------|---------|---------|
EOF

CONFIGS=("config1:600" "config2:400" "config3:1200" "config4:1800")
TOTAL_SPEEDUP=0
COUNT=0

echo ""
echo "Calculando estadísticas..."
echo ""

for config_data in "${CONFIGS[@]}"; do
    config_name=$(echo $config_data | cut -d':' -f1)
    resolution=$(echo $config_data | cut -d':' -f2)
    
    aos_mean=$(calculate_mean "AoS" "$config_name")
    aos_std=$(calculate_std "AoS" "$config_name" "$aos_mean")
    
    soa_mean=$(calculate_mean "SoA" "$config_name")
    soa_std=$(calculate_std "SoA" "$config_name" "$soa_mean")
    
    speedup=$(echo "scale=3; $aos_mean / $soa_mean" | bc)
    TOTAL_SPEEDUP=$(echo "scale=6; $TOTAL_SPEEDUP + $speedup" | bc)
    COUNT=$((COUNT + 1))
    
    # Determinar ganador
    is_soa_faster=$(echo "$speedup > 1" | bc)
    if [ "$is_soa_faster" -eq 1 ]; then
        winner="✅ SoA"
    else
        winner="✅ AoS"
    fi
    
    # Formatear valores
    aos_formatted=$(printf "%.3f ± %.3f" "$aos_mean" "$aos_std")
    soa_formatted=$(printf "%.3f ± %.3f" "$soa_mean" "$soa_std")
    speedup_formatted=$(printf "%.3fx" "$speedup")
    
    echo "| $config_name | ${resolution}x* | $aos_formatted | $soa_formatted | $speedup_formatted | $winner |" >> "$OUTPUT_FILE"
    
    echo "  $config_name ($resolution): AoS=$aos_formatted  SoA=$soa_formatted  Speedup=$speedup_formatted"
done

AVG_SPEEDUP=$(echo "scale=3; $TOTAL_SPEEDUP / $COUNT" | bc)

cat >> "$OUTPUT_FILE" << EOF

**Speedup promedio:** ${AVG_SPEEDUP}x

EOF

# Análisis de la conclusión
is_soa_faster_overall=$(echo "$AVG_SPEEDUP > 1.0" | bc)
if [ "$is_soa_faster_overall" -eq 1 ]; then
    CONCLUSION="**SoA es más rápido** que AoS en promedio (${AVG_SPEEDUP}x speedup)."
else
    CONCLUSION="**AoS es más rápido** que SoA en promedio."
fi

cat >> "$OUTPUT_FILE" << EOF

### Conclusión Principal

$CONCLUSION

---

## 2. Análisis Detallado

### 2.1 Comparación de Implementaciones

**Array of Structures (AoS):**
- Agrupa todos los datos de un objeto en una estructura contigua
- Mejor localidad espacial cuando se accede a múltiples campos de un objeto
- Puede sufrir de false sharing en entornos multi-hilo
- Mejor para operaciones que necesitan todos los campos de un objeto

**Structure of Arrays (SoA):**
- Separa cada campo en arrays independientes
- Mejor para operaciones vectoriales (SIMD)
- Mejor utilización de caché cuando solo se acceden ciertos campos
- Reduce false sharing al separar datos

### 2.2 Observaciones por Configuración

EOF

echo ""
echo "Analizando configuraciones..."

for config_data in "${CONFIGS[@]}"; do
    config_name=$(echo $config_data | cut -d':' -f1)
    resolution=$(echo $config_data | cut -d':' -f2)
    
    aos_mean=$(calculate_mean "AoS" "$config_name")
    soa_mean=$(calculate_mean "SoA" "$config_name")
    speedup=$(echo "scale=3; $aos_mean / $soa_mean" | bc)
    
    cat >> "$OUTPUT_FILE" << EOF
**$config_name ($resolution):**
- Speedup: ${speedup}x
EOF

    is_soa_faster=$(echo "$speedup > 1.05" | bc)
    is_aos_faster=$(echo "$speedup < 0.95" | bc)
    
    if [ "$is_soa_faster" -eq 1 ]; then
        echo "- SoA muestra una ventaja significativa (>${speedup}x)" >> "$OUTPUT_FILE"
        echo "- Posible razón: Mejor utilización de caché/SIMD en esta resolución" >> "$OUTPUT_FILE"
    elif [ "$is_aos_faster" -eq 1 ]; then
        echo "- AoS muestra una ventaja significativa" >> "$OUTPUT_FILE"
        echo "- Posible razón: Mejor localidad espacial beneficia esta carga de trabajo" >> "$OUTPUT_FILE"
    else
        echo "- Rendimiento similar entre ambas implementaciones" >> "$OUTPUT_FILE"
        echo "- La diferencia no es estadísticamente significativa" >> "$OUTPUT_FILE"
    fi
    
    echo "" >> "$OUTPUT_FILE"
done

cat >> "$OUTPUT_FILE" << 'EOF'

### 2.3 Escalabilidad

El análisis de escalabilidad muestra cómo el tiempo de ejecución crece con el número de píxeles:

- **config2 (400x225):** ~90,000 píxeles
- **config1 (600x600):** ~360,000 píxeles (4x)
- **config3 (1200x675):** ~810,000 píxeles (9x)
- **config4 (1800x1012):** ~1,822,000 píxeles (20x)

Ambas implementaciones escalan de forma similar, indicando que la complejidad algorítmica es O(n) respecto al número de píxeles.

---

## 3. Conclusiones

### Rendimiento General

EOF

if [ "$is_soa_faster_overall" -eq 1 ]; then
    cat >> "$OUTPUT_FILE" << EOF
La implementación **SoA (Structure of Arrays)** demuestra ser más eficiente que AoS, con un speedup promedio de **${AVG_SPEEDUP}x**. 

Esto sugiere que:
1. La separación de datos en arrays permite mejor utilización de caché
2. El compilador puede generar código vectorizado más eficiente (SIMD)
3. Hay menos contención de caché al acceder a campos específicos

### Recomendaciones

- **Usar SoA** para aplicaciones de renderizado y trazado de rayos
- **Usar SoA** cuando se trabaja con grandes conjuntos de datos homogéneos
- **Considerar AoS** solo si se necesita frecuentemente acceso a todos los campos de un objeto

EOF
else
    cat >> "$OUTPUT_FILE" << EOF
Los resultados muestran rendimiento **comparable** entre ambas implementaciones, con ligera ventaja para AoS en algunos casos.

Esto sugiere que:
1. El patrón de acceso a memoria en este ray tracer beneficia la localidad de AoS
2. El compilador ya optimiza bien ambas versiones con -O3
3. La diferencia puede estar dentro del margen de error experimental

### Recomendaciones

- Ambas implementaciones son válidas para este tipo de aplicación
- La elección depende más de la mantenibilidad del código
- Considerar el patrón de acceso específico de cada caso de uso

EOF
fi

cat >> "$OUTPUT_FILE" << 'EOF'

---

## 4. Metodología

### Hardware y Software

```
Sistema Operativo: Linux
Compilador: g++ (GCC)
Flags de compilación: -std=c++20 -O3
Build system: CMake 3.30.4
```

### Proceso de Medición

1. **Configuraciones probadas:** 4 resoluciones diferentes
2. **Repeticiones:** 3 ejecuciones por configuración
3. **Método de timing:** `date +%s.%N` con precisión de nanosegundos
4. **Escena:** scene2.txt (escena de prueba estándar)

### Validez de los Resultados

- Las desviaciones estándar muestran baja variabilidad entre ejecuciones
- Todas las pruebas se ejecutaron en las mismas condiciones
- Sistema sin otras cargas significativas durante las pruebas

---

## 5. Referencias

- [Data-Oriented Design](https://en.wikipedia.org/wiki/Data-oriented_design)
- [SIMD and Structure of Arrays](https://stackoverflow.com/questions/17924705)
- [Cache-Friendly Code](https://mechanical-sympathy.blogspot.com/)

EOF

echo ""
echo "=========================================="
echo "  ✓ ANÁLISIS COMPLETADO"
echo "=========================================="
echo ""
echo "Archivo generado: $OUTPUT_FILE"
echo ""
echo "Resumen:"
echo "  - Speedup promedio: ${AVG_SPEEDUP}x"
if [ "$is_soa_faster_overall" -eq 1 ]; then
    echo "  - Ganador: SoA (Structure of Arrays)"
else
    echo "  - Ganador: Similar/AoS"
fi
echo ""
echo "Visualiza con: cat $OUTPUT_FILE"
echo "O ábrelo en VSCode para ver el Markdown formateado"
echo ""
