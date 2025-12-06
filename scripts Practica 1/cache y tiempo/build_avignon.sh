#!/bin/bash
#SBATCH --job-name=render-build
#SBATCH --output=avignon_benchmark_results/slurm-build-%j.out
#SBATCH --error=avignon_benchmark_results/slurm-build-%j.err
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=1
#SBATCH --time=00:1tail -f build_XXXXX.out
0:00

set -Eeuo pipefail
cd ~/LAB_DATA/render-2025-a-m80-05
./scripts/build.sh
