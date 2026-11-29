//============================================================
// File Name   : dpu_status_test.sv
// Description : Verify STATUS and IRQ_STATUS behavior
//
// Test Flow:
// 1. Wait for reset
// 2. Check IDLE status
// 3. Initialize source SRAM
// 4. Start a valid transfer
// 5. Check BUSY status during transfer
// 6. Wait for IRQ
// 7. Check DONE + IRQ_STATUS
// 8. Clear IRQ
// 9. Check return-to-IDLE status
// **********************************************************
// The main intent is to confirm these register values:
// IDLE:
// busy=0 done=0 error=0 irq_status=0
//
// ACTIVE TRANSFER:
// busy=1 done=0 error=0
//
// DONE:
// busy=0 done=1 error=0 irq_status=1
//
// AFTER IRQ_CLEAR:
// busy=0 done=0 error=0 irq_status=0
// ***********************************************************
//============================================================

class dpu_status_test extends dpu_base_test;

    `uvm_component_utils(dpu_status_test)

    function new(
        string name = "dpu_status_test",
        uvm_component parent = null
    );
        super.new(name, parent);
    endfunction


    task run_phase(uvm_phase phase);

        dpu_transfer_seq transfer_seq;
        apb_write_seq    irq_clear_seq;
        apb_read_seq     rd_seq;

        uvm_hdl_data_t data;
        string         path;

        bit [31:0] status;
        bit [31:0] irq_status;

        phase.raise_objection(this);


        //----------------------------------------------------
        // Wait for reset
        //----------------------------------------------------
        wait_for_reset_release();

        `uvm_info(
            "DPU_STATUS_TEST",
            "Starting DPU status-register test",
            UVM_LOW
        )


        //====================================================
        // 1. Check IDLE status
        //====================================================
        rd_seq = apb_read_seq::type_id::create("rd_idle_status");
        rd_seq.addr = `STATUS_REG_ADDR;
        rd_seq.start(env.apb.sqr);

        status = rd_seq.rdata;

        if (status[2:0] !== 3'b000)
            `uvm_error(
                "DPU_STATUS_TEST",
                $sformatf(
                    "IDLE STATUS incorrect: 0x%08h",
                    status
                )
            )

        rd_seq = apb_read_seq::type_id::create("rd_idle_irq_status");
        rd_seq.addr = `IRQ_STATUS_REG_ADDR;
        rd_seq.start(env.apb.sqr);

        irq_status = rd_seq.rdata;

        if (irq_status[0] !== 1'b0)
            `uvm_error(
                "DPU_STATUS_TEST",
                "IRQ_STATUS should be 0 in IDLE"
            )


        //====================================================
        // 2. Initialize source SRAM
        //====================================================
        for (int i = 0; i < 4; i++) begin

            path = $sformatf(
                "tb_top.dut.u_sram_model.mem[%0d]",
                i
            );

            data = 32'h1111_0000 + i;

            if (!uvm_hdl_deposit(path, data))
                `uvm_fatal(
                    "DPU_STATUS_TEST",
                    $sformatf(
                        "Unable to initialize %s",
                        path
                    )
                )

        end


        //====================================================
        // 3. Start valid transfer
        //====================================================
        transfer_seq =
            dpu_transfer_seq::type_id::create("transfer_seq");

        transfer_seq.src_addr = 8'd0;
        transfer_seq.dst_addr = 8'd32;
        transfer_seq.length   = 16'd4;

        transfer_seq.start(env.apb.sqr);


        //====================================================
        // 4. Check BUSY status during transfer
        //
        // Wait until hardware actually asserts busy.
        //====================================================
        wait (vif.irq == 1'b0);

        repeat (1)
            @(posedge vif.pclk);

        rd_seq = apb_read_seq::type_id::create("rd_busy_status");
        rd_seq.addr = `STATUS_REG_ADDR;
        rd_seq.start(env.apb.sqr);

        status = rd_seq.rdata;

        `uvm_info(
            "DPU_STATUS_TEST",
            $sformatf(
                "BUSY STATUS read = 0x%08h",
                status
            ),
            UVM_LOW
        )

        if (status[0] !== 1'b1)
            `uvm_error(
                "DPU_STATUS_TEST",
                "BUSY bit was not asserted during transfer"
            )

        if (status[1] !== 1'b0)
            `uvm_error(
                "DPU_STATUS_TEST",
                "DONE bit asserted while transfer still active"
            )

        if (status[2] !== 1'b0)
            `uvm_error(
                "DPU_STATUS_TEST",
                "ERROR bit asserted during valid transfer"
            )


        //====================================================
        // 5. Wait for completion IRQ
        //====================================================
        @(posedge vif.irq);

        `uvm_info(
            "DPU_STATUS_TEST",
            "Completion IRQ received",
            UVM_LOW
        )

        repeat (1)
            @(posedge vif.pclk);


        //====================================================
        // 6. Check DONE status
        //====================================================
        rd_seq = apb_read_seq::type_id::create("rd_done_status");
        rd_seq.addr = `STATUS_REG_ADDR;
        rd_seq.start(env.apb.sqr);

        status = rd_seq.rdata;

        if (status[0] !== 1'b0)
            `uvm_error(
                "DPU_STATUS_TEST",
                "BUSY bit should be 0 after completion"
            )

        if (status[1] !== 1'b1)
            `uvm_error(
                "DPU_STATUS_TEST",
                "DONE bit should be 1 after completion"
            )

        if (status[2] !== 1'b0)
            `uvm_error(
                "DPU_STATUS_TEST",
                "ERROR bit should remain 0 after valid transfer"
            )


        //====================================================
        // 7. Check IRQ_STATUS
        //====================================================
        rd_seq = apb_read_seq::type_id::create("rd_irq_status");
        rd_seq.addr = `IRQ_STATUS_REG_ADDR;
        rd_seq.start(env.apb.sqr);

        irq_status = rd_seq.rdata;

        if (irq_status[0] !== 1'b1)
            `uvm_error(
                "DPU_STATUS_TEST",
                "IRQ_STATUS should be 1 after completion"
            )


        //====================================================
        // 8. Clear IRQ
        //====================================================
        irq_clear_seq =
            apb_write_seq::type_id::create("irq_clear_seq");

        irq_clear_seq.addr = `IRQ_CLEAR_REG_ADDR;
        irq_clear_seq.data = 32'h0000_0001;

        irq_clear_seq.start(env.apb.sqr);

        repeat (2)
            @(posedge vif.pclk);


        //====================================================
        // 9. Check return to IDLE
        //====================================================
        rd_seq = apb_read_seq::type_id::create("rd_final_status");
        rd_seq.addr = `STATUS_REG_ADDR;
        rd_seq.start(env.apb.sqr);

        status = rd_seq.rdata;

        if (status[2:0] !== 3'b000)
            `uvm_error(
                "DPU_STATUS_TEST",
                $sformatf(
                    "Final STATUS incorrect: 0x%08h",
                    status
                )
            )


        rd_seq = apb_read_seq::type_id::create("rd_final_irq_status");
        rd_seq.addr = `IRQ_STATUS_REG_ADDR;
        rd_seq.start(env.apb.sqr);

        irq_status = rd_seq.rdata;

        if (irq_status[0] !== 1'b0)
            `uvm_error(
                "DPU_STATUS_TEST",
                "IRQ_STATUS should be 0 after IRQ_CLEAR"
            )


        `uvm_info(
            "DPU_STATUS_TEST",
            "DPU status-register test completed",
            UVM_LOW
        )

        phase.drop_objection(this);

    endtask

endclass
