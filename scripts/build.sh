#!/bin/bash
set -Eeuo pipefail
SCRIPT_DIR=$( cd -- "$( dirname -- "${BASH_SOURCE[0]}" )" &> /dev/null && pwd )
# Se mueve al directorio raíz del proyecto (render-2025-a-m80-05)
cd "$( dirname "$SCRIPT_DIR" )" || exit

echo "--- LIMPIANDO CACHÉ ANTERIOR ---"
rm -rf out/build

# --- CONFIGURACIÓN REQUERIDA POR AVIGNON ---

# 1. Añade CMake 3.30 al PATH
export PATH="/opt/.old/cmake3.30.4/bin:$PATH"

# 2. Añade el compilador g++ 14 al PATH (¡ESTA ES LA LÍNEA CLAVE!)
#    Esto soluciona el error "g++ - broken"
export PATH="/opt/gcc-14/bin:$PATH"

# 3. Añade las librerías de C++ 14 (Instrucción de tus profesores)
#    Esto soluciona el error "lstdc++ not found"
export LD_LIBRARY_PATH="/opt/gcc-14/lib64${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"

echo "--- Entorno configurado ---"
echo "PATH=$PATH"
which g++
g++ --version

# --- Configurar presets (Instrucciones de tus profesores) ---
echo "--- Configurando presets ---"
cmake --preset default
cmake --preset clang-tidy

# --- Compilar presets ---
echo "--- COMPILANDO 'gcc-release' (para benchmark pt1) ---"
cmake --build --preset gcc-release --config Release --target all --parallel

# LÍNEA AÑADIDA: Compilar el preset 'default' (NECESARIO para benchmark pt2)
echo "--- COMPILANDO 'default' (para benchmark pt2) ---"
cmake --build --preset default --config Release --target all --parallel

echo "--- COMPILANDO 'clang-tidy-debug' ---"
cmake --build --preset clang-tidy-debug --config Debug --target all --parallel

echo "--- BUILD COMPLETADO ---"