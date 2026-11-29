//============================================================
// File Name   : dpu_top.sv
// Description : Top-level integration for Mini DPU Controller
//
// Integrates:
// - APB register block
// - DPU controller FSM
// - SRAM model
//
// External Interface:
// - APB slave interface
// - IRQ output
//============================================================

module dpu_top (

    input  logic         pclk,
    input  logic         preset_n,

    //--------------------------------------------------------
    // APB Interface for Software/TB Programming
    //--------------------------------------------------------
    input  logic         psel,
    input  logic         penable,
    input  logic         pwrite,
    input  logic [15:0]  paddr,
    input  logic [31:0]  pwdata,

    output logic [31:0]  prdata,
    output logic         pready,
    output logic         pslverr,

    //--------------------------------------------------------
    // Interrupt Output
    //--------------------------------------------------------
    output logic         irq

);

    //--------------------------------------------------------
    // APB REG -> DPU Controller Configuration Signals
    //--------------------------------------------------------
    logic         start;
    logic [7:0]   src_addr;
    logic [7:0]   dst_addr;
    logic [15:0]  length;
    logic         irq_clear;

    //--------------------------------------------------------
    // DPU Controller Status Signals
    //--------------------------------------------------------
    logic busy;
    logic done;
    logic error;

    //--------------------------------------------------------
    // DPU Controller <-> SRAM Signals
    //--------------------------------------------------------
    logic         sram_we;
    logic [7:0]   sram_waddr;
    logic [31:0]  sram_wdata;

    logic [7:0]   sram_raddr;
    logic [31:0]  sram_rdata;

    // Internal Blocks Instantiations

    //========================================================
    // APB Register Block
    //========================================================
    apb_slave_reg u_apb_slave_reg (

        .pclk        (pclk),
        .preset_n    (preset_n),

        // APB Interface
        .psel        (psel),
        .penable     (penable),
        .pwrite      (pwrite),
        .paddr       (paddr),
        .pwdata      (pwdata),

        .prdata      (prdata),
        .pready      (pready),
        .pslverr     (pslverr),

        // Configuration outputs
        .start       (start),
        .src_addr    (src_addr),
        .dst_addr    (dst_addr),
        .length      (length),
        .irq_clear   (irq_clear),

        // Status inputs
        .busy        (busy),
        .done        (done),
        .error       (error),
        .irq_status  (irq)

    );

    //========================================================
    // DPU Controller
    //========================================================
    dpu_controller u_dpu_controller (

        .clk            (pclk),
        .rst_n          (preset_n),

        // Control/configuration
        .start          (start),
        .src_addr       (src_addr),
        .dst_addr       (dst_addr),
        .length         (length),
        .irq_clear      (irq_clear),

        // SRAM write interface
        .sram_we        (sram_we),
        .sram_waddr     (sram_waddr),
        .sram_wdata     (sram_wdata),

        // SRAM read interface
        .sram_raddr     (sram_raddr),
        .sram_rdata     (sram_rdata),

        // Status
        .busy           (busy),
        .done           (done),
        .error          (error),
        .irq            (irq)

    );

    //========================================================
    // SRAM Model
    //========================================================
    sram_model u_sram_model (

        .clk        (pclk),
        .rst_n      (preset_n),

        // Write
        .we         (sram_we),
        .waddr      (sram_waddr),
        .wdata      (sram_wdata),

        // Read
        .raddr      (sram_raddr),
        .rdata      (sram_rdata)

    );

endmodule
