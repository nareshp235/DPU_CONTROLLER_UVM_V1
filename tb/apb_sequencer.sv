//============================================================
// File Name   : apb_sequencer.sv
// Description : APB sequencer for Mini DPU UVM environment
//
// Purpose:
// - Arbitrates APB sequence items
// - Provides transactions to the APB driver
//============================================================

class apb_sequencer extends uvm_sequencer #(apb_txn);

    //--------------------------------------------------------
    // UVM Factory Registration
    //--------------------------------------------------------
    `uvm_component_utils(apb_sequencer)

    //--------------------------------------------------------
    // Constructor
    //--------------------------------------------------------
    function new(string name = "apb_sequencer", uvm_component parent = null);
        super.new(name, parent);
    endfunction

endclass
