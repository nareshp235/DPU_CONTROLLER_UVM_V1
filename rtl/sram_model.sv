//============================================================
// File Name   : sram_model.sv
// Description : Simple SRAM model for Mini DPU Controller
//
// Features:
// - 256 x 32-bit memory
// - Synchronous write
// - Combinational read
// - Word-addressable
//
// Notes:
// - Intended for simulation/learning
// - Reset does not clear memory contents
//============================================================

`include "dpu_defines.svh"

module sram_model #(
    parameter int DEPTH = `SRAM_DEPTH
)(
    input  logic                     clk,
    input  logic                     rst_n,

    //--------------------------------------------------------
    // Write Interface
    //--------------------------------------------------------
    input  logic                     we,
    input  logic [`ADDR_WIDTH-1:0]   waddr,
    input  logic [`DATA_WIDTH-1:0]   wdata,

    //--------------------------------------------------------
    // Read Interface
    //--------------------------------------------------------
    input  logic [`ADDR_WIDTH-1:0]   raddr,
    output logic [`DATA_WIDTH-1:0]   rdata
);

    //--------------------------------------------------------
    // Memory Array
    //--------------------------------------------------------
    logic [`DATA_WIDTH-1:0] mem [0:DEPTH-1];

    //--------------------------------------------------------
    // Synchronous Write
    //--------------------------------------------------------
    always_ff @(posedge clk) begin

        if (we) begin
            mem[waddr] <= wdata;
            $display("[SRAM][WRITE] TIME=%0t ADDR=0x%0h DATA=0x%08h", $time, waddr, wdata);
        end

    end

    //--------------------------------------------------------
    // Combinational Read
    //--------------------------------------------------------
    always_comb begin
      rdata = mem[raddr];
    end

endmodule
