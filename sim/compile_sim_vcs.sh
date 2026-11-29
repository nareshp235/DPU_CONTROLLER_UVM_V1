#!/bin/bash

#============================================================
# File Name   : compile_sim_vcs.sh
# Description : Compile + run one UVM test.
#
# Usage:
#   ./sim/compile_sim_vcs.sh <test_name>
#   ./sim/compile_sim_vcs.sh <test_name> +WAVES
#   ./sim/compile_sim_vcs.sh <test_name> +COV
#   ./sim/compile_sim_vcs.sh <test_name> +WAVES +COV
#
# Examples:
#   ./sim/compile_sim_vcs.sh dpu_single_word_test
#   ./sim/compile_sim_vcs.sh dpu_single_word_test +WAVES
#   ./sim/compile_sim_vcs.sh dpu_single_word_test +COV
#   ./sim/compile_sim_vcs.sh dpu_single_word_test +WAVES +COV
#============================================================

#------------------------------------------------------------
# Tool Setup
#------------------------------------------------------------

#module load synopsys/vcs/2021.09-SP2-8-Z
#module load synopsys/verdi3/2021.09-SP2-8

#------------------------------------------------------------
# Project Root
#------------------------------------------------------------

ROOT=$(cd "$(dirname "$0")/.." && pwd)
cd "$ROOT" || exit 1

#------------------------------------------------------------
# Test Name
#------------------------------------------------------------

TEST=$1

if [ -z "$TEST" ]; then

    echo ""
    echo "ERROR: UVM test name not specified"
    echo ""
    echo "Usage:"
    echo "  ./sim/compile_sim_vcs.sh <test_name>"
    echo "  ./sim/compile_sim_vcs.sh <test_name> +WAVES"
    echo "  ./sim/compile_sim_vcs.sh <test_name> +COV"
    echo "  ./sim/compile_sim_vcs.sh <test_name> +WAVES +COV"
    echo ""

    exit 1
fi

#------------------------------------------------------------
# Runtime Options
#------------------------------------------------------------

WAVES=0
COV=0

shift

for ARG in "$@"
do

    case "$ARG" in

        +WAVES)
            WAVES=1
            ;;

        +COV)
            COV=1
            ;;

        *)
            echo "WARNING: Unknown option: $ARG"
            ;;

    esac

done

#------------------------------------------------------------
# Output Directories
#------------------------------------------------------------

mkdir -p logs
mkdir -p waves
mkdir -p coverage

#------------------------------------------------------------
# Per-Test Output Files
#------------------------------------------------------------

COMPILE_LOG="logs/vcs_compile.log"
SIM_LOG="logs/${TEST}.log"

FSDB_FILE="waves/${TEST}.fsdb"

COV_DIR="coverage/${TEST}.vdb"
COV_REPORT="coverage/${TEST}_report"

#------------------------------------------------------------
# Display Configuration
#------------------------------------------------------------

echo "======================================"
echo " DPU CONTROLLER UVM"
echo "======================================"
echo "ROOT = $ROOT"
echo "TEST = $TEST"
echo "======================================"

if [ $WAVES -eq 1 ]; then
    echo "WAVES = ENABLED"
    echo "FSDB  = $FSDB_FILE"
else
    echo "WAVES = DISABLED"
fi

if [ $COV -eq 1 ]; then
    echo "COVERAGE = ENABLED"
    echo "COV_DB   = $COV_DIR"
else
    echo "COVERAGE = DISABLED"
fi

echo "======================================"

#------------------------------------------------------------
# Cleanup
#------------------------------------------------------------

rm -rf simv
rm -rf simv.daidir
rm -rf csrc

rm -f "$COMPILE_LOG"
rm -f "$SIM_LOG"

if [ $WAVES -eq 1 ]; then
    rm -f "$FSDB_FILE"
fi

if [ $COV -eq 1 ]; then
    rm -rf "$COV_DIR"
    rm -rf "$COV_REPORT"
fi

#------------------------------------------------------------
# Build Compile Coverage Arguments
#------------------------------------------------------------

COMPILE_COV_ARGS=""

if [ $COV -eq 1 ]; then
    COMPILE_COV_ARGS="-cm line+cond+fsm+tgl+branch -cm_dir $COV_DIR"
fi

#------------------------------------------------------------
# Compile
#------------------------------------------------------------

echo ""
echo "========== COMPILE =========="

vcs \
  -full64 \
  -sverilog \
  -timescale=1ns/1ps \
  -ntb_opts uvm \
  -debug_access+all \
  -kdb \
  -P $VERDI_HOME/share/PLI/VCS/LINUX64/novas.tab \
     $VERDI_HOME/share/PLI/VCS/LINUX64/pli.a \
  -f sim/top.vc \
  -o simv \
  $COMPILE_COV_ARGS \
  -l "$COMPILE_LOG"


if [ $? -ne 0 ]; then

    echo ""
    echo "VCS COMPILE FAILED"
    echo "Check: $COMPILE_LOG"

    exit 1
fi

echo ""
echo "VCS COMPILE PASSED"

#------------------------------------------------------------
# Build Simulation Arguments
#------------------------------------------------------------

SIM_ARGS="+UVM_TESTNAME=$TEST +UVM_VERBOSITY=UVM_MEDIUM"


if [ $WAVES -eq 1 ]; then

    SIM_ARGS="$SIM_ARGS +WAVES +FSDB_FILE=$FSDB_FILE"

fi

SIM_COV_ARGS=""

if [ $COV -eq 1 ]; then
    SIM_COV_ARGS="-cm line+cond+fsm+tgl+branch -cm_dir $COV_DIR"
fi

#------------------------------------------------------------
# Run Simulation
#------------------------------------------------------------

echo ""
echo "========== RUN =========="
echo "Running UVM test: $TEST"
echo "SIM_ARGS = $SIM_ARGS"
echo ""

./simv \
  $SIM_ARGS \
  $SIM_COV_ARGS \
  -l "$SIM_LOG"

if [ $? -ne 0 ]; then

    echo ""
    echo "SIMULATION FAILED"
    echo "Check: $SIM_LOG"

    exit 1
fi

echo ""
echo "SIMULATION COMPLETED"

#------------------------------------------------------------
# Display Results
#------------------------------------------------------------

echo ""
echo "========== RESULTS =========="
echo "TEST : $TEST"
echo "LOG  : $SIM_LOG"

if [ $WAVES -eq 1 ]; then

    if [ -f "$FSDB_FILE" ]; then

        echo "FSDB : $FSDB_FILE"
        ls -lh "$FSDB_FILE"

    else

        echo "WARNING: FSDB file not found: $FSDB_FILE"

    fi

fi

#------------------------------------------------------------
# Coverage Report
#------------------------------------------------------------

if [ $COV -eq 1 ]; then

    echo ""
    echo "========== COVERAGE REPORT =========="

    urg \
      -dir "$COV_DIR" \
      -report "$COV_REPORT"

    if [ $? -ne 0 ]; then

        echo ""
        echo "URG COVERAGE REPORT FAILED"

        exit 1

    fi

    echo ""
    echo "Coverage report:"
    echo "$COV_REPORT/dashboard.html"

fi

#------------------------------------------------------------
# Open Verdi only when +WAVES is requested
#------------------------------------------------------------

if [ "$WAVE_OPT" = "+WAVES" ] && [ -f "$FSDB_FILE" ]; then

    echo ""
    echo "========== OPENING VERDI =========="

    bsub -q normal \
      -W 10000 \
      -M 20000000 \
      -R "select[rhe7 && os64] rusage[mem=64000000]" \
      -Jd "${TEST}-verdi" \
      -oo "logs/${TEST}_verdi.log" \
      verdi \
        -ssf "$FSDB_FILE" \
        -ssv \
        -ssy \
        -ssz \
        -nologo \
        -sv \
        -f sim/top.vc \
        -top tb_top &

fi

exit 0

