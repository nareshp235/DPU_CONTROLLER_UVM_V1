#!/bin/bash

#module load synopsys/vcs/2021.09-SP2-8-Z
#module load synopsys/verdi3/2021.09-SP2-8

ROOT=$(cd "$(dirname "$0")/.." && pwd)
cd "$ROOT" || exit 1

mkdir -p logs

rm -rf csrc simv simv.daidir
rm -f logs/rtl_compile.log

echo "======================================"
echo " DPU RTL COMPILE - VCS"
echo "======================================"
echo "ROOT = $ROOT"
echo "======================================"

vcs \
  -full64 \
  -sverilog \
  -debug_access+all \
  -kdb \
  -f rtl/dut.vc \
  -o simv \
  -l logs/rtl_compile.log

if [ $? -ne 0 ]; then
    echo "RTL COMPILE FAILED"
    exit 1
fi

echo "RTL COMPILE PASSED"
