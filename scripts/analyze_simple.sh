#!/bin/bash

# Script de Análisis Simple (sin bc, solo awk)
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

OUTPUT_FILE="${RESULTS_DIR}/ANALISIS_RENDIMIENTO.md"

# Generar análisis con awk (forzar locale en inglés para punto decimal)
LC_NUMERIC=C awk -F',' '
BEGIN {
    print "# Análisis de Rendimiento: AoS vs SoA\n"
    print "## 1. Resultados Experimentales\n"
    print "### Datos Recopilados\n"
    print "| Implementación | Config | Resolución | Rep | Tiempo (s) |"
    print "|----------------|--------|------------|-----|------------|"
}

NR > 1 {
    impl = $1
    config = $2
    res = $3
    rep = $4
    time = $5
    
    printf "| %s | %s | %s | %d | %.3f |\n", impl, config, res, rep, time
    
    # Acumular para estadísticas
    key = impl "_" config
    sum[key] += time
    sum_sq[key] += time * time
    count[key]++
    config_res[config] = res
    configs[config] = 1
}

END {
    print "\n### Estadísticas por Configuración\n"
    print "| Config | Resolución | AoS Media (s) | AoS StdDev | SoA Media (s) | SoA StdDev | Speedup |"
    print "|--------|------------|---------------|------------|---------------|------------|---------|"
    
    total_speedup = 0
    num_configs = 0
    
    for (config in configs) {
        aos_key = "AoS_" config
        soa_key = "SoA_" config
        
        aos_n = count[aos_key]
        soa_n = count[soa_key]
        
        if (aos_n > 0 && soa_n > 0) {
            # Media
            aos_mean = sum[aos_key] / aos_n
            soa_mean = sum[soa_key] / soa_n
            
            # Desviación estándar
            aos_variance = (sum_sq[aos_key] / aos_n) - (aos_mean * aos_mean)
            soa_variance = (sum_sq[soa_key] / soa_n) - (soa_mean * soa_mean)
            
            aos_std = (aos_variance > 0) ? sqrt(aos_variance) : 0
            soa_std = (soa_variance > 0) ? sqrt(soa_variance) : 0
            
            # Speedup
            speedup = aos_mean / soa_mean
            total_speedup += speedup
            num_configs++
            
            res = config_res[config]
            
            printf "| %s | %s | %.3f | %.3f | %.3f | %.3f | %.3fx |\n", \
                   config, res, aos_mean, aos_std, soa_mean, soa_std, speedup
        }
    }
    
    avg_speedup = total_speedup / num_configs
    
    print "\n**Speedup promedio:** " sprintf("%.3fx", avg_speedup) "\n"
    
    if (avg_speedup > 1.05) {
        print "### Conclusión\n"
        print "✅ **SoA es más rápido** que AoS con un speedup promedio de " sprintf("%.3fx", avg_speedup) "\n"
        print "Esto indica que la estructura SoA (Structure of Arrays) aprovecha mejor:"
        print "- La caché del procesador"
        print "- Las optimizaciones de vectorización (SIMD)"
        print "- El acceso secuencial a memoria\n"
    } else if (avg_speedup < 0.95) {
        print "### Conclusión\n"
        print "✅ **AoS es más rápido** que SoA\n"
        print "Esto indica que la estructura AoS (Array of Structures) beneficia este caso de uso."
    } else {
        print "### Conclusión\n"
        print "⚖️ **Rendimiento similar** entre AoS y SoA\n"
        print "La diferencia de rendimiento no es significativa (< 5%)."
    }
    
    print "\n---\n"
    print "## 2. Interpretación de Resultados\n"
    print "### Array of Structures (AoS)"
    print "- Agrupa todos los campos de cada objeto juntos en memoria"
    print "- Buena localidad espacial cuando se accede a múltiples campos del mismo objeto"
    print "- Estructura más natural y fácil de entender\n"
    print "### Structure of Arrays (SoA)"
    print "- Separa cada campo en su propio array"
    print "- Mejor para operaciones vectorizadas (SIMD)"
    print "- Mejor utilización de caché cuando solo se acceden ciertos campos"
    print "- Reduce false sharing en código multi-hilo\n"
    print "---\n"
    print "## 3. Metodología\n"
    print "- **Herramienta:** timing con \`date +%s.%N\`"
    print "- **Repeticiones:** 3 por configuración"
    print "- **Configuraciones:** 4 resoluciones diferentes"
    print "- **Compilación:** C++20 con -O3"
    print "- **Escena:** scene2.txt\n"
}
' "$CSV_FILE" > "$OUTPUT_FILE"

echo "✓ Análisis generado: $OUTPUT_FILE"
echo ""
cat "$OUTPUT_FILE"
