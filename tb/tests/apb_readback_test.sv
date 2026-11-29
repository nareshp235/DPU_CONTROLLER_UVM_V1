//============================================================
// File Name   : apb_readback_test.sv
// Description : APB register write/readback verification test
//
// Test Flow:
// 1. Wait for reset
// 2. Write SRC_ADDR
// 3. Write DST_ADDR
// 4. Write LENGTH
// 5. Read each register back
// 6. Compare actual read value with expected value
//============================================================

class apb_readback_test extends dpu_base_test;

    `uvm_component_utils(apb_readback_test)


    function new(
        string name = "apb_readback_test",
        uvm_component parent = null
    );
        super.new(name, parent);
    endfunction


    task run_phase(uvm_phase phase);

        apb_write_seq wr_seq;
        apb_read_seq  rd_seq;

        phase.raise_objection(this);

        //----------------------------------------------------
        // Wait for reset
        //----------------------------------------------------
        wait_for_reset_release();

        `uvm_info(
            "APB_READBACK_TEST",
            "Starting APB register readback test",
            UVM_LOW
        )

        //====================================================
        // WRITE SRC_ADDR = 0x25
        //====================================================
        wr_seq = apb_write_seq::type_id::create("wr_src");

        wr_seq.addr = `SRC_ADDR_REG_ADDR;
        wr_seq.data = 32'h0000_0025;

        wr_seq.start(env.apb.sqr);

        //====================================================
        // WRITE DST_ADDR = 0x40
        //====================================================
        wr_seq = apb_write_seq::type_id::create("wr_dst");

        wr_seq.addr = `DST_ADDR_REG_ADDR;
        wr_seq.data = 32'h0000_0040;

        wr_seq.start(env.apb.sqr);

        //====================================================
        // WRITE LENGTH = 0x08
        //====================================================
        wr_seq = apb_write_seq::type_id::create("wr_len");

        wr_seq.addr = `LENGTH_REG_ADDR;
        wr_seq.data = 32'h0000_0008;

        wr_seq.start(env.apb.sqr);

        //====================================================
        // READ BACK SRC_ADDR
        //====================================================
        rd_seq = apb_read_seq::type_id::create("rd_src");

        rd_seq.addr = `SRC_ADDR_REG_ADDR;

        rd_seq.start(env.apb.sqr);

        if (rd_seq.rdata[7:0] !== 8'h25) begin

            `uvm_error(
                "APB_READBACK_TEST",
                $sformatf(
                    "SRC_ADDR mismatch: actual=0x%02h expected=0x25",
                    rd_seq.rdata[7:0]
                )
            )

        end
        else begin

            `uvm_info(
                "APB_READBACK_TEST",
                "SRC_ADDR readback PASS",
                UVM_LOW
            )

        end

        //====================================================
        // READ BACK DST_ADDR
        //====================================================
        rd_seq = apb_read_seq::type_id::create("rd_dst");

        rd_seq.addr = `DST_ADDR_REG_ADDR;

        rd_seq.start(env.apb.sqr);

        if (rd_seq.rdata[7:0] !== 8'h40) begin

            `uvm_error(
                "APB_READBACK_TEST",
                $sformatf(
                    "DST_ADDR mismatch: actual=0x%02h expected=0x40",
                    rd_seq.rdata[7:0]
                )
            )

        end
        else begin

            `uvm_info(
                "APB_READBACK_TEST",
                "DST_ADDR readback PASS",
                UVM_LOW
            )

        end

        //====================================================
        // READ BACK LENGTH
        //====================================================
        rd_seq = apb_read_seq::type_id::create("rd_len");

        rd_seq.addr = `LENGTH_REG_ADDR;

        rd_seq.start(env.apb.sqr);

        if (rd_seq.rdata[15:0] !== 16'h0008) begin

            `uvm_error(
                "APB_READBACK_TEST",
                $sformatf(
                    "LENGTH mismatch: actual=0x%04h expected=0x0008",
                    rd_seq.rdata[15:0]
                )
            )

        end
        else begin

            `uvm_info(
                "APB_READBACK_TEST",
                "LENGTH readback PASS",
                UVM_LOW
            )

        end

        //----------------------------------------------------
        // APB response check
        //----------------------------------------------------
        if (rd_seq.slverr !== 1'b0) begin

            `uvm_error(
                "APB_READBACK_TEST",
                "Unexpected PSLVERR during register read"
            )

        end


        repeat (3)
            @(posedge vif.pclk);


        `uvm_info(
            "APB_READBACK_TEST",
            "APB register readback test completed",
            UVM_LOW
        )

        phase.drop_objection(this);

    endtask

endclass
