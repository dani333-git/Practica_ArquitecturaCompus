#!/usr/bin/env bash
set -euo pipefail

# Configura toolchain
export LD_LIBRARY_PATH="/opt/gcc-14/lib64:${LD_LIBRARY_PATH:-}"

# Verificar que se pasen exactamente 3 argumentos (según especificación 4.1.1)
if [[ $# -ne 3 ]]; then
  echo "Error: Se requieren exactamente 3 argumentos" >&2
  echo "" >&2
  echo "Uso: $0 <config_file> <scene_file> <output_file>" >&2
  echo "" >&2
  echo "Parámetros:" >&2
  echo "  config_file:  Ruta al archivo de configuración" >&2
  echo "  scene_file:   Ruta al archivo de escena" >&2
  echo "  output_file:  Ruta al archivo de salida PPM" >&2
  echo "" >&2
  echo "Ejemplo:" >&2
  echo "  $0 config.txt scene.txt image.ppm" >&2
  exit 1
fi

# Obtener los argumentos
CONFIG_FILE="$1"
SCENE_FILE="$2"
OUTPUT_FILE="$3"

# Ruta del binario según Ninja Multi-Config y preset "default"/"gcc-release"
BIN="$(pwd)/out/build/default/soa/Release/render-soa"

if [[ ! -x "$BIN" ]]; then
  echo "Error: no existe el binario SOA en: $BIN" >&2
  echo "Sugerencia: ejecuta ./build.sh primero" >&2
  exit 1
fi

"$BIN" "$CONFIG_FILE" "$SCENE_FILE" "$OUTPUT_FILE"

# Dar permisos de lectura y escritura a todos en el archivo de salida
chmod 666 "$OUTPUT_FILE" 2>/dev/null || true

echo "✓ Render completado (SOA)"
echo "  Config: $CONFIG_FILE"
echo "  Escena: $SCENE_FILE"
echo "  Salida: $OUTPUT_FILE"


# Compilar SOA
# cmake --preset default && cmake --build --preset gcc-release --target render-soa --parallel

# Ejecutar SOA
# bash /workspace/scripts/run_soa.sh /workspace/test_data/configs/config2.txt /workspace/test_data/scenes/scene2.txt /workspace/output_soa.ppm