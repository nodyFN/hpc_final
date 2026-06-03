#!/bin/bash
#SBATCH -A ACD115061
#SBATCH --partition=nycugpu_queue
#SBATCH --nodes=1
#SBATCH --ntasks-per-node=8
#SBATCH --gres=gpu:2
#SBATCH --time=01:00:00
#SBATCH --job-name=karman_manual_opt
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

export OMP_NUM_THREADS=1
export OMPI_MCA_opal_cuda_support=false

cd $WORKDIR
mkdir -p src build logs results

echo "===== Phase 1: Preprocess with qcc ====="
cd $WORKDIR/src

# 清理之前的暫存檔
rm -rf .qcc* _karman_nomovie.c

# 使用 -source 讓 qcc 只做翻譯，不呼叫底層編譯器。
# 這會產出一個純 C 語言檔案，檔名預設會在前面加上底線： _karman_nomovie.c
qcc -source -D_MPI=1 -D_GNU_SOURCE -D_DEFAULT_SOURCE -grid=quadtree karman_nomovie.c

echo "===== Phase 2: Manual Compile with Advanced Flags ====="
# 直接呼叫 mpicc，並注入 HPC 常用的極致最佳化參數
# -O3          : 啟用最高層級的迴圈展開與程式碼最佳化
# -march=native: 針對台灣杉二號的硬體指令集（如 AVX-512）進行客製化編譯
# -ffast-math  : 放寬嚴格的 IEEE 浮點數規範以換取更快的數學運算（CFD 常用）
# -I$BASILISK  : 告訴編譯器去哪裡尋找 Basilisk 的標頭檔 (header files)

mpicc -std=gnu99 -O3 -march=native -Wall \
  -D_MPI=1 -D_GNU_SOURCE -D_DEFAULT_SOURCE \
  -I$BASILISK \
  _karman_nomovie.c \
  -o $WORKDIR/build/karman_manual_opt_mpi \
  -lm

echo "===== Phase 3: Run Optimized Baseline ====="
cd $WORKDIR

RUN_DIR=$WORKDIR/results/karman_manual_opt_${SLURM_JOB_ID}
mkdir -p $RUN_DIR
cd $RUN_DIR

NTASKS=${SLURM_NTASKS:-8}

/usr/bin/time -p mpirun -np $NTASKS $WORKDIR/build/karman_manual_opt_mpi \
  > stdout.txt \
  2> stderr.txt

# 提取 perfs 數據
cp perfs $RUN_DIR/perfs.txt 2>/dev/null || true

echo "===== Done ====="
date