`ifndef DPU_DEFINES_SVH
`define DPU_DEFINES_SVH

//------------------------------------------------------------
// Common Parameters
//------------------------------------------------------------

`define ADDR_WIDTH  8
`define DATA_WIDTH  32
`define SRAM_DEPTH  256

//------------------------------------------------------------
// Register Addresses
//------------------------------------------------------------

`define CTRL_REG_ADDR        16'h0000
`define STATUS_REG_ADDR      16'h0004
`define SRC_ADDR_REG_ADDR    16'h0008
`define DST_ADDR_REG_ADDR    16'h000C
`define LENGTH_REG_ADDR      16'h0010
`define IRQ_STATUS_REG_ADDR  16'h0014
`define IRQ_CLEAR_REG_ADDR   16'h0018

`endif
