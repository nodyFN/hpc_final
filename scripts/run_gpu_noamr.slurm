#!/bin/bash
#SBATCH -A ACD115061
#SBATCH --partition=nycugpu_queue
#SBATCH --nodes=1
#SBATCH --ntasks-per-node=1
#SBATCH --gres=gpu:1
#SBATCH --time=01:00:00
#SBATCH --job-name=karman_gpu_noamr
#SBATCH --chdir=/home/nody0105/hipac_basilisk
#SBATCH --output=/home/nody0105/hipac_basilisk/logs/%x_%j.out
#SBATCH --error=/home/nody0105/hipac_basilisk/logs/%x_%j.err

set -euo pipefail

module purge
module load cuda || true 

export WORKDIR=/home/nody0105/hipac_basilisk
export BASILISK=/work/00alvinhpc00/ACD115061/basilisk/src

export PATH=$BASILISK:$PATH
hash -r

export CC99='gcc -std=gnu99 -D_GNU_SOURCE -D_DEFAULT_SOURCE'
export OMP_NUM_THREADS=1

cd $WORKDIR
mkdir -p src build logs results

echo "===== Compile GPU No-AMR (O3 Optimized) ====="
cd $WORKDIR/src

# 清理舊的編譯檔
rm -rf .qcc*

# 【關鍵】：保留 -gpu，加上 -O3 最佳化，且不使用 MPI
qcc -gpu -O3 -Wall -D_GNU_SOURCE -D_DEFAULT_SOURCE -grid=quadtree \
  karman_nomovie.c \
  -o $WORKDIR/build/karman_gpu_noamr -lm

echo "===== Run GPU No-AMR ====="
cd $WORKDIR

RUN_DIR=$WORKDIR/results/karman_gpu_noamr_${SLURM_JOB_ID}
mkdir -p $RUN_DIR
cd $RUN_DIR

# 直接執行，不經過 mpirun
/usr/bin/time -p $WORKDIR/build/karman_gpu_noamr \
  > stdout.txt \
  2> stderr.txt

cp perfs $RUN_DIR/perfs.txt 2>/dev/null || true

echo "===== Done ====="
date