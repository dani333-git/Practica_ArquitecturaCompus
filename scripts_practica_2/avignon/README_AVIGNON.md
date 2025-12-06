# Guía de Ejecución en Avignon - Práctica 2

## Estructura de Scripts

```
scripts_practica_2/avignon/
├── build_avignon.sh           # Compila el proyecto en stan
├── lanzar_todas_escenas.sh    # Lanza benchmarks de TODAS las escenas (1-5)
├── bench_hilos.sh             # Evalúa hilos: 1-112 (escena 5)
├── bench_part.sh              # Evalúa particionadores (escena 5)
├── bench_grano.sh             # Evalúa tamaños de grano (escena 5)
├── deploy_to_avignon.sh       # Script de despliegue automático
├── escenas/                   # Scripts por escena individual
│   ├── bench_escena1.sh       # Escena 1 (~10 min)
│   ├── bench_escena2.sh       # Escena 2 (~15 min)
│   ├── bench_escena3.sh       # Escena 3 (~20 min)
│   ├── bench_escena4.sh       # Escena 4 (~30 min)
│   └── bench_escena5.sh       # Escena 5 (~60 min) ⭐ IMPORTANTE
└── README_AVIGNON.md          # Esta guía
```

## ⭐ Escena 5 - Referencia

El escenario 5 es el **más importante para la calificación**:
- **Tiempo de referencia para 5/10: 175 segundos**
- Nuestro mejor resultado: ~27.5 segundos (6.4x speedup)

## Uso

### 1. Desplegar el proyecto

Desde tu máquina local:
```bash
cd <directorio_proyecto>
bash scripts_practica_2/avignon/deploy_to_avignon.sh a0525972
```

### 2. Conectar a Avignon

```bash
ssh a0525972@avignon.lab.inf.uc3m.es
cd ~/render_project_avignon
```

### 3. Compilar

```bash
sbatch scripts_practica_2/avignon/build_avignon.sh
squeue -u $USER  # Ver estado
```

### 4. Ejecutar benchmarks

**Opción A: Todas las escenas de golpe**
```bash
bash scripts_practica_2/avignon/lanzar_todas_escenas.sh
```

**Opción B: Escenas individuales**
```bash
sbatch scripts_practica_2/avignon/escenas/bench_escena1.sh
sbatch scripts_practica_2/avignon/escenas/bench_escena2.sh
sbatch scripts_practica_2/avignon/escenas/bench_escena3.sh
sbatch scripts_practica_2/avignon/escenas/bench_escena4.sh
sbatch scripts_practica_2/avignon/escenas/bench_escena5.sh  # La importante
```

**Opción C: Evaluación de parámetros (escena 5)**
```bash
sbatch scripts_practica_2/avignon/bench_hilos.sh   # Diferentes hilos
sbatch scripts_practica_2/avignon/bench_part.sh    # Particionadores
sbatch scripts_practica_2/avignon/bench_grano.sh   # Tamaño de grano
```

### 5. Ver resultados

```bash
# Ver CSVs generados
cat results/escena*_*.csv
cat results/eval_*.csv

# Descargar a local
scp a0525972@avignon.lab.inf.uc3m.es:~/render_project_avignon/results/*.csv ./results/
```

## Métricas Capturadas

Cada benchmark genera un CSV con:
- `escena/threads` - Escena o número de hilos
- `partitioner` - Tipo de particionador (simple/static/auto)
- `grain_size` - Tamaño de grano
- `time_s` - Tiempo de ejecución (segundos)
- `cycles` - Ciclos de CPU
- `instructions` - Instrucciones ejecutadas
- `ipc` - Instructions per cycle
- `energy_j` - Energía consumida (Joules)
- `power_w` - Potencia media (Watts)
- `speedup` - Aceleración vs secuencial

## Notas

- Stan tiene **112 cores**, TBB puede usar hasta 111
- TBB lanzará warnings con >111 hilos, es **normal** según el profesor
- Escenas 1-4 usan `test_data/`, escena 5 usa `test_data_2/`
- Los resultados se guardan en `results/`
