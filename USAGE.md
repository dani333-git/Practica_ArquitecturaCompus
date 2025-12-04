# Ray Tracer - Render AOS

## Especificación 4.1.1: Parámetros de la Aplicación

La aplicación requiere exactamente tres parámetros de línea de comandos:

```bash
render-aos <config_file> <scene_file> <output_file>
```

### Parámetros

1. **config_file**: Ruta al archivo de configuración (default: `config.txt`)
2. **scene_file**: Ruta al archivo de escena (default: `scene.txt`)
3. **output_file**: Ruta al archivo de salida PPM (default: `image.ppm`)

### Ejemplo de Uso

```bash
./run_aos.sh config.txt scene.txt image.ppm
```

> Nota: El orden de los parámetros es obligatorio: primero la configuración, luego la escena y por último el archivo de salida.

### Estructura de Archivos

#### Archivo de Configuración (`config.txt`)
Parámetros del renderizador (resolución, gamma, cámara, muestras, etc.)

#### Archivo de Escena (`scene.txt`)
Definición de materiales y objetos geométricos

#### Archivo de Salida (`.ppm`)
Imagen renderizada en formato PPM (texto ASCII)

### Notas

- Los 3 parámetros son obligatorios y deben especificarse en ese orden
- Existe también un ejecutable SOA con el mismo interfaz: `render-soa <config_file> <scene_file> <output_file>` y un script `./run_soa.sh`
