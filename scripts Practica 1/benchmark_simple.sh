#!/bin/bash

# Script de Benchmark Simple - Solo Tiempo
set -e

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BUILD_DIR="${PROJECT_DIR}/out/build/default"
RESULTS_DIR="${PROJECT_DIR}/benchmark_results"

mkdir -p "$RESULTS_DIR"

echo "=========================================="
echo "  Benchmark Simple: AoS vs SoA"
echo "=========================================="

# CSV
CSV_FILE="${RESULTS_DIR}/benchmark_results.csv"
echo "implementation,config_name,resolution,repetition,time_seconds" > "$CSV_FILE"

CONFIGS=(
    "config1:600"
    "config2:400"
    "config3:1200"
    "config4:1800"
)

SCENE="${PROJECT_DIR}/test_data/scenes/scene2.txt"

for config_data in "${CONFIGS[@]}"; do
    config_name=$(echo $config_data | cut -d':' -f1)
    resolution=$(echo $config_data | cut -d':' -f2)
    config_path="${PROJECT_DIR}/test_data/configs/${config_name}.txt"
    
    echo ""
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    echo "📊 $config_name ($resolution x *)"
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    
    for rep in 1 2 3; do
        # AoS
        output_aos="${RESULTS_DIR}/aos_${config_name}_rep${rep}.ppm"
        echo -n "  AoS rep $rep ... "
        start=$(date +%s.%N)
        "${BUILD_DIR}/aos/Release/render-aos" "$config_path" "$SCENE" "$output_aos" > /dev/null 2>&1
        end=$(date +%s.%N)
        time_aos=$(echo "$end - $start" | bc)
        echo "✓ ${time_aos}s"
        echo "AoS,${config_name},${resolution},${rep},${time_aos}" >> "$CSV_FILE"
        
        # SoA
        output_soa="${RESULTS_DIR}/soa_${config_name}_rep${rep}.ppm"
        echo -n "  SoA rep $rep ... "
        start=$(date +%s.%N)
        "${BUILD_DIR}/soa/Release/render-soa" "$config_path" "$SCENE" "$output_soa" > /dev/null 2>&1
        end=$(date +%s.%N)
        time_soa=$(echo "$end - $start" | bc)
        echo "✓ ${time_soa}s"
        echo "SoA,${config_name},${resolution},${rep},${time_soa}" >> "$CSV_FILE"
    done
done

echo ""
echo "=========================================="
echo "  ✓ BENCHMARK COMPLETADO"
echo "=========================================="
echo "Resultados: $CSV_FILE"
echo ""
echo "Ejecuta: python3 generate_graphs.py"
