#!/bin/bash

# --- CORRECCIÓN CRÍTICA ---
# Ahora apunta al archivo real "lanzador.sh" en vez de al fantasma "worker.sh"
WORKER="scripts_practica_2/avignon/lanzador.sh"
LOGS="results/logs"

# Crear carpeta de logs para que no falle sbatch
mkdir -p results/logs

echo "=== LANZANDO BATERÍA DIVIDE Y VENCERÁS (CORREGIDO) ==="

# Función para enviar trabajo (wrapper de sbatch)
lanzar() {
    # $1=Tipo, $2=Escena, $3=Hilos, $4=Part, $5=Grano
    JOB_NAME="${1}_S${2}_T${3}"
    
    # Enviamos el trabajo pasándole las variables de entorno
    sbatch --job-name=$JOB_NAME \
           --output="$LOGS/$JOB_NAME.out" \
           --error="$LOGS/$JOB_NAME.err" \
           --export=TYPE=$1,SCENE_ID=$2,THREADS=$3,PART=$4,GRAIN=$5 \
           $WORKER > /dev/null
           
    echo " -> Enviado: Escena $2 | Hilos $3 | $4 | Grano $5"
}

# 1. ESCENAS 1-4 (Comparativa Base: 1 vs 64 Hilos)
echo "--- Grupo 1: Escenas 1-4 ---"
for s in 1 2 3 4; do
    lanzar "escenas" $s 64 "auto" 1
    # Lanzamos el de 1 hilo también. Si da timeout, solo falla ese.
    lanzar "escenas" $s 1 "auto" 1 
done

# 2. ESCENA 5 - ESCALABILIDAD (Potencias de 2)
echo "--- Grupo 2: Barrido de Hilos (Escena 5) ---"
for h in 1 2 4 8 16 32 64 128 256; do
    lanzar "hilos" 5 $h "auto" 1
done

# 3. ESCENA 5 - PARTICIONADORES (A 64 Hilos)
echo "--- Grupo 3: Particionadores ---"
lanzar "part" 5 64 "simple" 1
lanzar "part" 5 64 "static" 1
# 'auto' ya se lanzó en el grupo 2

# 4. ESCENA 5 - TAMAÑO DE GRANO (A 64 Hilos)
echo "--- Grupo 4: Granos ---"
for g in 4 16 64 256; do
    lanzar "grano" 5 64 "auto" $g
done
# '1' ya se lanzó en el grupo 2

echo "TODO LANZADO."
echo "Vigila la cola con: watch -n 2 squeue -u \$USER"