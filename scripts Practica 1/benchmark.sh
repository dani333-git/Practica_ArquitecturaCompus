#!/bin/bash

# =============================================================================
# Script de Medición de Rendimiento
# Compara AoS vs SoA con diferentes configuraciones
# =============================================================================

set -e

# Colores
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

# Configuración
PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BUILD_DIR="${PROJECT_DIR}/out/build/default"
RESULTS_DIR="${PROJECT_DIR}/benchmark_results"
REPETITIONS=3

# Crear directorio de resultados
mkdir -p "$RESULTS_DIR"

echo -e "${BLUE}=========================================="
echo "  Benchmark AoS vs SoA"
echo "  Análisis de Rendimiento y Energía"
echo -e "==========================================${NC}\n"

# Verificar que los ejecutables existen
if [ ! -f "${BUILD_DIR}/aos/Release/render-aos" ] || [ ! -f "${BUILD_DIR}/soa/Release/render-soa" ]; then
    echo -e "${RED}Error: Ejecutables no encontrados. Compilando...${NC}"
    cmake --build --preset gcc-release
fi

# Verificar si perf está disponible
PERF_AVAILABLE=false
if command -v perf &> /dev/null; then
    PERF_AVAILABLE=true
    echo -e "${GREEN}✓ perf disponible - se medirán métricas detalladas${NC}"
else
    echo -e "${YELLOW}⚠ perf no disponible - solo se medirá tiempo${NC}"
fi

# Archivo CSV de resultados
CSV_FILE="${RESULTS_DIR}/benchmark_results.csv"
echo "implementation,config,scene,resolution,repetition,time_seconds,instructions,cycles,ipc,cache_references,cache_misses,cache_miss_rate,branches,branch_misses,branch_miss_rate" > "$CSV_FILE"

run_benchmark_with_perf() {
    local impl=$1
    local exec_path=$2
    local config=$3
    local scene=$4
    local output_img=$5
    local rep=$6
    
    echo -e "${BLUE}  Ejecutando ${impl} (config=${config}, scene=${scene}, rep=${rep})...${NC}"
    
    # Extraer resolución del config
    local resolution=$(grep "image_width" "$config" | awk '{print $2}')
    
    if [ "$PERF_AVAILABLE" = true ]; then
        # Ejecutar con perf stat
        local perf_output=$(mktemp)
        perf stat -e instructions,cycles,cache-references,cache-misses,branches,branch-misses \
            "$exec_path" "$config" "$scene" "$output_img" 2> "$perf_output" || true
        
        # Extraer métricas
        local time_sec=$(grep "seconds time elapsed" "$perf_output" | awk '{print $1}' | tr ',' '.')
        local instructions=$(grep "instructions" "$perf_output" | awk '{print $1}' | tr -d ',')
        local cycles=$(grep "cycles" "$perf_output" | awk '{print $1}' | tr -d ',')
        local cache_ref=$(grep "cache-references" "$perf_output" | awk '{print $1}' | tr -d ',')
        local cache_miss=$(grep "cache-misses" "$perf_output" | awk '{print $1}' | tr -d ',')
        local branches=$(grep "^[[:space:]]*[0-9,]*[[:space:]]*branches" "$perf_output" | awk '{print $1}' | tr -d ',')
        local branch_miss=$(grep "branch-misses" "$perf_output" | awk '{print $1}' | tr -d ',')
        
        # Calcular IPC y tasas
        local ipc=$(echo "scale=4; $instructions / $cycles" | bc 2>/dev/null || echo "0")
        local cache_miss_rate=$(echo "scale=4; 100 * $cache_miss / $cache_ref" | bc 2>/dev/null || echo "0")
        local branch_miss_rate=$(echo "scale=4; 100 * $branch_miss / $branches" | bc 2>/dev/null || echo "0")
        
        # Guardar en CSV
        echo "${impl},${config},${scene},${resolution},${rep},${time_sec},${instructions},${cycles},${ipc},${cache_ref},${cache_miss},${cache_miss_rate},${branches},${branch_miss},${branch_miss_rate}" >> "$CSV_FILE"
        
        rm "$perf_output"
        echo -e "${GREEN}    ✓ Tiempo: ${time_sec}s, IPC: ${ipc}, Cache miss rate: ${cache_miss_rate}%${NC}"
    else
        # Solo medir tiempo
        local start_time=$(date +%s.%N)
        "$exec_path" "$config" "$scene" "$output_img" > /dev/null 2>&1
        local end_time=$(date +%s.%N)
        local time_sec=$(echo "$end_time - $start_time" | bc)
        
        echo "${impl},${config},${scene},${resolution},${rep},${time_sec},,,,,,,," >> "$CSV_FILE"
        echo -e "${GREEN}    ✓ Tiempo: ${time_sec}s${NC}"
    fi
}

run_benchmark_simple() {
    local impl=$1
    local exec_path=$2
    local config=$3
    local scene=$4
    local output_img=$5
    local rep=$6
    
    echo -e "${BLUE}  Ejecutando ${impl} (config=$(basename $config), rep=${rep})...${NC}"
    
    local resolution=$(grep "image_width" "$config" | awk '{print $2}')
    
    local start_time=$(date +%s.%N)
    "$exec_path" "$config" "$scene" "$output_img" > /dev/null 2>&1
    local end_time=$(date +%s.%N)
    local time_sec=$(echo "$end_time - $start_time" | bc)
    
    echo "${impl},$(basename $config),$(basename $scene),${resolution},${rep},${time_sec},,,,,,,," >> "$CSV_FILE"
    echo -e "${GREEN}    ✓ Tiempo: ${time_sec}s${NC}"
}


echo -e "\n${YELLOW}Configuraciones de prueba:${NC}"
echo "  - config1.txt (600x600) + scene2.txt"
echo "  - config2.txt (400x225) + scene2.txt"
echo "  - config3.txt (1200x675) + scene2.txt"
echo "  - config4.txt (1800x1012) + scene2.txt"
echo -e "  Repeticiones: ${REPETITIONS}\n"

CONFIGS=(
    "${PROJECT_DIR}/test_data/configs/config1.txt"
    "${PROJECT_DIR}/test_data/configs/config2.txt"
    "${PROJECT_DIR}/test_data/configs/config3.txt"
    "${PROJECT_DIR}/test_data/configs/config4.txt"
)

SCENE="${PROJECT_DIR}/test_data/scenes/scene2.txt"

for config in "${CONFIGS[@]}"; do
    config_name=$(basename "$config" .txt)
    echo -e "\n${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
    echo -e "${BLUE}Benchmark: $(basename $config)${NC}"
    echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
    
    for rep in $(seq 1 $REPETITIONS); do
        # AoS
        output_aos="${RESULTS_DIR}/aos_${config_name}_rep${rep}.ppm"
        if [ "$PERF_AVAILABLE" = true ]; then
            run_benchmark_with_perf "AoS" "${BUILD_DIR}/aos/Release/render-aos" "$config" "$SCENE" "$output_aos" "$rep"
        else
            run_benchmark_simple "AoS" "${BUILD_DIR}/aos/Release/render-aos" "$config" "$SCENE" "$output_aos" "$rep"
        fi
        
        # SoA
        output_soa="${RESULTS_DIR}/soa_${config_name}_rep${rep}.ppm"
        if [ "$PERF_AVAILABLE" = true ]; then
            run_benchmark_with_perf "SoA" "${BUILD_DIR}/soa/Release/render-soa" "$config" "$SCENE" "$output_soa" "$rep"
        else
            run_benchmark_simple "SoA" "${BUILD_DIR}/soa/Release/render-soa" "$config" "$SCENE" "$output_soa" "$rep"
        fi
    done
done

# =============================================================================
# Resumen
# =============================================================================

echo -e "\n${BLUE}=========================================="
echo "  BENCHMARK COMPLETADO"
echo -e "==========================================${NC}"
echo -e "Resultados guardados en: ${GREEN}${CSV_FILE}${NC}"
echo -e "Imágenes generadas en: ${GREEN}${RESULTS_DIR}/${NC}\n"

if [ "$PERF_AVAILABLE" = true ]; then
    echo -e "${YELLOW}Resumen de métricas:${NC}"
    echo "  - Tiempo de ejecución (seconds)"
    echo "  - IPC (instructions per cycle)"
    echo "  - Cache miss rate (%)"
    echo "  - Branch miss rate (%)"
else
    echo -e "${YELLOW}Nota: Solo se midió tiempo de ejecución${NC}"
    echo "Instala 'perf' para obtener métricas detalladas:"
    echo "  sudo apt install linux-tools-generic"
fi

echo -e "\n${GREEN}✓ Ejecuta generate_graphs.py para crear gráficas${NC}"

# Llama a scripts/avignon/benchmark_avignon.sh en vez de benchmark_avignon.sh
