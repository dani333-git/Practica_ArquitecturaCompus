#!/bin/bash
#SBATCH --job-name=build-par
#SBATCH --output=logs/build-%j.out
#SBATCH --error=logs/build-%j.err
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=4
#SBATCH --time=00:10:00
#SBATCH -p stan

# =================================================================
# Script de Compilación para el Clúster Avignon (nodo stan)
#
# Este script compila el proyecto render-par con TBB en el clúster.
# Se ejecuta en la cola 'stan' para asegurar compatibilidad con
# los benchmarks posteriores.
#
# Uso: sbatch -p stan scripts/avignon/build_avignon.sh
# =================================================================

set -Eeuo pipefail

# Ir al directorio del proyecto
cd "$HOME/render_project_avignon" || exit 1

# Crear directorio de logs si no existe
mkdir -p logs

echo "=== COMPILACIÓN PARA AVIGNON ==="
echo "Fecha: $(date)"
echo "Nodo: $(hostname)"
echo "Directorio: $(pwd)"

# --- CONFIGURACIÓN DEL ENTORNO ---
export PATH="/opt/.old/cmake3.30.4/bin:$PATH"
export PATH="/opt/gcc-14/bin:$PATH"
export LD_LIBRARY_PATH="/opt/gcc-14/lib64${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"

echo ""
echo "=== Verificación del entorno ==="
echo "CMake: $(which cmake)"
cmake --version | head -1
echo "GCC: $(which g++)"
g++ --version | head -1

# --- LIMPIEZA Y COMPILACIÓN ---
echo ""
echo "=== Limpiando compilaciones anteriores ==="
rm -rf out/build

echo ""
echo "=== Configurando CMake ==="
cmake --preset default

echo ""
echo "=== Compilando en modo Release ==="
cmake --build --preset gcc-release --config Release --target render-par --parallel

echo ""
echo "=== Verificación del ejecutable ==="
if [ -f "out/build/default/par/Release/render-par" ]; then
    echo "✓ Ejecutable generado correctamente:"
    ls -la out/build/default/par/Release/render-par
else
    echo "✗ ERROR: El ejecutable no se generó"
    exit 1
fi

echo ""
echo "=== COMPILACIÓN COMPLETADA ==="
echo "Fecha fin: $(date)"
