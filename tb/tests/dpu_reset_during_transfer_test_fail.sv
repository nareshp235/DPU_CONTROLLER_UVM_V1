//============================================================
// File Name   : dpu_reset_during_transfer_test.sv
// Description : Verify reset while DPU transfer is active.
//
// Test Flow:
// - Start a valid multi-word transfer.
// - Wait until DUT is busy.
// - Allow several SRAM transfers to occur.
// - Assert reset while transfer is active.
// - Verify controller returns to reset/IDLE state.
// - Verify BUSY/DONE/ERROR/IRQ are cleared.
// - Release reset and verify DUT is ready again.
//
// Expected:
// - Active transfer is aborted.
// - No completion IRQ is generated for aborted transfer.
// - Controller returns cleanly to IDLE.
//============================================================

class dpu_reset_during_transfer_test extends dpu_base_test;

    `uvm_component_utils(dpu_reset_during_transfer_test)

    function new(
        string name = "dpu_reset_during_transfer_test",
        uvm_component parent = null
    );
        super.new(name, parent);
    endfunction


    task run_phase(uvm_phase phase);

        dpu_transfer_seq transfer_seq;
        apb_read_seq     status_seq;

        uvm_hdl_data_t data;
        string path;

        phase.raise_objection(this);

        //----------------------------------------------------
        // Initial reset must already be complete
        //----------------------------------------------------
        wait_for_reset_release();

        `uvm_info(
            "DPU_RESET_ACTIVE_TEST",
            "Starting reset-during-transfer test",
            UVM_LOW
        )


        //----------------------------------------------------
        // Initialize source SRAM
        //----------------------------------------------------
        for (int i = 0; i < 16; i++) begin

            path = $sformatf(
                "tb_top.dut.u_sram_model.mem[%0d]",
                i
            );

            data = 32'hCAFE_1000 + i;

            if (!uvm_hdl_deposit(path, data))
                `uvm_fatal(
                    "DPU_RESET_ACTIVE_TEST",
                    $sformatf(
                        "Unable to initialize %s",
                        path
                    )
                )

        end


        //----------------------------------------------------
        // Start long transfer
        //----------------------------------------------------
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


        //----------------------------------------------------
        // Wait until controller becomes busy
        //----------------------------------------------------
        wait (
            tb_top.dut.u_dpu_controller.busy == 1'b1
        );

        `uvm_info(
            "DPU_RESET_ACTIVE_TEST",
            "DPU is BUSY",
            UVM_LOW
        )


        //----------------------------------------------------
        // Allow a few READ/WRITE operations
        //----------------------------------------------------
        repeat (6)
            @(posedge vif.pclk);


        //----------------------------------------------------
        // Assert reset during active transfer
        //----------------------------------------------------
        `uvm_info(
            "DPU_RESET_ACTIVE_TEST",
            "Asserting reset during active transfer",
            UVM_LOW
        )

        vif.preset_n = 1'b0;


        //----------------------------------------------------
        // Hold reset
        //----------------------------------------------------
        repeat (3)
            @(posedge vif.pclk);


        //----------------------------------------------------
        // Check reset state
        //----------------------------------------------------
        if (tb_top.dut.u_dpu_controller.busy !== 1'b0)
            `uvm_error(
                "DPU_RESET_ACTIVE_TEST",
                "BUSY did not clear during reset"
            )

        if (tb_top.dut.u_dpu_controller.done !== 1'b0)
            `uvm_error(
                "DPU_RESET_ACTIVE_TEST",
                "DONE did not clear during reset"
            )

        if (tb_top.dut.u_dpu_controller.error !== 1'b0)
            `uvm_error(
                "DPU_RESET_ACTIVE_TEST",
                "ERROR did not clear during reset"
            )

        if (vif.irq !== 1'b0)
            `uvm_error(
                "DPU_RESET_ACTIVE_TEST",
                "IRQ did not clear during reset"
            )


        //----------------------------------------------------
        // Release reset
        //----------------------------------------------------
        vif.preset_n = 1'b1;

        `uvm_info(
            "DPU_RESET_ACTIVE_TEST",
            "Reset released",
            UVM_LOW
        )

        repeat (2)
            @(posedge vif.pclk);


        //----------------------------------------------------
        // Read STATUS through software-visible APB interface
        //----------------------------------------------------
        status_seq =
            apb_read_seq::type_id::create(
                "status_seq"
            );

        status_seq.addr = `STATUS_REG_ADDR;

        status_seq.start(
            env.apb.sqr
        );


        //----------------------------------------------------
        // Expected IDLE status
        //----------------------------------------------------
        if (status_seq.rdata[2:0] !== 3'b000) begin

            `uvm_error(
                "DPU_RESET_ACTIVE_TEST",
                $sformatf(
                    "STATUS after reset incorrect: 0x%08h",
                    status_seq.rdata
                )
            )

        end


        `uvm_info(
            "DPU_RESET_ACTIVE_TEST",
            "Reset-during-transfer test completed",
            UVM_LOW
        )

        phase.drop_objection(this);

    endtask

endclass
