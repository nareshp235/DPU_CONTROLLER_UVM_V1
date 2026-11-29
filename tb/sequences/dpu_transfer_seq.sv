//============================================================
// File Name   : dpu_transfer_seq.sv
// Description : Basic DPU transfer programming sequence
//
// Purpose:
// - Programs source address
// - Programs destination address
// - Programs transfer length
// - Starts the DPU
//============================================================

class dpu_transfer_seq extends uvm_sequence #(apb_txn);

    `uvm_object_utils(dpu_transfer_seq)

    //--------------------------------------------------------
    // Transfer Configuration
    //--------------------------------------------------------
    bit [7:0]  src_addr;
    bit [7:0]  dst_addr;
    bit [15:0] length;

    //========================================================
    // Constructor
    //========================================================
    function new(string name = "dpu_transfer_seq");
        super.new(name);
    endfunction

    //========================================================
    // Local APB Write Helper
    //========================================================
    task apb_write(bit [15:0] addr, bit [31:0] data);

        apb_txn tr;

        tr = apb_txn::type_id::create("tr");

        start_item(tr);

        tr.write = 1'b1;
        tr.addr  = addr;
        tr.data  = data;

        finish_item(tr);

    endtask


    //========================================================
    // Sequence Body
    //========================================================
    task body();

        `uvm_info("DPU_TRANSFER_SEQ",  $sformatf("Starting DPU programming: SRC=%0d DST=%0d LENGTH=%0d", src_addr, dst_addr, length), UVM_LOW)

        //----------------------------------------------------
        // 1. Program SRC_ADDR
        //----------------------------------------------------
        apb_write(`SRC_ADDR_REG_ADDR, {24'h0, src_addr});

        //----------------------------------------------------
        // 2. Program DST_ADDR
        //----------------------------------------------------
        apb_write(`DST_ADDR_REG_ADDR, {24'h0, dst_addr});

        //----------------------------------------------------
        // 3. Program LENGTH
        //----------------------------------------------------
        apb_write(`LENGTH_REG_ADDR, {16'h0, length});

        //----------------------------------------------------
        // 4. Start DPU
        //----------------------------------------------------
        apb_write(`CTRL_REG_ADDR, 32'h0000_0001);

        `uvm_info("DPU_TRANSFER_SEQ", "DPU register programming completed", UVM_LOW)

    endtask

endclass
