//============================================================
// File Name   : dpu_controller.sv
// Description : Main DPU controller FSM
//
// Function:
// - Accepts programmed SRC/DST/LENGTH values
// - Validates transfer configuration
// - Copies data between SRAM locations
// - Generates busy/done/error status
// - Raises IRQ on completion/error
//
// FSM:
// IDLE -> READ -> WRITE -> READ ...
//                     |
//                     +-> DONE
//
// Invalid configuration:
// IDLE -> ERROR
//============================================================

`include "dpu_types.svh"

module dpu_controller (

    input  logic         clk,
    input  logic         rst_n,

    //--------------------------------------------------------
    // Control / Configuration Inputs
    //--------------------------------------------------------
    input  logic         start,
    input  logic [7:0]   src_addr,
    input  logic [7:0]   dst_addr,
    input  logic [15:0]  length,
    input  logic         irq_clear,

    //--------------------------------------------------------
    // SRAM Interface
    //--------------------------------------------------------
    output logic         sram_we,
    output logic [7:0]   sram_waddr,
    output logic [31:0]  sram_wdata,

    output logic [7:0]   sram_raddr,
    input  logic [31:0]  sram_rdata,

    //--------------------------------------------------------
    // Status Outputs
    //--------------------------------------------------------
    output logic         busy,
    output logic         done,
    output logic         error,
    output logic         irq

);

    //--------------------------------------------------------
    // FSM State
    //--------------------------------------------------------
    state_t current_state;
    state_t next_state;

    //--------------------------------------------------------
    // Internal Transfer State
    //--------------------------------------------------------
    logic [7:0]  src_ptr;
    logic [7:0]  dst_ptr;
    logic [15:0] transfer_count;

    logic [31:0] data_buffer;

    //--------------------------------------------------------
    // State-name helper for simulation/debug
    //--------------------------------------------------------
    function string state_name(state_t state);

        case (state)
            IDLE_STATE  : state_name = "IDLE";
            READ_STATE  : state_name = "READ";
            WRITE_STATE : state_name = "WRITE";
            DONE_STATE  : state_name = "DONE";
            ERROR_STATE : state_name = "ERROR";
            default     : state_name = "UNKNOWN";
        endcase

    endfunction

    //--------------------------------------------------------
    // SRAM Read Address
    //
    // SRAM read is combinational, so continuously point the
    // read address at the current source pointer.
    //--------------------------------------------------------
    assign sram_raddr = src_ptr;

    //--------------------------------------------------------
    // FSM State Register
    //--------------------------------------------------------
    always_ff @(posedge clk or negedge rst_n) begin

        if (!rst_n) begin
          current_state <= IDLE_STATE;
        end

        else begin
          if (current_state != next_state) begin
            $display("[DUT][FSM] TIME=%0t %s -> %s", $time, state_name(current_state), state_name(next_state));
          end
          current_state <= next_state;
        end

    end

    //--------------------------------------------------------
    // Next-State Logic
    //--------------------------------------------------------
    always_comb begin

        next_state = current_state;

        case (current_state)

            //------------------------------------------------
            // IDLE
            //------------------------------------------------
            IDLE_STATE: begin
              if (start) begin
                if ((length == 0) || (({8'b0, src_addr} + length) > 16'd256) || (({8'b0, dst_addr} + length) > 16'd256)) begin
                  next_state = ERROR_STATE;
                end
                else begin
                  next_state = READ_STATE;
                end
              end
            end

            //------------------------------------------------
            // READ
            //------------------------------------------------
            READ_STATE: begin
              next_state = WRITE_STATE;
            end

            //------------------------------------------------
            // WRITE
            //------------------------------------------------
            WRITE_STATE: begin
              if (transfer_count == (length - 1))
                next_state = DONE_STATE;
              else
                next_state = READ_STATE;
            end

            //------------------------------------------------
            // DONE
            //------------------------------------------------
            DONE_STATE: begin
              if (irq_clear)
                next_state = IDLE_STATE;
            end

            //------------------------------------------------
            // ERROR
            //------------------------------------------------
            ERROR_STATE: begin
              if (irq_clear)
                next_state = IDLE_STATE;
            end

            default: begin
              next_state = IDLE_STATE;
            end

        endcase

    end

    //--------------------------------------------------------
    // Datapath / Output Logic
    //--------------------------------------------------------
    always_ff @(posedge clk or negedge rst_n) begin

        if (!rst_n) begin

            src_ptr        <= '0;
            dst_ptr        <= '0;
            transfer_count <= '0;
            data_buffer    <= '0;

            busy           <= 1'b0;
            done           <= 1'b0;
            error          <= 1'b0;
            irq            <= 1'b0;

            sram_we        <= 1'b0;
            sram_waddr     <= '0;
            sram_wdata     <= '0;

        end

        else begin

            // Default: SRAM write disabled unless WRITE state
            sram_we <= 1'b0;

            case (current_state)

                //------------------------------------------------
                // IDLE
                //------------------------------------------------
                IDLE_STATE: begin

                    busy  <= 1'b0;
                    done  <= 1'b0;
                    error <= 1'b0;
                    irq   <= 1'b0;

                    if (start) begin

                        src_ptr        <= src_addr;
                        dst_ptr        <= dst_addr;
                        transfer_count <= '0;

                        busy <= 1'b1;

                        $display("");
                        $display("[DUT] =====================================");
                        $display("[DUT] Starting DPU Transfer");
                        $display("[DUT] SRC_ADDR = %0d", src_addr);
                        $display("[DUT] DST_ADDR = %0d", dst_addr);
                        $display("[DUT] LENGTH   = %0d", length);
                        $display("[DUT] =====================================");
                        $display("");

                    end

                end

                //------------------------------------------------
                // READ
                //------------------------------------------------
                READ_STATE: begin

                    data_buffer <= sram_rdata;
                    $display("[DUT][READ ] TIME=%0t ADDR=0x%0h DATA=0x%08h", $time, src_ptr, sram_rdata);

                end

                //------------------------------------------------
                // WRITE
                //------------------------------------------------
                WRITE_STATE: begin

                    sram_we    <= 1'b1;
                    sram_waddr <= dst_ptr;
                    sram_wdata <= data_buffer;

                    $display("[DUT][WRITE] TIME=%0t ADDR=0x%0h DATA=0x%08h", $time, dst_ptr, data_buffer);

                    src_ptr        <= src_ptr + 1'b1;
                    dst_ptr        <= dst_ptr + 1'b1;
                    transfer_count <= transfer_count + 1'b1;

                end

                //------------------------------------------------
                // DONE
                //------------------------------------------------
                DONE_STATE: begin

                    busy <= 1'b0;
                    done <= 1'b1;
                    irq  <= 1'b1;

                    if (irq_clear) begin
                        done <= 1'b0;
                        irq  <= 1'b0;
                    end

                end

                //------------------------------------------------
                // ERROR
                //------------------------------------------------
                ERROR_STATE: begin

                    busy  <= 1'b0;
                    error <= 1'b1;
                    irq   <= 1'b1;

                    if (irq_clear) begin
                        error <= 1'b0;
                        irq   <= 1'b0;
                    end

                end

                default: begin
                end

            endcase

        end

    end

endmodule
