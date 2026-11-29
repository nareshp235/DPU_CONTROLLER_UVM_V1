//============================================================
// File Name   : dpu_reset_during_transfer_test.sv
// Description : Verify reset while DPU transfer is active.
//
// Test Flow:
// - Start a valid multi-word transfer.
// - Confirm BUSY through APB STATUS register.
// - Allow some SRAM transfer activity.
// - Assert reset while transfer is active.
// - Verify IRQ clears during reset.
// - Release reset.
// - Verify STATUS returns to IDLE through APB.
// - Verify IRQ_STATUS is cleared.
//
// Expected:
// - Active transfer is aborted by reset.
// - No completion IRQ remains asserted.
// - BUSY/DONE/ERROR are cleared.
// - Controller returns cleanly to IDLE.
//============================================================

class dpu_reset_during_transfer_test extends dpu_base_test;

    `uvm_component_utils(dpu_reset_during_transfer_test)


    //========================================================
    // Constructor
    //========================================================
    function new(
        string name = "dpu_reset_during_transfer_test",
        uvm_component parent = null
    );

        super.new(name, parent);

    endfunction


    //========================================================
    // Run Phase
    //========================================================
    task run_phase(uvm_phase phase);

        dpu_transfer_seq transfer_seq;
        apb_read_seq     status_seq;

        uvm_hdl_data_t   data;
        string           path;

        bit [31:0]       status;
        bit [31:0]       irq_status;

        bit              busy_seen;


        //----------------------------------------------------
        // Keep run phase alive
        //----------------------------------------------------
        phase.raise_objection(this);


        //====================================================
        // 1. Wait for initial reset release
        //====================================================
        wait_for_reset_release();

        `uvm_info(
            "DPU_RESET_ACTIVE_TEST",
            "Starting reset-during-transfer test",
            UVM_LOW
        )


        //====================================================
        // 2. Initialize source SRAM
        //
        // Source:
        // mem[0..15] = CAFE1000 ... CAFE100F
        //====================================================
        for (int i = 0; i < 16; i++) begin

            path = $sformatf(
                "tb_top.dut.u_sram_model.mem[%0d]",
                i
            );

            data = 32'hCAFE_1000 + i;

            if (!uvm_hdl_deposit(path, data)) begin

                `uvm_fatal(
                    "DPU_RESET_ACTIVE_TEST",
                    $sformatf(
                        "Unable to initialize %s",
                        path
                    )
                )

            end

        end


        //====================================================
        // 3. Create long transfer
        //
        // SRC    = 0
        // DST    = 64
        // LENGTH = 16
        //
        // A longer transfer gives enough time to inject reset
        // while the controller is actively READ/WRITE.
        //====================================================
        transfer_seq =
            dpu_transfer_seq::type_id::create(
                "transfer_seq"
            );

        transfer_seq.src_addr = 8'd0;
        transfer_seq.dst_addr = 8'd64;
        transfer_seq.length   = 16'd16;


        `uvm_info(
            "DPU_RESET_ACTIVE_TEST",
            "Starting transfer: SRC=0 DST=64 LENGTH=16",
            UVM_LOW
        )

        transfer_seq.start(
            env.apb.sqr
        );


        //====================================================
        // 4. Confirm BUSY through software-visible STATUS
        //
        // STATUS[0] = BUSY
        //
        // Do not access internal RTL hierarchy directly.
        // Poll through APB exactly as software would.
        //====================================================
        busy_seen = 1'b0;

        for (int poll = 0; poll < 5; poll++) begin

            status_seq =
                apb_read_seq::type_id::create(
                    $sformatf(
                        "busy_poll_%0d",
                        poll
                    )
                );

            status_seq.addr = `STATUS_REG_ADDR;

            status_seq.start(
                env.apb.sqr
            );

            status = status_seq.rdata;

            `uvm_info(
                "DPU_RESET_ACTIVE_TEST",
                $sformatf(
                    "STATUS while polling = 0x%08h",
                    status
                ),
                UVM_MEDIUM
            )

            if (status[0] == 1'b1) begin

                busy_seen = 1'b1;
                break;

            end

        end


        if (!busy_seen) begin

            `uvm_fatal(
                "DPU_RESET_ACTIVE_TEST",
                "BUSY was not observed before reset injection"
            )

        end


        `uvm_info(
            "DPU_RESET_ACTIVE_TEST",
            "BUSY observed - transfer is active",
            UVM_LOW
        )


        //====================================================
        // 5. Allow several transfer clocks
        //====================================================
        repeat (6)
            @(posedge vif.pclk);


        //====================================================
        // 6. Assert reset while transfer is active
        //====================================================
        `uvm_info(
            "DPU_RESET_ACTIVE_TEST",
            "Asserting reset during active transfer",
            UVM_LOW
        )

        vif.preset_n = 1'b0;


        //====================================================
        // 7. Hold reset for three clocks
        //====================================================
        repeat (3)
            @(posedge vif.pclk);


        //====================================================
        // 8. Verify IRQ cleared by reset
        //
        // IRQ is an architectural output and is available
        // directly through the virtual interface.
        //====================================================
        if (vif.irq !== 1'b0) begin

            `uvm_error(
                "DPU_RESET_ACTIVE_TEST",
                "IRQ did not clear during reset"
            )

        end
        else begin

            `uvm_info(
                "DPU_RESET_ACTIVE_TEST",
                "IRQ cleared during reset",
                UVM_LOW
            )

        end


        //====================================================
        // 9. Release reset
        //====================================================
        vif.preset_n = 1'b1;

        `uvm_info(
            "DPU_RESET_ACTIVE_TEST",
            "Reset released",
            UVM_LOW
        )

        //----------------------------------------------------
        // Give DUT a couple of clean clocks after reset
        //----------------------------------------------------
        repeat (2)
            @(posedge vif.pclk);


        //====================================================
        // 10. Read STATUS after reset
        //
        // Expected:
        // STATUS[0] BUSY  = 0
        // STATUS[1] DONE  = 0
        // STATUS[2] ERROR = 0
        //====================================================
        status_seq =
            apb_read_seq::type_id::create(
                "status_after_reset"
            );

        status_seq.addr = `STATUS_REG_ADDR;

        status_seq.start(
            env.apb.sqr
        );

        status = status_seq.rdata;


        `uvm_info(
            "DPU_RESET_ACTIVE_TEST",
            $sformatf(
                "STATUS after reset = 0x%08h",
                status
            ),
            UVM_LOW
        )


        if (status[2:0] !== 3'b000) begin

            `uvm_error(
                "DPU_RESET_ACTIVE_TEST",
                $sformatf(
                    "STATUS after reset incorrect: BUSY=%0b DONE=%0b ERROR=%0b",
                    status[0],
                    status[1],
                    status[2]
                )
            )

        end


        //====================================================
        // 11. Read IRQ_STATUS after reset
        //
        // Expected:
        // IRQ_STATUS[0] = 0
        //====================================================
        status_seq =
            apb_read_seq::type_id::create(
                "irq_status_after_reset"
            );

        status_seq.addr = `IRQ_STATUS_REG_ADDR;

        status_seq.start(
            env.apb.sqr
        );

        irq_status = status_seq.rdata;


        `uvm_info(
            "DPU_RESET_ACTIVE_TEST",
            $sformatf(
                "IRQ_STATUS after reset = 0x%08h",
                irq_status
            ),
            UVM_LOW
        )


        if (irq_status[0] !== 1'b0) begin

            `uvm_error(
                "DPU_RESET_ACTIVE_TEST",
                "IRQ_STATUS was not cleared by reset"
            )

        end


        //====================================================
        // 12. Test complete
        //====================================================
        repeat (2)
            @(posedge vif.pclk);


        `uvm_info(
            "DPU_RESET_ACTIVE_TEST",
            "Reset-during-transfer test completed",
            UVM_LOW
        )


        phase.drop_objection(this);

    endtask

endclass
