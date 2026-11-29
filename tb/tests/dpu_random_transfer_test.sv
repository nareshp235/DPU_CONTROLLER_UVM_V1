//============================================================
// File Name   : dpu_random_transfer_test.sv
// Description : Constrained-random valid DPU transfer test.
//
// Purpose:
// - Generates multiple legal SRC/DST/LENGTH combinations.
// - Initializes source SRAM with random data.
// - Runs each DPU transfer.
// - Uses the scoreboard reference model for data checking.
// - Clears IRQ before starting the next transfer.
//
// Constraints:
// - LENGTH > 0
// - SRC_ADDR + LENGTH <= SRAM_DEPTH
// - DST_ADDR + LENGTH <= SRAM_DEPTH
//============================================================

class dpu_random_transfer_test extends dpu_base_test;

    `uvm_component_utils(dpu_random_transfer_test)

    // Number of random transfers in this test
    int num_transfers = 10;


    function new(
        string name = "dpu_random_transfer_test",
        uvm_component parent = null
    );
        super.new(name, parent);
    endfunction


    task run_phase(uvm_phase phase);

        dpu_transfer_seq transfer_seq;
        apb_write_seq    irq_clear_seq;

        bit [7:0]  rand_src;
        bit [7:0]  rand_dst;
        bit [15:0] rand_len;

        uvm_hdl_data_t data;
        string         path;

        phase.raise_objection(this);


        //----------------------------------------------------
        // Wait for reset
        //----------------------------------------------------
        wait_for_reset_release();

        `uvm_info(
            "DPU_RANDOM_TEST",
            $sformatf(
                "Starting constrained-random test with %0d transfers",
                num_transfers
            ),
            UVM_LOW
        )


        //====================================================
        // Run multiple random legal transfers
        //====================================================
        for (int t = 0; t < num_transfers; t++) begin


            //================================================
            // Generate legal random configuration
            //================================================
            if (!std::randomize(
                    rand_src,
                    rand_dst,
                    rand_len
                ) with {

                    rand_len inside {[1:16]};

                    rand_src + rand_len <= `SRAM_DEPTH;
                    rand_dst + rand_len <= `SRAM_DEPTH;

                }) begin

                `uvm_fatal(
                    "DPU_RANDOM_TEST",
                    "Unable to randomize legal DPU configuration"
                )

            end


            `uvm_info(
                "DPU_RANDOM_TEST",
                $sformatf(
                    "Transfer[%0d]: SRC=%0d DST=%0d LENGTH=%0d",
                    t,
                    rand_src,
                    rand_dst,
                    rand_len
                ),
                UVM_LOW
            )


            //================================================
            // Initialize randomized source data
            //================================================
            for (int i = 0; i < rand_len; i++) begin

                path = $sformatf(
                    "tb_top.dut.u_sram_model.mem[%0d]",
                    rand_src + i
                );

                data = $urandom();

                if (!uvm_hdl_deposit(path, data)) begin

                    `uvm_fatal(
                        "DPU_RANDOM_TEST",
                        $sformatf(
                            "Unable to initialize %s",
                            path
                        )
                    )

                end

            end


            //================================================
            // Create and start randomized transfer
            //================================================
            transfer_seq =
                dpu_transfer_seq::type_id::create(
                    $sformatf(
                        "transfer_seq_%0d",
                        t
                    )
                );

            transfer_seq.src_addr = rand_src;
            transfer_seq.dst_addr = rand_dst;
            transfer_seq.length   = rand_len;

            transfer_seq.start(
                env.apb.sqr
            );


            //================================================
            // Wait for completion
            //================================================
            @(posedge vif.irq);

            `uvm_info(
                "DPU_RANDOM_TEST",
                $sformatf(
                    "Transfer[%0d] completion IRQ received",
                    t
                ),
                UVM_MEDIUM
            )


            //------------------------------------------------
            // Allow IRQ monitor / scoreboard to check result
            //------------------------------------------------
            repeat (2)
                @(posedge vif.pclk);


            //================================================
            // Clear completion IRQ
            //================================================
            irq_clear_seq =
                apb_write_seq::type_id::create(
                    $sformatf(
                        "irq_clear_seq_%0d",
                        t
                    )
                );

            irq_clear_seq.addr = `IRQ_CLEAR_REG_ADDR;
            irq_clear_seq.data = 32'h0000_0001;

            irq_clear_seq.start(
                env.apb.sqr
            );


            //------------------------------------------------
            // Ensure hardware returned to idle
            //------------------------------------------------
            wait (vif.irq == 1'b0);

            repeat (2)
                @(posedge vif.pclk);

        end


        `uvm_info(
            "DPU_RANDOM_TEST",
            "All constrained-random transfers completed",
            UVM_LOW
        )

        phase.drop_objection(this);

    endtask

endclass
