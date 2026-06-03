#!/bin/bash
#SBATCH -A ACD115061
#SBATCH --partition=nycugpu_queue
#SBATCH --nodes=1
#SBATCH --ntasks-per-node=8
#SBATCH --gres=gpu:2
#SBATCH --time=01:00:00
#SBATCH --job-name=karman_gpu_mpi
#SBATCH --chdir=/home/nody0105/hipac_basilisk
#SBATCH --output=/home/nody0105/hipac_basilisk/logs/%x_%j.out
#SBATCH --error=/home/nody0105/hipac_basilisk/logs/%x_%j.err

set -euo pipefail

module purge
module load openmpi
# 台灣杉二號的 openmpi 模組通常自帶 CUDA 依賴，但保險起見我們也把 cuda 載入
module load cuda || true 

export WORKDIR=/home/nody0105/hipac_basilisk
export BASILISK=/work/00alvinhpc00/ACD115061/basilisk/src

export PATH=$BASILISK:$PATH
hash -r

export CC99='mpicc -std=gnu99 -D_GNU_SOURCE -D_DEFAULT_SOURCE'
export OMP_NUM_THREADS=1

# 【關鍵修改 1】開啟 OpenMPI 的 CUDA 支援 (移除之前的 unset 與 false)
export OMPI_MCA_opal_cuda_support=true
export OMPI_MCA_mpi_cuda_support=true

cd $WORKDIR
mkdir -p src build logs results

echo "===== Compile GPU karman baseline ====="
cd $WORKDIR/src

# 【關鍵修改 2】將 qcc 的 -cpu 改為 -gpu
qcc -gpu -O2 -Wall -D_MPI=1 -D_GNU_SOURCE -D_DEFAULT_SOURCE -grid=quadtree \
  karman_nomovie.c \
  -o $WORKDIR/build/karman_nomovie_gpu -lm

echo "===== Run GPU baseline ====="
cd $WORKDIR

RUN_DIR=$WORKDIR/results/karman_gpu_mpi_${SLURM_JOB_ID}
mkdir -p $RUN_DIR
cd $RUN_DIR

NTASKS=${SLURM_NTASKS:-8}

# 執行 GPU 版本
/usr/bin/time -p mpirun -np $NTASKS $WORKDIR/build/karman_nomovie_gpu \
  > stdout.txt \
  2> stderr.txt

cp perfs $RUN_DIR/perfs.txt 2>/dev/null || true

echo "===== Done ====="
date