//============================================================
// File Name   : dpu_start_while_busy_test.sv
// Description : Verify duplicate START while DPU is busy.
//
// Test Flow:
// - Start a valid transfer.
// - Confirm BUSY = 1.
// - Issue another START while transfer is active.
// - Verify second START is ignored.
// - Verify original transfer completes normally.
// - Clear completion IRQ.
//
// Expected:
// - No transfer restart.
// - BUSY remains asserted.
// - No premature IRQ.
// - Original data transfer completes correctly.
//============================================================

class dpu_start_while_busy_test extends dpu_base_test;

    `uvm_component_utils(dpu_start_while_busy_test)

    function new(
        string name = "dpu_start_while_busy_test",
        uvm_component parent = null
    );
        super.new(name, parent);
    endfunction


    task run_phase(uvm_phase phase);

        dpu_transfer_seq transfer_seq;
        apb_write_seq    start_again_seq;
        apb_write_seq    irq_clear_seq;
        apb_read_seq     status_seq;

        uvm_hdl_data_t data;
        string         path;

        phase.raise_objection(this);

        //----------------------------------------------------
        // Wait for reset
        //----------------------------------------------------
        wait_for_reset_release();

        `uvm_info(
            "DPU_START_BUSY_TEST",
            "Starting START-while-BUSY test",
            UVM_LOW
        )


        //====================================================
        // Initialize source SRAM
        //
        // Use a longer transfer so BUSY remains asserted
        // long enough to inject another START.
        //====================================================
        for (int i = 0; i < 16; i++) begin

            path = $sformatf(
                "tb_top.dut.u_sram_model.mem[%0d]",
                i
            );

            data = 32'hDADA_0000 + i;

            if (!uvm_hdl_deposit(path, data))
                `uvm_fatal(
                    "DPU_START_BUSY_TEST",
                    $sformatf(
                        "Unable to initialize %s",
                        path
                    )
                )

        end


        //====================================================
        // Start original transfer
        //
        // SRC = 0
        // DST = 64
        // LEN = 16
        //====================================================
        transfer_seq =
            dpu_transfer_seq::type_id::create(
                "transfer_seq"
            );

        transfer_seq.src_addr = 8'd0;
        transfer_seq.dst_addr = 8'd64;
        transfer_seq.length   = 16'd16;

        transfer_seq.start(
            env.apb.sqr
        );


        //====================================================
        // Confirm DUT is BUSY using STATUS register
        //====================================================
        status_seq =
            apb_read_seq::type_id::create(
                "status_seq"
            );

        status_seq.addr = `STATUS_REG_ADDR;
        status_seq.start(env.apb.sqr);

        if (status_seq.rdata[0] !== 1'b1) begin

            `uvm_error(
                "DPU_START_BUSY_TEST",
                $sformatf(
                    "Expected BUSY=1, STATUS=0x%08h",
                    status_seq.rdata
                )
            )

        end


        //====================================================
        // Issue START again while transfer is active
        //====================================================
        `uvm_info(
            "DPU_START_BUSY_TEST",
            "DPU is BUSY - issuing second CTRL.START",
            UVM_LOW
        )

        start_again_seq =
            apb_write_seq::type_id::create(
                "start_again_seq"
            );

        start_again_seq.addr = `CTRL_REG_ADDR;
        start_again_seq.data = 32'h0000_0001;

        start_again_seq.start(
            env.apb.sqr
        );


        //====================================================
        // Transfer should still be active after duplicate START
        //====================================================
        status_seq =
            apb_read_seq::type_id::create(
                "status_after_second_start"
            );

        status_seq.addr = `STATUS_REG_ADDR;
        status_seq.start(env.apb.sqr);

        if (status_seq.rdata[0] !== 1'b1) begin

            `uvm_error(
                "DPU_START_BUSY_TEST",
                "DPU did not remain BUSY after second START"
            )

        end

        if (vif.irq !== 1'b0) begin

            `uvm_error(
                "DPU_START_BUSY_TEST",
                "IRQ asserted prematurely after second START"
            )

        end


        //====================================================
        // Wait for normal completion
        //====================================================
        `uvm_info(
            "DPU_START_BUSY_TEST",
            "Waiting for original transfer to complete",
            UVM_LOW
        )

        @(posedge vif.irq);

        `uvm_info(
            "DPU_START_BUSY_TEST",
            "Original transfer completed normally",
            UVM_LOW
        )


        //----------------------------------------------------
        // Allow IRQ monitor / scoreboard to check SRAM
        //----------------------------------------------------
        repeat (2)
            @(posedge vif.pclk);


        //====================================================
        // Clear IRQ
        //====================================================
        irq_clear_seq =
            apb_write_seq::type_id::create(
                "irq_clear_seq"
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
            "DPU_START_BUSY_TEST",
            "START-while-BUSY test completed",
            UVM_LOW
        )

        phase.drop_objection(this);

    endtask

endclass
