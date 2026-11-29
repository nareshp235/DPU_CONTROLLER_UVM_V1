//============================================================
// File Name   : apb_if.sv
// Description : APB interface used between UVM TB and DPU DUT
//
// Purpose:
// - Bundles APB signals
// - Provides driver and monitor clocking blocks
// - Carries IRQ and reset signals
//============================================================

interface apb_if (
    input logic pclk
);

    //--------------------------------------------------------
    // Reset
    //--------------------------------------------------------
    logic preset_n;

    //--------------------------------------------------------
    // APB Signals
    //--------------------------------------------------------
    logic         psel;
    logic         penable;
    logic         pwrite;

    logic [15:0]  paddr;
    logic [31:0]  pwdata;

    logic [31:0]  prdata;
    logic         pready;
    logic         pslverr;

    //--------------------------------------------------------
    // Interrupt
    //--------------------------------------------------------
    logic irq;


    //========================================================
    // Driver Clocking Block
    //========================================================
    clocking drv_cb @(posedge pclk);

        default input #1step output #0;

        output psel;
        output penable;
        output pwrite;
        output paddr;
        output pwdata;

        input  prdata;
        input  pready;
        input  pslverr;
        input  irq;

    endclocking


    //========================================================
    // Monitor Clocking Block
    //========================================================
    clocking mon_cb @(posedge pclk);

        default input #1step;

        input psel;
        input penable;
        input pwrite;

        input paddr;
        input pwdata;

        input prdata;
        input pready;
        input pslverr;

        input irq;

    endclocking


    //========================================================
    // Modports
    //========================================================
    modport DRIVER (
        clocking drv_cb,
        input preset_n
    );

    modport MONITOR (
        clocking mon_cb,
        input preset_n
    );

endinterface
