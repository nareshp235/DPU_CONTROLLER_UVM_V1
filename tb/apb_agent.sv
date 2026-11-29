//============================================================
// File Name   : apb_agent.sv
// Description : APB agent for Mini DPU UVM environment
//
// Purpose:
// - Groups APB sequencer, driver and monitor
// - Connects sequencer to driver
// - Provides one reusable APB verification component
//============================================================

class apb_agent extends uvm_agent;

    `uvm_component_utils(apb_agent)

    //--------------------------------------------------------
    // APB Agent Components
    //--------------------------------------------------------
    apb_sequencer sqr;
    apb_driver    drv;
    apb_monitor   mon;

    //========================================================
    // Constructor
    //========================================================
    function new(string name = "apb_agent", uvm_component parent = null);
        super.new(name, parent);
    endfunction

    //========================================================
    // Build Phase
    //========================================================
    function void build_phase(uvm_phase phase);

        super.build_phase(phase);

        sqr = apb_sequencer::type_id::create("sqr",this);
        drv = apb_driver::type_id::create("drv", this);
        mon = apb_monitor::type_id::create("mon",this);

    endfunction

    //========================================================
    // Connect Phase
    //========================================================
    function void connect_phase(uvm_phase phase);

        super.connect_phase(phase);
        drv.seq_item_port.connect(sqr.seq_item_export);

    endfunction

endclass
