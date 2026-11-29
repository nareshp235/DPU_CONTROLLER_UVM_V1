//============================================================
// File Name   : apb_txn.sv
// Description : APB transaction / sequence item
//
// Purpose:
// - Represents one APB read or write transaction
// - Carries address, write data, read data and response
//============================================================

class apb_txn extends uvm_sequence_item;

    //--------------------------------------------------------
    // Request fields
    //--------------------------------------------------------
    rand bit         write;
    rand bit [15:0]  addr;
    rand bit [31:0]  data;

    //--------------------------------------------------------
    // Response fields
    //--------------------------------------------------------
    bit [31:0]       rdata;
    bit              slverr;

    //========================================================
    // UVM Factory Registration
    //========================================================
    `uvm_object_utils_begin(apb_txn)

        `uvm_field_int(write,  UVM_ALL_ON)
        `uvm_field_int(addr,   UVM_ALL_ON)
        `uvm_field_int(data,   UVM_ALL_ON)

        `uvm_field_int(rdata,  UVM_ALL_ON)
        `uvm_field_int(slverr, UVM_ALL_ON)

    `uvm_object_utils_end

    //========================================================
    // Constructor
    //========================================================
    function new(string name = "apb_txn");
        super.new(name);
    endfunction

endclass
