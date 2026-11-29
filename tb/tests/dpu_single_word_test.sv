//============================================================
// File Name   : dpu_single_word_test.sv
// Description : Minimum valid DPU transfer test
//
// Test:
//   SRC_ADDR = 5
//   DST_ADDR = 20
//   LENGTH   = 1
//
// Expected:
// - Exactly one word copied
// - READ -> WRITE -> DONE
// - One SRAM write
// - done = 1
// - irq  = 1
// - IRQ_CLEAR returns controller to IDLE
//============================================================

class dpu_single_word_test extends dpu_base_test;

    `uvm_component_utils(dpu_single_word_test)

    function new(
        string name = "dpu_single_word_test",
        uvm_component parent = null
    );
        super.new(name, parent);
    endfunction


    task run_phase(uvm_phase phase);

        dpu_transfer_seq transfer_seq;
        apb_write_seq    irq_clear_seq;

        uvm_hdl_data_t data;
        string         path;

        phase.raise_objection(this);


        //----------------------------------------------------
        // Wait for reset
        //----------------------------------------------------
        wait_for_reset_release();

        `uvm_info(
            "DPU_SINGLE_WORD_TEST",
            "Starting single-word transfer test",
            UVM_LOW
        )


        //----------------------------------------------------
        // Initialize source SRAM
        //
        // mem[5] = 0x12345678
        //----------------------------------------------------
        path = "tb_top.dut.u_sram_model.mem[5]";
        data = 32'h1234_5678;

        if (!uvm_hdl_deposit(path, data)) begin

            `uvm_fatal(
                "DPU_SINGLE_WORD_TEST",
                "Unable to initialize source SRAM location"
            )

        end


        //----------------------------------------------------
        // Create transfer sequence
        //----------------------------------------------------
        transfer_seq =
            dpu_transfer_seq::type_id::create(
                "transfer_seq"
            );

        transfer_seq.src_addr = 8'd5;
        transfer_seq.dst_addr = 8'd20;
        transfer_seq.length   = 16'd1;


        //----------------------------------------------------
        // Start DPU transfer
        //----------------------------------------------------
        `uvm_info(
            "DPU_SINGLE_WORD_TEST",
            "Programming SRC=5 DST=20 LENGTH=1",
            UVM_LOW
        )

        transfer_seq.start(
            env.apb.sqr
        );


        //----------------------------------------------------
        // Wait for completion IRQ
        //----------------------------------------------------
        `uvm_info(
            "DPU_SINGLE_WORD_TEST",
            "Waiting for IRQ...",
            UVM_LOW
        )

        @(posedge vif.irq);

        `uvm_info(
            "DPU_SINGLE_WORD_TEST",
            "IRQ received",
            UVM_LOW
        )


        //----------------------------------------------------
        // Allow scoreboard to process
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

        irq_clear_seq.start(
            env.apb.sqr
        );


        //----------------------------------------------------
        // Let controller return to IDLE
        //----------------------------------------------------
        repeat (3)
            @(posedge vif.pclk);


        `uvm_info(
            "DPU_SINGLE_WORD_TEST",
            "Single-word transfer test completed",
            UVM_LOW
        )

        phase.drop_objection(this);

    endtask

endclass
