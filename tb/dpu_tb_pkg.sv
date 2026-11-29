package dpu_tb_pkg;

    import uvm_pkg::*;
    `include "uvm_macros.svh"

    `include "dpu_defines.svh"

    `include "apb_txn.sv"
    `include "apb_sequencer.sv"
    `include "apb_driver.sv"
    `include "apb_monitor.sv"
    `include "apb_agent.sv"

    `include "irq_monitor.sv"
    `include "dpu_scoreboard.sv"
    `include "dpu_coverage.sv"
    `include "dpu_env.sv"

    `include "sequences/apb_write_seq.sv"
    `include "sequences/dpu_transfer_seq.sv"

    `include "sequences/apb_read_seq.sv"

    `include "tests/dpu_base_test.sv"
    `include "tests/apb_write_test.sv"
    `include "tests/dpu_basic_transfer_test.sv"
    `include "tests/dpu_zero_length_test.sv"
    `include "tests/dpu_src_oob_test.sv"
    `include "tests/dpu_dst_oob_test.sv"
    `include "tests/dpu_single_word_test.sv"
    `include "tests/dpu_boundary_valid_test.sv"
    `include "tests/dpu_irq_clear_test.sv"

    `include "tests/apb_readback_test.sv"
    `include "tests/dpu_status_test.sv"
    `include "tests/dpu_back_to_back_transfer_test.sv"
    `include "tests/dpu_start_while_busy_test.sv"
    `include "tests/dpu_reset_during_transfer_test.sv"
    `include "tests/dpu_overlap_test.sv"
    `include "tests/dpu_random_transfer_test.sv"

endpackage
