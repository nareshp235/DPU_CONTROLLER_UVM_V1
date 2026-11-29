//============================================================
// File Name   : apb_write_test.sv
// Description : Basic APB write sanity test
//
// Purpose:
// - Verifies sequence -> sequencer -> driver path
// - Performs one APB register write
// - Lets monitor/scoreboard observe the transaction
//============================================================

class apb_write_test extends dpu_base_test;
  `uvm_component_utils(apb_write_test)

    //========================================================
    // Constructor
    //========================================================
    function new(string name = "apb_write_test", uvm_component parent = null);
        super.new(name, parent);
    endfunction

    //========================================================
    // Run Phase
    //========================================================
    task run_phase(uvm_phase phase);

        apb_write_seq wr_seq;

        phase.raise_objection(this);

	//--------------------------------------------------------
        // Wait for DUT reset to complete
        //--------------------------------------------------------
        wait_for_reset_release();

        //----------------------------------------------------
        // Create APB write sequence
        //----------------------------------------------------
        wr_seq = apb_write_seq::type_id::create("wr_seq");

        //----------------------------------------------------
        // Write SRC_ADDR register
        //
        // Register Address : 0x0008
        // Write Data       : 0x00000010
        //
        // Expected DUT result:
        // src_addr = 8'h10
        //----------------------------------------------------
        wr_seq.addr = `SRC_ADDR_REG_ADDR;
        wr_seq.data = 32'h0000_0010;

        //----------------------------------------------------
        // Start sequence on APB sequencer
        //----------------------------------------------------
        `uvm_info("APB_WRITE_TEST", "Starting APB write to SRC_ADDR", UVM_LOW)

        wr_seq.start(env.apb.sqr);

        //----------------------------------------------------
        // Allow a few clocks for observation/debug
        //----------------------------------------------------
        repeat (5)
            @(posedge vif.pclk);
        `uvm_info("APB_WRITE_TEST", "APB write test completed", UVM_LOW)

        phase.drop_objection(this);

    endtask

endclass
