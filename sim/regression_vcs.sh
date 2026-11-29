#!/bin/bash

#============================================================
# File Name   : regression_vcs.sh
# Description : DPU UVM regression flow
#
# Flow:
# - Compile once
# - Run all UVM tests using same simv
# - No FSDB generation
# - Collect cumulative coverage
# - Generate final URG coverage report
#============================================================


#------------------------------------------------------------
# Tool Setup
#------------------------------------------------------------

# module load synopsys/vcs/2021.09-SP2-8-Z
# module load synopsys/verdi3/2021.09-SP2-8


#------------------------------------------------------------
# Project Root
#------------------------------------------------------------

ROOT=$(cd "$(dirname "$0")/.." && pwd)
cd "$ROOT" || exit 1


#------------------------------------------------------------
# Output Directories
#------------------------------------------------------------

mkdir -p logs
mkdir -p coverage


#------------------------------------------------------------
# Files / Directories
#------------------------------------------------------------

COMPILE_LOG="logs/regression_compile.log"
REG_LOG="logs/regression.log"

COV_DB="coverage/dpu_regression.vdb"
COV_REPORT="coverage/regression_report"


#------------------------------------------------------------
# Regression Test List
#------------------------------------------------------------

TESTS=(
    apb_write_test
    apb_readback_test

    dpu_basic_transfer_test
    dpu_single_word_test
    dpu_boundary_valid_test

    dpu_zero_length_test
    dpu_src_oob_test
    dpu_dst_oob_test

    dpu_irq_clear_test
    dpu_status_test

    dpu_back_to_back_transfer_test
    dpu_start_while_busy_test

    dpu_reset_during_transfer_test
    dpu_overlap_test

    dpu_random_transfer_test
)


#------------------------------------------------------------
# Cleanup
#------------------------------------------------------------

rm -rf simv
rm -rf simv.daidir
rm -rf csrc

rm -rf "$COV_DB"
rm -rf "$COV_REPORT"

rm -f "$COMPILE_LOG"
rm -f "$REG_LOG"

for TEST in "${TESTS[@]}"
do
    rm -f "logs/${TEST}.log"
done


#============================================================
# STEP 1 : COMPILE ONCE
#============================================================

echo "======================================"
echo " DPU CONTROLLER UVM REGRESSION"
echo "======================================"
echo "ROOT        = $ROOT"
echo "TOTAL TESTS = ${#TESTS[@]}"
echo "======================================"

echo ""
echo "======================================"
echo " STEP 1 : COMPILE ONCE"
echo "======================================"

vcs \
  -full64 \
  -sverilog \
  -timescale=1ns/1ps \
  -ntb_opts uvm \
  -debug_access+all \
  -kdb \
  -P "$VERDI_HOME/share/PLI/VCS/LINUX64/novas.tab" \
     "$VERDI_HOME/share/PLI/VCS/LINUX64/pli.a" \
  -f sim/top.vc \
  -o simv \
  -cm line+cond+fsm+tgl+branch \
  -cm_dir "$COV_DB" \
  -l "$COMPILE_LOG"


if [ $? -ne 0 ]; then

    echo ""
    echo "VCS COMPILE FAILED"
    echo "Check: $COMPILE_LOG"

    exit 1

fi


echo ""
echo "VCS COMPILE PASSED"


#============================================================
# STEP 2 : RUN ALL TESTS
#============================================================

echo ""
echo "======================================"
echo " STEP 2 : RUN TESTS"
echo "======================================"

PASS=0
FAIL=0


for TEST in "${TESTS[@]}"
do

    echo ""
    echo "--------------------------------------"
    echo " RUNNING : $TEST"
    echo "--------------------------------------"

    SIM_LOG="logs/${TEST}.log"

    ./simv \
      +UVM_TESTNAME="$TEST" \
      +UVM_VERBOSITY=UVM_MEDIUM \
      -cm line+cond+fsm+tgl+branch \
      -cm_dir "$COV_DB" \
      -cm_name "$TEST" \
      -l "$SIM_LOG"

    STATUS=$?


    if [ $STATUS -eq 0 ]; then

        echo "[PASS] $TEST" | tee -a "$REG_LOG"

        PASS=$((PASS + 1))

    else

        echo "[FAIL] $TEST" | tee -a "$REG_LOG"

        FAIL=$((FAIL + 1))

    fi

done


#============================================================
# STEP 3 : REGRESSION SUMMARY
#============================================================

echo ""
echo "======================================"
echo " STEP 3 : REGRESSION SUMMARY"
echo "======================================"

echo "TOTAL = ${#TESTS[@]}"
echo "PASS  = $PASS"
echo "FAIL  = $FAIL"

{
    echo ""
    echo "======================================"
    echo " REGRESSION SUMMARY"
    echo "======================================"
    echo "TOTAL = ${#TESTS[@]}"
    echo "PASS  = $PASS"
    echo "FAIL  = $FAIL"
    echo "======================================"
} >> "$REG_LOG"


#============================================================
# STEP 4 : GENERATE COVERAGE REPORT
#============================================================

echo ""
echo "======================================"
echo " STEP 4 : COVERAGE REPORT"
echo "======================================"

urg \
  -dir "$COV_DB" \
  -report "$COV_REPORT"


if [ $? -ne 0 ]; then

    echo ""
    echo "URG COVERAGE REPORT FAILED"

    exit 1

fi


#============================================================
# FINAL SUMMARY
#============================================================

echo ""
echo "======================================"
echo " REGRESSION COMPLETED"
echo "======================================"
echo "TOTAL           = ${#TESTS[@]}"
echo "PASS            = $PASS"
echo "FAIL            = $FAIL"
echo ""
echo "REGRESSION LOG  = $REG_LOG"
echo "COVERAGE DB     = $COV_DB"
echo "COVERAGE REPORT = $COV_REPORT/dashboard.html"
echo "======================================"


#------------------------------------------------------------
# Return failure if any regression test failed
#------------------------------------------------------------

if [ $FAIL -ne 0 ]; then
    exit 1
fi

exit 0
