//============================================================
// File Name   : dpu_overlap_test.sv
// Description : Verify overlapping source/destination transfer.
//
// Test:
//   SRC_ADDR = 0
//   DST_ADDR = 2
//   LENGTH   = 4
//
// Purpose:
// - Exercises forward-copy behavior with overlapping regions.
// - Verifies scoreboard sequential reference modelling.
//============================================================

class dpu_overlap_test extends dpu_base_test;

    `uvm_component_utils(dpu_overlap_test)

    function new(
        string name = "dpu_overlap_test",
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
            "DPU_OVERLAP_TEST",
            "Starting overlapping-region transfer test",
            UVM_LOW
        )


        //----------------------------------------------------
        // Initialize source SRAM
        //----------------------------------------------------
        for (int i = 0; i < 4; i++) begin

            path = $sformatf(
                "tb_top.dut.u_sram_model.mem[%0d]",
                i
            );

            data = 32'h1111_0000 + i;

            if (!uvm_hdl_deposit(path, data))
                `uvm_fatal(
                    "DPU_OVERLAP_TEST",
                    $sformatf(
                        "Unable to initialize %s",
                        path
                    )
                )

        end


        //----------------------------------------------------
        // Create overlapping transfer
        //
        // Source      : 0..3
        // Destination : 2..5
        //----------------------------------------------------
        transfer_seq =
            dpu_transfer_seq::type_id::create(
                "transfer_seq"
            );

        transfer_seq.src_addr = 8'd0;
        transfer_seq.dst_addr = 8'd2;
        transfer_seq.length   = 16'd4;


        `uvm_info(
            "DPU_OVERLAP_TEST",
            "Programming SRC=0 DST=2 LENGTH=4",
            UVM_LOW
        )

        transfer_seq.start(
            env.apb.sqr
        );


        //----------------------------------------------------
        // Wait for transfer completion
        //----------------------------------------------------
        @(posedge vif.irq);

        `uvm_info(
            "DPU_OVERLAP_TEST",
            "Completion IRQ received",
            UVM_LOW
        )


        //----------------------------------------------------
        // Allow scoreboard to complete comparison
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

        wait (vif.irq == 1'b0);

        repeat (3)
            @(posedge vif.pclk);


        `uvm_info(
            "DPU_OVERLAP_TEST",
            "Overlapping-region transfer test completed",
            UVM_LOW
        )

        phase.drop_objection(this);

    endtask

endclass
