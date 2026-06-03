#!/bin/bash
#SBATCH -A ACD115061
#SBATCH --partition=nycugpu_queue
#SBATCH --nodes=1
#SBATCH --ntasks-per-node=1
#SBATCH --gres=gpu:1
#SBATCH --time=01:00:00
#SBATCH --job-name=karman_gpu_serial
#SBATCH --chdir=/home/nody0105/hipac_basilisk
#SBATCH --output=/home/nody0105/hipac_basilisk/logs/%x_%j.out
#SBATCH --error=/home/nody0105/hipac_basilisk/logs/%x_%j.err

set -euo pipefail

module purge
# 只需要載入 CUDA 模組，不需要 OpenMPI 了
module load cuda || true 

export WORKDIR=/home/nody0105/hipac_basilisk
export BASILISK=/work/00alvinhpc00/ACD115061/basilisk/src

export PATH=$BASILISK:$PATH
hash -r

# 編譯器改用傳統的 gcc 即可，不需要 mpicc
export CC99='gcc -std=gnu99 -D_GNU_SOURCE -D_DEFAULT_SOURCE'
export OMP_NUM_THREADS=1

cd $WORKDIR
mkdir -p src build logs results

echo "===== Compile GPU Serial baseline ====="
cd $WORKDIR/src

# 【關鍵修改】：保留 -gpu，但拿掉 -D_MPI=1
qcc -gpu -O2 -Wall -D_GNU_SOURCE -D_DEFAULT_SOURCE -grid=quadtree \
  karman_nomovie.c \
  -o $WORKDIR/build/karman_nomovie_gpu_serial -lm

echo "===== Run GPU Serial baseline ====="
cd $WORKDIR

RUN_DIR=$WORKDIR/results/karman_gpu_serial_${SLURM_JOB_ID}
mkdir -p $RUN_DIR
cd $RUN_DIR

# 【關鍵修改】：直接執行二進位檔，不使用 mpirun
/usr/bin/time -p $WORKDIR/build/karman_nomovie_gpu_serial \
  > stdout.txt \
  2> stderr.txt

cp perfs $RUN_DIR/perfs.txt 2>/dev/null || true

echo "===== Done ====="
date