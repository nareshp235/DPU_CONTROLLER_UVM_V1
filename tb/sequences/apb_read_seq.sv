//============================================================
// File Name   : apb_read_seq.sv
// Description : Simple APB read sequence
//
// Purpose:
// - Generates one APB read transaction
// - Returns PRDATA and PSLVERR to the calling test
//============================================================

class apb_read_seq extends uvm_sequence #(apb_txn);

    `uvm_object_utils(apb_read_seq)

    //--------------------------------------------------------
    // Input
    //--------------------------------------------------------
    bit [15:0] addr;

    //--------------------------------------------------------
    // Outputs
    //--------------------------------------------------------
    bit [31:0] rdata;
    bit        slverr;


    function new(string name = "apb_read_seq");
        super.new(name);
    endfunction


    task body();

        apb_txn tr;

        tr = apb_txn::type_id::create("tr");

        start_item(tr);

        tr.write = 1'b0;
        tr.addr  = addr;

        finish_item(tr);

        //----------------------------------------------------
        // Driver fills these response fields
        //----------------------------------------------------
        rdata  = tr.rdata;
        slverr = tr.slverr;

        `uvm_info("APB_READ_SEQ", $sformatf("READ addr=0x%04h rdata=0x%08h slverr=%0b", addr, rdata, slverr), UVM_MEDIUM)

    endtask

endclass
