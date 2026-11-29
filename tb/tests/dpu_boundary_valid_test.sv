//============================================================
// File Name   : dpu_boundary_valid_test.sv
// Description : Valid boundary transfer test
//
// Test:
//   SRC_ADDR = 248
//   DST_ADDR = 0
//   LENGTH   = 8
//
// Source range:
//   248..255
//
// Expected:
// - Transfer is valid
// - Exactly 8 words copied
// - No ERROR
// - DONE + IRQ asserted
// - IRQ_CLEAR returns controller to IDLE
//============================================================

class dpu_boundary_valid_test extends dpu_base_test;

    `uvm_component_utils(dpu_boundary_valid_test)

    function new(
        string name = "dpu_boundary_valid_test",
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
            "DPU_BOUNDARY_TEST",
            "Starting valid boundary transfer test",
            UVM_LOW
        )


        //----------------------------------------------------
        // Initialize source SRAM locations 248..255
        //----------------------------------------------------
        for (int i = 0; i < 8; i++) begin

            path = $sformatf(
                "tb_top.dut.u_sram_model.mem[%0d]",
                248 + i
            );

            data = 32'hBEEF_0000 + i;

            if (!uvm_hdl_deposit(path, data)) begin

                `uvm_fatal(
                    "DPU_BOUNDARY_TEST",
                    $sformatf(
                        "Unable to initialize %s",
                        path
                    )
                )

            end

        end


        //----------------------------------------------------
        // Create transfer
        //----------------------------------------------------
        transfer_seq =
            dpu_transfer_seq::type_id::create(
                "transfer_seq"
            );

        transfer_seq.src_addr = 8'd248;
        transfer_seq.dst_addr = 8'd0;
        transfer_seq.length   = 16'd8;


        //----------------------------------------------------
        // Start transfer
        //----------------------------------------------------
        `uvm_info(
            "DPU_BOUNDARY_TEST",
            "Programming SRC=248 DST=0 LENGTH=8",
            UVM_LOW
        )

        transfer_seq.start(
            env.apb.sqr
        );


        //----------------------------------------------------
        // Wait for completion IRQ
        //----------------------------------------------------
        @(posedge vif.irq);

        `uvm_info(
            "DPU_BOUNDARY_TEST",
            "Completion IRQ received",
            UVM_LOW
        )


        //----------------------------------------------------
        // Allow scoreboard to check destination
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


        repeat (3)
            @(posedge vif.pclk);


        `uvm_info(
            "DPU_BOUNDARY_TEST",
            "Valid boundary transfer test completed",
            UVM_LOW
        )

        phase.drop_objection(this);

    endtask

endclass
