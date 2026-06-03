#!/bin/bash
#SBATCH -A ACD115061
#SBATCH --partition=nycugpu_queue
#SBATCH --nodes=1
#SBATCH --ntasks-per-node=8
#SBATCH --gres=gpu:2
#SBATCH --time=01:00:00
#SBATCH --job-name=karman_nomovie_mpi
#SBATCH --chdir=/home/nody0105/hipac_basilisk
#SBATCH --output=/home/nody0105/hipac_basilisk/logs/%x_%j.out
#SBATCH --error=/home/nody0105/hipac_basilisk/logs/%x_%j.err

set -euo pipefail

module purge
module load openmpi

export WORKDIR=/home/nody0105/hipac_basilisk
export BASILISK=/work/00alvinhpc00/ACD115061/basilisk/src

export PATH=$BASILISK:$PATH
hash -r

export CC99='mpicc -std=gnu99 -D_GNU_SOURCE -D_DEFAULT_SOURCE'
export OMP_NUM_THREADS=1
export OMPI_MCA_opal_cuda_support=false

cd $WORKDIR
mkdir -p src build logs results

echo "===== Compile nomovie karman baseline ====="
cd $WORKDIR/src

qcc -cpu -O2 -Wall -D_MPI=1 -D_GNU_SOURCE -D_DEFAULT_SOURCE -grid=quadtree \
  karman_nomovie.c \
  -o $WORKDIR/build/karman_nomovie_mpi -lm

echo "===== Run nomovie baseline ====="
cd $WORKDIR

RUN_DIR=$WORKDIR/results/karman_nomovie_mpi_${SLURM_JOB_ID}
mkdir -p $RUN_DIR
cd $RUN_DIR

NTASKS=${SLURM_NTASKS:-8}

/usr/bin/time -p mpirun -np $NTASKS $WORKDIR/build/karman_nomovie_mpi \
  > stdout.txt \
  2> stderr.txt

# 提取 perfs 數據
cp perfs $RUN_DIR/perfs.txt 2>/dev/null || true

echo "===== Done ====="
date