//============================================================
// File Name   : apb_slave_reg.sv
// Description : APB register block for Mini DPU Controller
//
// Features:
// - Simplified APB3 slave
// - No wait states
// - Register read/write decode
// - Generates DPU configuration/control signals
// - Exposes DPU status through APB registers
//
// Register Map:
// 0x0000 : CTRL
// 0x0004 : STATUS
// 0x0008 : SRC_ADDR
// 0x000C : DST_ADDR
// 0x0010 : LENGTH
// 0x0014 : IRQ_STATUS
// 0x0018 : IRQ_CLEAR
//
// Notes:
// - PREADY always asserted
// - PSLVERR always deasserted
// - START and IRQ_CLEAR are one-cycle pulses
//============================================================

`include "dpu_defines.svh"

module apb_slave_reg (

    input  logic         pclk,
    input  logic         preset_n,

    //--------------------------------------------------------
    // APB Interface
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
    // Configuration / Control Outputs To DPU Controller
    //--------------------------------------------------------
    output logic         start,
    output logic [7:0]   src_addr,
    output logic [7:0]   dst_addr,
    output logic [15:0]  length,
    output logic         irq_clear,

    //--------------------------------------------------------
    // Status Inputs From DPU Controller
    //--------------------------------------------------------
    input  logic         busy,
    input  logic         done,
    input  logic         error,
    input  logic         irq_status

);

    //--------------------------------------------------------
    // Internal Registers
    //--------------------------------------------------------
    logic start_reg;

    //--------------------------------------------------------
    // APB Response
    //--------------------------------------------------------
    assign pready  = 1'b1;
    assign pslverr = 1'b0;

    //--------------------------------------------------------
    // Register Write Logic
    //--------------------------------------------------------
    always_ff @(posedge pclk or negedge preset_n) begin

        if (!preset_n) begin

            start_reg <= 1'b0;
            src_addr  <= '0;
            dst_addr  <= '0;
            length    <= '0;
            irq_clear <= 1'b0;

        end
        else begin

            // Pulse-type control outputs default low
            start_reg <= 1'b0;
            irq_clear <= 1'b0;

            // APB ACCESS phase write
            if (psel && penable && pwrite && pready) begin

                case (paddr)

                    `CTRL_REG_ADDR: begin
                        start_reg <= pwdata[0];
                    end

                    `SRC_ADDR_REG_ADDR: begin
                        src_addr <= pwdata[7:0];
                    end

                    `DST_ADDR_REG_ADDR: begin
                        dst_addr <= pwdata[7:0];
                    end

                    `LENGTH_REG_ADDR: begin
                        length <= pwdata[15:0];
                    end

                    `IRQ_CLEAR_REG_ADDR: begin
                        irq_clear <= pwdata[0];
                    end

                    default: begin
                        // No action
                    end

                endcase

            end
        end
    end

    //--------------------------------------------------------
    // START Output
    //--------------------------------------------------------
    assign start = start_reg;

    //--------------------------------------------------------
    // Register Read Logic
    //--------------------------------------------------------
    always_comb begin

        prdata = 32'h0000_0000;

        if (psel && !pwrite) begin

            case (paddr)

                `CTRL_REG_ADDR: begin
                    prdata[0] = start_reg;
                end

                `STATUS_REG_ADDR: begin
                    prdata[0] = busy;
                    prdata[1] = done;
                    prdata[2] = error;
                end

                `SRC_ADDR_REG_ADDR: begin
                    prdata[7:0] = src_addr;
                end

                `DST_ADDR_REG_ADDR: begin
                    prdata[7:0] = dst_addr;
                end

                `LENGTH_REG_ADDR: begin
                    prdata[15:0] = length;
                end

                `IRQ_STATUS_REG_ADDR: begin
                    prdata[0] = irq_status;
                end

                default: begin
                    prdata = 32'h0000_0000;
                end

            endcase
        end
    end

endmodule
