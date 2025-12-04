# Guía de Paralelización con TBB - render-par

## Resumen de la Implementación

Se ha implementado una versión paralela del renderizador de rayos utilizando la biblioteca Intel TBB (Threading Building Blocks). La paralelización se ha realizado sobre la versión AOS (Array of Structures) del proyecto original.

## Ejecución en Avignon

### Variables de Entorno para Configuración

El programa acepta las siguientes variables de entorno para configurar la paralelización:

| Variable | Descripción | Valores | Default |
|----------|-------------|---------|---------|
| `TBB_NUM_THREADS` | Número máximo de hilos | 1-256, 0=auto | 0 (auto) |
| `TBB_PARTITIONER` | Estrategia de partición | `auto`, `simple`, `static` | `auto` |
| `TBB_GRAIN_SIZE` | Tamaño de grano | 1-100+ | 1 |

### Ejemplo de Uso

```bash
# Configurar parámetros y ejecutar
export TBB_NUM_THREADS=64
export TBB_PARTITIONER=auto
export TBB_GRAIN_SIZE=10
./render-par config.txt scene.txt output.ppm
```

### Scripts de Avignon

Ver la guía completa en: `scripts/avignon/README_AVIGNON.md`

```bash
# Desplegar a Avignon
./scripts/avignon/deploy_to_avignon.sh TU_USUARIO

# En Avignon - Compilar
sbatch -p stan scripts/avignon/build_avignon.sh

# En Avignon - Benchmark completo
sbatch -p stan scripts/avignon/benchmark_full.sh

# En Avignon - Benchmark rápido (verificación)
sbatch -p stan scripts/avignon/benchmark_quick.sh
```

## 1. Zonas Paralelizadas

### 1.1. Bucle Principal de Renderizado (CRÍTICO)

El **bucle doble de píxeles** (filas × columnas) es la zona más intensiva computacionalmente y donde se aplica la paralelización:

```cpp
tbb::parallel_for(
    tbb::blocked_range2d<int>(0, image_height, grain_size_rows, 
                               0, image_width, grain_size_cols),
    [&](tbb::blocked_range2d<int> const & r) {
        // Procesamiento paralelo de píxeles
    },
    partitioner
);
```

**Justificación**: Cada píxel se procesa de forma independiente, haciendo este bucle un candidato perfecto para paralelización. El cálculo de trazado de rayos por píxel es costoso (múltiples muestras, rebotes recursivos), lo que justifica el overhead de la paralelización.

### 1.2. Zonas NO Paralelizadas

- **Carga de configuración y escena**: Operaciones secuenciales de I/O, de costo despreciable.
- **Escritura del archivo PPM**: Se realiza secuencialmente al final para mantener el orden correcto de los píxeles.
- **Función `ray_color()` recursiva**: Aunque es costosa, la recursión interna ya se beneficia de la paralelización del bucle externo.

## 2. Generación Paralela de Números Aleatorios

### 2.1. Implementación con `tbb::enumerable_thread_specific`

Siguiendo el patrón del enunciado (Listado 5), se utilizan generadores locales al hilo:

```cpp
tbb::enumerable_thread_specific<std::mt19937> thread_rngs{[seed_base] {
    static std::atomic<std::uint64_t> counter{0};
    auto const next_id = counter.fetch_add(1);
    return std::mt19937{seed_base + next_id};
}};
```

**Características**:
- **Sin carreras de datos**: Cada hilo tiene su propio generador.
- **Semillas únicas**: Se usa un contador atómico para generar semillas distintas por hilo.
- **Sin contención**: No hay necesidad de mutex o sincronización durante el renderizado.

### 2.2. Alternativa Descartada: Generador Compartido con Mutex

Esta estrategia se descartó porque:
- Alta contención en accesos frecuentes al generador
- Overhead significativo de sincronización
- Limita el paralelismo efectivo

## 3. Parámetros de Optimización

### 3.1. Número de Hilos

**Configuración Actual**: Automático (detectado por TBB)
```cpp
int const num_threads = tbb::this_task_arena::max_concurrency();
```

**Para experimentar**:
```cpp
// Descomentar en main.cpp línea ~159
tbb::global_control limit_threads{
    tbb::global_control::max_allowed_parallelism, 8
};
```

**Recomendaciones de prueba**:
- Probar: 1, 2, 4, 8, 12, 16 hilos
- Comparar con el valor automático
- Medir tiempo de ejecución y uso de CPU

### 3.2. Estrategia de Particionamiento

**Configuración Actual**: `auto_partitioner` (línea ~199 en main.cpp)

**Opciones disponibles**:

#### a) `auto_partitioner` (RECOMENDADO)
```cpp
tbb::auto_partitioner partitioner;
```
- Optimización automática para robo de trabajo
- Minimiza divisiones, maximiza oportunidades de robo
- **Mejor para trabajos con carga variable**

#### b) `simple_partitioner`
```cpp
tbb::simple_partitioner partitioner;
```
- División recursiva hasta el tamaño de grano
- Más subdivisiones = más overhead
- **Útil para garantizar grano fino**

#### c) `static_partitioner`
```cpp
tbb::static_partitioner partitioner;
```
- División uniforme sin balance de carga
- Número de subrangos = número de hilos
- **Mejor para trabajos con carga uniforme**

**Cómo cambiar**: Editar línea ~199 en `/workspace/par/src/main.cpp`

### 3.3. Tamaño de Grano

**Configuración Actual**: `grain_size = 1` (líneas ~192-193)

```cpp
int const grain_size_rows = 1;  // Tamaño de grano para filas
int const grain_size_cols = 1;  // Tamaño de grano para columnas
```

**Impacto**:
- **Grano pequeño (1-10)**: Mejor balance de carga, mayor overhead
- **Grano grande (50-100)**: Menor overhead, peor balance de carga
- **Óptimo**: Depende de la resolución y complejidad de la escena

**Recomendaciones de prueba**:
- Imagen 600×600: probar grain_size = 1, 10, 25, 50, 100
- Imagen 1920×1080: probar grain_size = 10, 50, 100, 200
- **Nota**: Con `auto_partitioner`, el tamaño de grano es más una sugerencia

### 3.4. Uso de Buffer de Píxeles

**Implementación actual**:
```cpp
std::vector<render::vector> pixel_buffer(image_width * image_height);
```

**Ventajas**:
- Escritura paralela sin sincronización
- Escritura secuencial al archivo al final (más eficiente)
- Evita contención en I/O

**Alternativa descartada**: Escritura directa con mutex
- Genera cuello de botella en I/O
- Serializa parte del trabajo

## 4. Guía de Experimentación

### 4.1. Configuración Base

Para establecer una línea base, ejecutar con configuración automática:

```bash
./render-par test_data/configs/config1.txt test_data/scenes/scene1.txt output.ppm
```

Registrar:
- Tiempo de ejecución total
- Número de hilos usados
- Uso de CPU (con `time` o `perf`)

### 4.2. Experimento 1: Número de Hilos

**Objetivo**: Determinar el número óptimo de hilos

**Procedimiento**:
1. Modificar línea ~162 en `main.cpp`:
   ```cpp
   tbb::global_control limit_threads{
       tbb::global_control::max_allowed_parallelism, N
   };
   ```
2. Compilar: `cmake --build --preset gcc-release --target render-par`
3. Ejecutar con N = 1, 2, 4, 8, 12, 16
4. Graficar: tiempo vs. número de hilos

**Métricas esperadas**:
- Speedup: T(1) / T(N)
- Eficiencia: Speedup / N
- Punto de saturación (donde más hilos no mejoran)

### 4.3. Experimento 2: Estrategia de Particionamiento

**Objetivo**: Comparar `auto_partitioner`, `simple_partitioner`, `static_partitioner`

**Procedimiento**:
1. Modificar línea ~199 en `main.cpp`
2. Compilar y ejecutar con cada estrategia
3. Usar el número óptimo de hilos del Experimento 1

**Predicción**:
- `auto_partitioner`: mejor para escenas complejas
- `static_partitioner`: mejor para escenas uniformes

### 4.4. Experimento 3: Tamaño de Grano

**Objetivo**: Encontrar el balance overhead vs. balance de carga

**Procedimiento**:
1. Modificar líneas ~192-193 en `main.cpp`
2. Probar grain_size = 1, 5, 10, 25, 50, 100
3. Usar la mejor configuración de hilos y particionador

**Observar**:
- Granos muy pequeños: alto overhead de división
- Granos muy grandes: desbalance de carga (hilos ociosos al final)

### 4.5. Experimento 4: Escalabilidad con Resolución

**Objetivo**: Estudiar cómo escala la solución con imágenes más grandes

**Procedimiento**:
1. Modificar `image_width` en config1.txt: 200, 400, 600, 800, 1200
2. Mantener configuración óptima de parámetros
3. Medir tiempo vs. número de píxeles

**Métrica**:
- Verificar escalabilidad lineal: T ∝ N_pixeles

## 5. Herramientas de Medición

### 5.1. Medición de Tiempo

```bash
# Tiempo total
time ./render-par config.txt scene.txt output.ppm

# Tiempo detallado con GNU time
/usr/bin/time -v ./render-par config.txt scene.txt output.ppm
```

### 5.2. Análisis de Rendimiento con perf

```bash
# Contadores de CPU
perf stat ./render-par config.txt scene.txt output.ppm

# Análisis de caché
perf stat -e cache-references,cache-misses ./render-par config.txt scene.txt output.ppm
```

## 6. Resultados Esperados

### 6.1. Speedup Ideal vs. Real

- **Ideal**: Speedup(N) = N (eficiencia = 100%)
- **Real**: Speedup(N) < N debido a:
  - Overhead de creación de hilos
  - Sincronización (mínima en esta implementación)
  - Partes secuenciales (Ley de Amdahl)

### 6.2. Configuración Recomendada

Basado en la implementación:

- **Número de hilos**: Automático (detectado por TBB) o núcleos físicos
- **Particionador**: `auto_partitioner` (adaptativo)
- **Tamaño de grano**: 
  - Resolución baja (600×600): 1-10
  - Resolución alta (1920×1080): 25-50

## 7. Optimizaciones Adicionales (Futuras)

### 7.1. SIMD en Operaciones Vectoriales

Paralelizar operaciones dentro de `vector::dot()`, `vector::cross()` usando instrucciones SIMD.

### 7.2. Paralelización Anidada

Considerar `tbb::parallel_for` en el bucle de muestras por píxel (si `samples_per_pixel` es muy alto).

### 7.3. Mejora de Localidad de Caché

Explorar particionamiento por bloques (tiles) en lugar de filas/columnas para mejor localidad espacial.

## 8. Conclusión

La implementación utiliza:
- ✅ Paralelización del bucle principal con `tbb::parallel_for`
- ✅ Generadores aleatorios locales al hilo con `tbb::enumerable_thread_specific`
- ✅ Buffer de píxeles para escritura paralela segura
- ✅ Parámetros configurables para experimentación

**Próximos pasos**: Ejecutar los experimentos descritos y documentar los resultados en un informe con gráficas de speedup y eficiencia.
