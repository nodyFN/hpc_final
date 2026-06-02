#!/bin/bash
#SBATCH -A ACD115061
#SBATCH --partition=nycugpu_queue
#SBATCH --nodes=1
#SBATCH --ntasks-per-node=32
#SBATCH --gres=gpu:8
#SBATCH --time=01:00:00
#SBATCH --job-name=karman_serial
#SBATCH --chdir=/work/00alvinhpc00/ACD115061/hipac_basilisk
#SBATCH --output=/work/00alvinhpc00/ACD115061/hipac_basilisk/logs/%x_%j.out
#SBATCH --error=/work/00alvinhpc00/ACD115061/hipac_basilisk/logs/%x_%j.err

set -euo pipefail

module purge

source /work/00alvinhpc00/ACD115061/hipac_basilisk/env.sh

export CC99='gcc -std=gnu99 -D_GNU_SOURCE -D_DEFAULT_SOURCE'
export OMP_NUM_THREADS=1

cd $WORKDIR
mkdir -p src build logs results

echo "===== Environment ====="
date
hostname
echo "WORKDIR=$WORKDIR"
echo "BASILISK=$BASILISK"
echo "CC99=$CC99"
which qcc
which gcc

echo "===== Prepare official source ====="
cp $BASILISK/examples/karman.c src/karman_official.c
diff -u $BASILISK/examples/karman.c src/karman_official.c || true

echo "===== Compile serial official karman ====="
cd $WORKDIR/src
rm -rf .qcc*

qcc -O2 -Wall \
  -D_GNU_SOURCE \
  -D_DEFAULT_SOURCE \
  -grid=quadtree \
  karman_official.c \
  -o $WORKDIR/build/karman_official_serial -lm

echo "===== Run serial official karman ====="
RUN_DIR=$WORKDIR/results/karman_serial_${SLURM_JOB_ID}
mkdir -p $RUN_DIR
cd $RUN_DIR

/usr/bin/time -p $WORKDIR/build/karman_official_serial \
  > stdout.txt \
  2> stderr.txt

echo "===== Done ====="
date
