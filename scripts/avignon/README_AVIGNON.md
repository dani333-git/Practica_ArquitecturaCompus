# Guía de Ejecución en Avignon

## Resumen

Este documento describe cómo ejecutar los benchmarks del proyecto `render-par` en el clúster Avignon de la UC3M.

## Estructura de Scripts

```
scripts/avignon/
├── build_avignon.sh          # Compila el proyecto en stan
├── benchmark_full.sh         # Benchmark completo de parámetros
├── benchmark_all_scenes.sh   # Benchmark de todas las escenas
└── deploy_to_avignon.sh      # Script de despliegue automático
```

## Método 1: Despliegue Automático (Recomendado)

### Paso 1: Desde tu máquina local (DevContainer o terminal)

```bash
cd /workspace
chmod +x scripts/avignon/deploy_to_avignon.sh
./scripts/avignon/deploy_to_avignon.sh TU_USUARIO_UC3M
```

Por ejemplo:
```bash
./scripts/avignon/deploy_to_avignon.sh a0525972
```

### Paso 2: Conectar a Avignon

```bash
ssh a0525972@avignon.lab.inf.uc3m.es
cd ~/render_project_avignon
```

### Paso 3: Lanzar compilación

```bash
sbatch -p stan scripts/avignon/build_avignon.sh
```

Anota el JOB_ID que te devuelve (por ejemplo: `Submitted batch job 123456`)

### Paso 4: Verificar que la compilación terminó

```bash
squeue -u $USER  # Ver trabajos pendientes
cat logs/build-*.out  # Ver salida de compilación
```

### Paso 5: Lanzar benchmarks (cuando termine la compilación)

**Opción A: Benchmark completo de parámetros** (evalúa hilos, particionadores, grain sizes)
```bash
sbatch -p stan scripts/avignon/benchmark_full.sh
```

**Opción B: Con dependencia automática**
```bash
sbatch -p stan --dependency=afterok:123456 scripts/avignon/benchmark_full.sh
```
(Reemplaza 123456 con el JOB_ID de la compilación)

**Opción C: Benchmark de todas las escenas**
```bash
sbatch -p stan scripts/avignon/benchmark_all_scenes.sh
```

## Método 2: Despliegue Manual

### Paso 1: Comprimir y subir el proyecto

```bash
# Desde el directorio del proyecto
tar -czf render-project.tar.gz --exclude='out' --exclude='.git' --exclude='*.tar.gz' .
scp render-project.tar.gz TU_USUARIO@avignon.lab.inf.uc3m.es:~/
```

### Paso 2: Preparar en Avignon

```bash
ssh TU_USUARIO@avignon.lab.inf.uc3m.es
mkdir -p ~/render_project_avignon
cd ~/render_project_avignon
tar -xzf ~/render-project.tar.gz
mkdir -p logs results
chmod +x scripts/avignon/*.sh
```

### Paso 3: Compilar y ejecutar benchmarks

(Igual que en el Método 1, pasos 3-5)

## Parámetros de Paralelización

El programa `render-par` acepta las siguientes **variables de entorno**:

| Variable | Descripción | Valores | Default |
|----------|-------------|---------|---------|
| `TBB_NUM_THREADS` | Número de hilos | 1-256, 0=auto | 0 (auto) |
| `TBB_PARTITIONER` | Estrategia de partición | `auto`, `simple`, `static` | `auto` |
| `TBB_GRAIN_SIZE` | Tamaño de grano | 1-100+ | 1 |

### Ejemplo de uso manual:

```bash
export TBB_NUM_THREADS=64
export TBB_PARTITIONER=auto
export TBB_GRAIN_SIZE=10
./out/build/default/par/Release/render-par config.txt scene.txt output.ppm
```

## Evaluaciones del Proyecto

Según el enunciado, se deben evaluar:

### 1. Número de Hilos
- Valores: 1, 2, 4, 8, 16, 32, 64, 128, 256 (potencias de 2)
- Con `auto_partitioner` y `grain_size=1`

### 2. Estrategias de Particionamiento
- `simple_partitioner`: División recursiva hasta el tamaño de grano
- `static_partitioner`: División uniforme sin balance de carga
- `auto_partitioner`: Optimización automática (recomendado)

### 3. Tamaño de Grano
- Valores: 1, 2, 5, 10, 25, 50, 100
- Afecta la granularidad de división del trabajo

## Monitorización

### Ver trabajos en cola
```bash
squeue -u $USER
```

### Ver información del nodo stan
```bash
srun -p stan lscpu
```

### Ver salida de un trabajo
```bash
cat results/benchmark-JOBID.out
cat logs/build-JOBID.out
```

### Cancelar un trabajo
```bash
scancel JOBID
```

## Resultados

Los resultados se guardan en:
- `results/benchmark_results_TIMESTAMP.csv` - Datos en formato CSV
- `results/analyze_TIMESTAMP.sh` - Script de análisis generado automáticamente

### Formato del CSV
```
threads,partitioner,grain_size,run,time_seconds,instructions,cycles,cache_refs,cache_misses,branches,branch_misses,energy_pkg_joules
```

### Análisis de resultados
```bash
./results/analyze_TIMESTAMP.sh results/benchmark_results_TIMESTAMP.csv
```

## Características del Nodo Stan

El nodo `stan` del clúster Avignon tiene:
- Arquitectura NUMA
- Alto número de cores (hasta 256 hilos)
- Soporte para medición de energía (`power/energy-pkg/`)

Para ver las características específicas:
```bash
srun -p stan lscpu
srun -p stan cat /proc/cpuinfo | head -50
```

## Troubleshooting

### Error: "No se encuentra el ejecutable"
- Asegúrate de que la compilación terminó correctamente
- Verifica con `ls out/build/default/par/Release/render-par`

### Error en la compilación
- Revisa `logs/build-*.out` y `logs/build-*.err`
- Asegúrate de que el entorno está correctamente configurado

### Trabajo pendiente mucho tiempo
- La cola `stan` puede tener alta demanda
- Verifica con `squeue -p stan`

### Errores de permisos
```bash
chmod +x scripts/avignon/*.sh
```
