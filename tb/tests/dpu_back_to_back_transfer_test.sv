//==================================================================
// File Name   : dpu_back_to_back_transfer_test.sv
// Description : Verify two consecutive valid DPU transfers -->
//
// This test verifies that after one transfer completes and software
// clears the IRQ, the DPU can be reprogrammed and successfully
// execute a second transfer without reset.
//
// This proves the DPU can be reused cleanly for consecutive operations
// without requiring a reset between transfers.
//
// Test Flow:
// 1. Wait for reset
// 2. Initialize two source regions
// 3. Run transfer #1
// 4. Wait for IRQ
// 5. Clear IRQ
// 6. Reprogram DPU
// 7. Run transfer #2
// 8. Wait for IRQ
// 9. Clear IRQ
//
// Expected:
// - Both transfers complete correctly
// - DPU returns to IDLE after first IRQ_CLEAR
// - Second transfer starts without reset
//===================================================================

class dpu_back_to_back_transfer_test extends dpu_base_test;

    `uvm_component_utils(dpu_back_to_back_transfer_test)

    function new(
        string name = "dpu_back_to_back_transfer_test",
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
            "DPU_B2B_TEST",
            "Starting back-to-back transfer test",
            UVM_LOW
        )


        //====================================================
        // Initialize source region for transfer #1
        // mem[0..3]
        //====================================================
        for (int i = 0; i < 4; i++) begin

            path = $sformatf(
                "tb_top.dut.u_sram_model.mem[%0d]",
                i
            );

            data = 32'hAAAA_0000 + i;

            if (!uvm_hdl_deposit(path, data))
                `uvm_fatal(
                    "DPU_B2B_TEST",
                    $sformatf(
                        "Unable to initialize %s",
                        path
                    )
                )

        end


        //====================================================
        // Initialize source region for transfer #2
        // mem[32..35]
        //====================================================
        for (int i = 0; i < 4; i++) begin

            path = $sformatf(
                "tb_top.dut.u_sram_model.mem[%0d]",
                32 + i
            );

            data = 32'hBBBB_0000 + i;

            if (!uvm_hdl_deposit(path, data))
                `uvm_fatal(
                    "DPU_B2B_TEST",
                    $sformatf(
                        "Unable to initialize %s",
                        path
                    )
                )

        end


        //====================================================
        // TRANSFER #1
        //
        // SRC = 0
        // DST = 16
        // LEN = 4
        //====================================================
        transfer_seq =
            dpu_transfer_seq::type_id::create(
                "transfer_seq_1"
            );

        transfer_seq.src_addr = 8'd0;
        transfer_seq.dst_addr = 8'd16;
        transfer_seq.length   = 16'd4;

        `uvm_info(
            "DPU_B2B_TEST",
            "Starting transfer #1: SRC=0 DST=16 LENGTH=4",
            UVM_LOW
        )

        transfer_seq.start(
            env.apb.sqr
        );


        //----------------------------------------------------
        // Wait for transfer #1 completion
        //----------------------------------------------------
        @(posedge vif.irq);

        `uvm_info(
            "DPU_B2B_TEST",
            "Transfer #1 completed",
            UVM_LOW
        )

        repeat (2)
            @(posedge vif.pclk);


        //----------------------------------------------------
        // Clear IRQ after transfer #1
        //----------------------------------------------------
        irq_clear_seq =
            apb_write_seq::type_id::create(
                "irq_clear_seq_1"
            );

        irq_clear_seq.addr = `IRQ_CLEAR_REG_ADDR;
        irq_clear_seq.data = 32'h0000_0001;

        irq_clear_seq.start(
            env.apb.sqr
        );

        //----------------------------------------------------
        // Wait until IRQ is cleared
        //----------------------------------------------------
        wait (vif.irq == 1'b0);

        repeat (2)
            @(posedge vif.pclk);


        //====================================================
        // TRANSFER #2
        //
        // SRC = 32
        // DST = 64
        // LEN = 4
        //====================================================
        transfer_seq =
            dpu_transfer_seq::type_id::create(
                "transfer_seq_2"
            );

        transfer_seq.src_addr = 8'd32;
        transfer_seq.dst_addr = 8'd64;
        transfer_seq.length   = 16'd4;

        `uvm_info(
            "DPU_B2B_TEST",
            "Starting transfer #2: SRC=32 DST=64 LENGTH=4",
            UVM_LOW
        )

        transfer_seq.start(
            env.apb.sqr
        );


        //----------------------------------------------------
        // Wait for transfer #2 completion
        //----------------------------------------------------
        @(posedge vif.irq);

        `uvm_info(
            "DPU_B2B_TEST",
            "Transfer #2 completed",
            UVM_LOW
        )

        repeat (2)
            @(posedge vif.pclk);


        //----------------------------------------------------
        // Clear IRQ after transfer #2
        //----------------------------------------------------
        irq_clear_seq =
            apb_write_seq::type_id::create(
                "irq_clear_seq_2"
            );

        irq_clear_seq.addr = `IRQ_CLEAR_REG_ADDR;
        irq_clear_seq.data = 32'h0000_0001;

        irq_clear_seq.start(
            env.apb.sqr
        );

        wait (vif.irq == 1'b0);

        repeat (3)
            @(posedge vif.pclk);


        `uvm_info(
            "DPU_B2B_TEST",
            "Back-to-back transfer test completed",
            UVM_LOW
        )

        phase.drop_objection(this);

    endtask

endclass
