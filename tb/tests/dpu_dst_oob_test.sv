//============================================================
// File Name   : dpu_dst_oob_test.sv
// Description : Destination-address out-of-bounds negative test
//
// Test:
//   SRC_ADDR = 16
//   DST_ADDR = 250
//   LENGTH   = 8
//
// Expected:
// - Destination range exceeds SRAM depth
// - IDLE -> ERROR
// - No SRAM write transfer
// - busy  = 0
// - done  = 0
// - error = 1
// - irq   = 1
// - IRQ_CLEAR returns controller to IDLE
//============================================================

class dpu_dst_oob_test extends dpu_base_test;

    `uvm_component_utils(dpu_dst_oob_test)

    function new(
        string name = "dpu_dst_oob_test",
        uvm_component parent = null
    );
        super.new(name, parent);
    endfunction


    task run_phase(uvm_phase phase);

        dpu_transfer_seq transfer_seq;
        apb_write_seq    irq_clear_seq;

        phase.raise_objection(this);

        //----------------------------------------------------
        // Wait for reset
        //----------------------------------------------------
        wait_for_reset_release();

        `uvm_info(
            "DPU_DST_OOB_TEST",
            "Starting destination out-of-bounds test",
            UVM_LOW
        )


        //----------------------------------------------------
        // Create invalid transfer
        //----------------------------------------------------
        transfer_seq =
            dpu_transfer_seq::type_id::create(
                "transfer_seq"
            );

        transfer_seq.src_addr = 8'd16;
        transfer_seq.dst_addr = 8'd250;
        transfer_seq.length   = 16'd8;


        //----------------------------------------------------
        // Program DUT and START
        //----------------------------------------------------
        `uvm_info(
            "DPU_DST_OOB_TEST",
            "Programming SRC=16 DST=250 LENGTH=8",
            UVM_LOW
        )

        transfer_seq.start(
            env.apb.sqr
        );


        //----------------------------------------------------
        // Wait for expected error IRQ
        //----------------------------------------------------
        `uvm_info(
            "DPU_DST_OOB_TEST",
            "Waiting for error IRQ...",
            UVM_LOW
        )

        @(posedge vif.irq);

        `uvm_info(
            "DPU_DST_OOB_TEST",
            "Error IRQ received",
            UVM_LOW
        )


        //----------------------------------------------------
        // Allow IRQ monitor / scoreboard to process
        //----------------------------------------------------
        repeat (2)
            @(posedge vif.pclk);


        //----------------------------------------------------
        // Clear IRQ
        //----------------------------------------------------
        irq_clear_seq =
            apb_write_seq::type_id::create(
                "irq_clear_seq"
            );

        irq_clear_seq.addr = `IRQ_CLEAR_REG_ADDR;
        irq_clear_seq.data = 32'h0000_0001;

        `uvm_info(
            "DPU_DST_OOB_TEST",
            "Clearing error IRQ",
            UVM_LOW
        )

        irq_clear_seq.start(
            env.apb.sqr
        );


        //----------------------------------------------------
        // Let DUT return to IDLE
        //----------------------------------------------------
        repeat (3)
            @(posedge vif.pclk);


        `uvm_info(
            "DPU_DST_OOB_TEST",
            "Destination out-of-bounds test completed",
            UVM_LOW
        )

        phase.drop_objection(this);

    endtask

endclass
