#!/bin/bash
#SBATCH -A ACD115061
#SBATCH --partition=nycugpu_queue
#SBATCH --nodes=1
#SBATCH --ntasks-per-node=8
#SBATCH --gres=gpu:2
#SBATCH --time=01:00:00
#SBATCH --job-name=karman_official_mpi
#SBATCH --chdir=/work/00alvinhpc00/ACD115061/hipac_basilisk
#SBATCH --output=/work/00alvinhpc00/ACD115061/hipac_basilisk/logs/%x_%j.out
#SBATCH --error=/work/00alvinhpc00/ACD115061/hipac_basilisk/logs/%x_%j.err

set -euo pipefail

module purge
module load openmpi

export WORKDIR=/work/00alvinhpc00/ACD115061/hipac_basilisk
export BASILISK=/work/00alvinhpc00/ACD115061/basilisk/src

export PATH=$BASILISK:$PATH
hash -r

export CC99='mpicc -std=gnu99 -D_GNU_SOURCE -D_DEFAULT_SOURCE'
export OMP_NUM_THREADS=1

unset OMPI_MCA_mpi_cuda_support || true
unset OMPI_MCA_opal_cuda_support || true
export OMPI_MCA_opal_cuda_support=false

cd $WORKDIR
mkdir -p src build logs results

echo "===== Environment ====="
date
hostname
echo "WORKDIR=$WORKDIR"
echo "BASILISK=$BASILISK"
echo "CC99=$CC99"
echo "SLURM_JOB_ID=$SLURM_JOB_ID"
echo "SLURM_NTASKS=${SLURM_NTASKS:-unset}"
which qcc
which mpicc
which srun
which mpirun || true

echo "===== Check Basilisk source ====="
ls -l $BASILISK/examples/karman.c

echo "===== Prepare source ====="
cp $BASILISK/examples/karman.c $WORKDIR/src/karman_official.c
ls -l $WORKDIR/src/karman_official.c

echo "===== Compile official karman baseline ====="
cd $WORKDIR/src

qcc -cpu -O2 -Wall -D_MPI=1 -D_GNU_SOURCE -D_DEFAULT_SOURCE -grid=quadtree \
  karman_official.c \
  -o $WORKDIR/build/karman_official_mpi -lm

echo "===== Check binary ====="
ls -lh $WORKDIR/build/karman_official_mpi
file $WORKDIR/build/karman_official_mpi

echo "===== Run official baseline ====="
cd $WORKDIR

RUN_DIR=$WORKDIR/results/karman_official_${SLURM_JOB_ID}
mkdir -p $RUN_DIR
cd $RUN_DIR

NTASKS=${SLURM_NTASKS:-8}

# Inside an sbatch allocation, srun is normally the correct Slurm launcher.
# This is not running srun on the login node; it runs inside the batch job.
/usr/bin/time -p srun -n $NTASKS $WORKDIR/build/karman_official_mpi \
  > stdout.txt \
  2> stderr.txt

echo "===== Done ====="
date
