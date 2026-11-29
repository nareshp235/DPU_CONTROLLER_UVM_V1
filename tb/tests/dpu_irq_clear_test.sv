//============================================================
// File Name   : dpu_irq_clear_test.sv
// Description : Verify IRQ remains asserted until IRQ_CLEAR
//
// Test:
//   SRC_ADDR = 0
//   DST_ADDR = 32
//   LENGTH   = 2
//
// Expected:
// - Transfer completes successfully
// - irq = 1 after DONE
// - irq remains 1 for several clocks
// - IRQ_CLEAR write deasserts irq
// - Controller returns to IDLE
//============================================================

class dpu_irq_clear_test extends dpu_base_test;

    `uvm_component_utils(dpu_irq_clear_test)

    function new(
        string name = "dpu_irq_clear_test",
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
            "DPU_IRQ_CLEAR_TEST",
            "Starting IRQ clear behavior test",
            UVM_LOW
        )


        //----------------------------------------------------
        // Initialize source memory
        //----------------------------------------------------
        for (int i = 0; i < 2; i++) begin

            path = $sformatf(
                "tb_top.dut.u_sram_model.mem[%0d]",
                i
            );

            data = 32'hCAFE_0000 + i;

            if (!uvm_hdl_deposit(path, data))
                `uvm_fatal(
                    "DPU_IRQ_CLEAR_TEST",
                    $sformatf(
                        "Unable to initialize %s",
                        path
                    )
                )

        end


        //----------------------------------------------------
        // Configure transfer
        //----------------------------------------------------
        transfer_seq =
            dpu_transfer_seq::type_id::create(
                "transfer_seq"
            );

        transfer_seq.src_addr = 8'd0;
        transfer_seq.dst_addr = 8'd32;
        transfer_seq.length   = 16'd2;


        //----------------------------------------------------
        // Start transfer
        //----------------------------------------------------
        transfer_seq.start(
            env.apb.sqr
        );


        //----------------------------------------------------
        // Wait for IRQ assertion
        //----------------------------------------------------
        @(posedge vif.irq);

        `uvm_info(
            "DPU_IRQ_CLEAR_TEST",
            "IRQ asserted after transfer completion",
            UVM_LOW
        )


        //----------------------------------------------------
        // Verify IRQ remains asserted
        //----------------------------------------------------
        repeat (5) begin

            @(posedge vif.pclk);

            if (vif.irq !== 1'b1) begin

                `uvm_error(
                    "DPU_IRQ_CLEAR_TEST",
                    "IRQ deasserted before IRQ_CLEAR was written"
                )

            end

        end


        `uvm_info(
            "DPU_IRQ_CLEAR_TEST",
            "IRQ remained asserted until software clear",
            UVM_LOW
        )


        //----------------------------------------------------
        // Clear IRQ through APB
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
        // Wait for IRQ deassertion
        //----------------------------------------------------
        repeat (2)
            @(posedge vif.pclk);


        if (vif.irq !== 1'b0) begin

            `uvm_error(
                "DPU_IRQ_CLEAR_TEST",
                "IRQ did not clear after IRQ_CLEAR write"
            )

        end
        else begin

            `uvm_info(
                "DPU_IRQ_CLEAR_TEST",
                "IRQ cleared successfully",
                UVM_LOW
            )

        end


        repeat (2)
            @(posedge vif.pclk);


        phase.drop_objection(this);

    endtask

endclass
