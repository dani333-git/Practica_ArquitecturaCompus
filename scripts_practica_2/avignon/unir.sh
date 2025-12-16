#!/bin/bash
cd ~/render_project_avignon/results

# Definimos nombre del archivo final
FINAL="TABLA_FINAL.csv"

echo "Uniendo resultados en $FINAL..."

# Crear cabecera
echo "Tipo,Escena,Hilos,Particionador,Grano,Tiempo,Energia,Potencia" > $FINAL

# Concatenar todos los CSVs individuales (los obreros no escriben cabecera, así que es seguro)
cat *.csv >> $FINAL

echo "¡Hecho! Resultados listos en results/$FINAL"