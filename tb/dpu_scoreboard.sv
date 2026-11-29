//============================================================
// File Name   : dpu_scoreboard.sv
// Description : Scoreboard / reference model for Mini DPU
//              Controller.
//
// Purpose:
// - Observes DPU programming through APB monitor
// - Tracks expected DPU configuration and transfer state
// - Detects and ignores duplicate START while a transfer is active
// - Builds an expected SRAM model when START is written
// - Detects expected valid/error configuration
// - Checks destination SRAM when IRQ is asserted
//
// Notes:
// - Scoreboard is not only a comparator; it maintains an
//   independent expected-state/reference model of DUT behavior
// - Uses UVM HDL backdoor access to read DUT SRAM
// - Models the complete 256 x 32-bit SRAM
// - Supports overlapping SRC/DST regions by modelling
//   transfers sequentially
// - Flushes outstanding expected state when DUT reset is asserted
//============================================================

//------------------------------------------------------------
// Separate analysis implementations
//------------------------------------------------------------
`uvm_analysis_imp_decl(_apb)
`uvm_analysis_imp_decl(_irq)

class dpu_scoreboard extends uvm_scoreboard;

    `uvm_component_utils(dpu_scoreboard)

    virtual apb_if vif;

    //========================================================
    // Analysis Inputs
    //========================================================

    uvm_analysis_imp_apb #(apb_txn, dpu_scoreboard) apb_imp;
    uvm_analysis_imp_irq #(bit, dpu_scoreboard) irq_imp;

    //========================================================
    // Programmed DPU Configuration
    //========================================================

    bit [7:0]  src_addr;
    bit [7:0]  dst_addr;
    bit [15:0] length;

    //========================================================
    // Expected Transfer Information
    //========================================================

    bit expected_error;

    // transfer_active Tracks whether a DPU transfer is already active.
    // Set on first START, cleared on IRQ_CLEAR.
    // Used to ignore duplicate START while transfer is active.
    bit transfer_active;

    //--------------------------------------------------------
    // Reference SRAM model
    //--------------------------------------------------------

    bit [31:0] ref_mem [0:`SRAM_DEPTH-1];

    //========================================================
    // Constructor
    //========================================================

    function new(string name = "dpu_scoreboard", uvm_component parent = null);
        super.new(name, parent);

        apb_imp = new("apb_imp", this);
        irq_imp = new("irq_imp", this);
    endfunction

    //========================================================
    // Build Phase
    //========================================================

    function void build_phase(uvm_phase phase);

        super.build_phase(phase);

	if (!uvm_config_db#(virtual apb_if)::get(this, "", "vif", vif)) begin
        `uvm_fatal("DPU_SB", "Unable to get virtual APB interface")
        end

        src_addr       = '0;
        dst_addr       = '0;
        length         = '0;

        expected_error = 1'b0;
	// No transfer active at simulation start.
        transfer_active = 1'b0;

    endfunction

    //============================================================
    // Run Phase
    //
    // Monitor reset independently of APB/IRQ transactions.
    //============================================================
    task run_phase(uvm_phase phase);

        forever begin

            @(negedge vif.preset_n);

            reset_model();

        end

    endtask

    //------------------------------------------------------------
    // Reset Scoreboard Expected State
    //
    // DUT reset aborts any outstanding transfer, therefore the
    // scoreboard must discard the corresponding expected state.
    //------------------------------------------------------------
    function void reset_model();

        src_addr        = '0;
        dst_addr        = '0;
        length          = '0;

        expected_error  = 1'b0;
        transfer_active = 1'b0;

        `uvm_info("DPU_SB", "Reset observed - outstanding expected state flushed", UVM_LOW)

    endfunction

    //========================================================
    // Backdoor SRAM Read
    //========================================================

    function bit [31:0] read_dut_mem(int unsigned index);

        uvm_hdl_data_t value;
        string path;

        path = $sformatf("tb_top.dut.u_sram_model.mem[%0d]", index);

        if (!uvm_hdl_read(path, value)) begin
            `uvm_fatal("DPU_SB", $sformatf("Unable to backdoor read SRAM location: %s", path))
        end

        return value[31:0];

    endfunction

    //========================================================
    // Capture Complete DUT SRAM Into Reference Model
    //========================================================

    function void snapshot_sram();

        for (int i = 0; i < `SRAM_DEPTH; i++) begin
            ref_mem[i] = read_dut_mem(i);
        end

        `uvm_info("DPU_SB","SRAM snapshot captured", UVM_MEDIUM)

    endfunction

    //========================================================
    // Configuration Validation
    //========================================================

    function bit config_is_invalid();

        if (length == 0)
            return 1'b1;

        if ((int'(src_addr) + int'(length)) > `SRAM_DEPTH)
            return 1'b1;

        if ((int'(dst_addr) + int'(length)) > `SRAM_DEPTH)
            return 1'b1;

        return 1'b0;

    endfunction

    //========================================================
    // Build Reference Result
    //========================================================

    function void build_expected_transfer();

        //----------------------------------------------------
        // First capture current DUT memory
        //----------------------------------------------------

        snapshot_sram();

        //----------------------------------------------------
        // Determine whether DUT should enter ERROR
        //----------------------------------------------------

        expected_error = config_is_invalid();

        if (expected_error) begin
            `uvm_info("DPU_SB", $sformatf("Invalid configuration expected: SRC=%0d DST=%0d LENGTH=%0d", src_addr, dst_addr, length), UVM_LOW)
            return;
        end

        //----------------------------------------------------
        // Reference copy
        //
        // Sequential modelling intentionally updates ref_mem.
        // Therefore overlapping source/destination regions
        // behave the same way as the DUT's forward transfer.
        //----------------------------------------------------

        for (int i = 0; i < length; i++) begin
            ref_mem[dst_addr + i] = ref_mem[src_addr + i];
        end

        `uvm_info("DPU_SB", $sformatf("Expected transfer built: SRC=%0d DST=%0d LENGTH=%0d", src_addr, dst_addr, length), UVM_LOW)

    endfunction

    //========================================================
    // APB Analysis Callback
    //
    // Called automatically whenever APB monitor executes:
    //
    //     ap.write(tr);
    //========================================================

    function void write_apb(apb_txn tr);

        //----------------------------------------------------
        // We only care about register writes here
        //----------------------------------------------------

        if (!tr.write)
            return;


        case (tr.addr)

            //------------------------------------------------
            // SRC_ADDR
            //------------------------------------------------

            `SRC_ADDR_REG_ADDR: begin
                src_addr = tr.data[7:0];
                `uvm_info("DPU_SB", $sformatf("Observed SRC_ADDR = %0d", src_addr), UVM_MEDIUM)
            end

            //------------------------------------------------
            // DST_ADDR
            //------------------------------------------------

            `DST_ADDR_REG_ADDR: begin
                dst_addr = tr.data[7:0];
                `uvm_info("DPU_SB", $sformatf("Observed DST_ADDR = %0d", dst_addr), UVM_MEDIUM)
            end

            //------------------------------------------------
            // LENGTH
            //------------------------------------------------

            `LENGTH_REG_ADDR: begin
                length = tr.data[15:0];
                `uvm_info("DPU_SB", $sformatf("Observed LENGTH = %0d", length), UVM_MEDIUM)
            end

            //------------------------------------------------
            // CTRL.START
            //------------------------------------------------

	    // First START begins expected transfer tracking.
            // Any additional START while active is treated as a duplicate.

            `CTRL_REG_ADDR: begin

              if (tr.data[0]) begin

                  if (transfer_active) begin

                      `uvm_info(
                          "DPU_SB",
                          "START observed while transfer already active - ignoring duplicate START",
                          UVM_LOW
                      )

                  end
                  else begin

                      transfer_active = 1'b1;

                      `uvm_info(
                          "DPU_SB",
                          $sformatf(
                              "START observed: SRC=%0d DST=%0d LENGTH=%0d",
                              src_addr,
                              dst_addr,
                              length
                          ),
                          UVM_LOW
                      )

                      build_expected_transfer();

                  end

              end

          end

            //------------------------------------------------
            // IRQ_CLEAR
            //------------------------------------------------

	    // Software acknowledgement completes the tracked transfer lifecycle.

            `IRQ_CLEAR_REG_ADDR: begin

                if (tr.data[0]) begin

                    transfer_active = 1'b0;
                    `uvm_info("DPU_SB", "IRQ_CLEAR observed", UVM_MEDIUM)

                end

            end


            default: begin
            end

        endcase

    endfunction

    //========================================================
    // IRQ Analysis Callback
    //
    // Called automatically when IRQ monitor publishes:
    //
    //     irq_ap.write(1'b1);
    //========================================================

    function void write_irq(bit irq_event);

        bit [31:0] actual;

        if (!irq_event)
            return;

        `uvm_info("DPU_SB", "IRQ assertion observed", UVM_LOW)

        //----------------------------------------------------
        // IRQ without an active transfer is suspicious
        //----------------------------------------------------

        if (!transfer_active) begin

            `uvm_error("DPU_SB", "IRQ asserted without an active DPU transfer")

            return;

        end


        //----------------------------------------------------
        // ERROR case
        //----------------------------------------------------

        if (expected_error) begin

            `uvm_info("DPU_SB", "IRQ received for expected invalid configuration", UVM_LOW)

            return;

        end


        //----------------------------------------------------
        // Valid transfer:
        // compare destination SRAM against reference model
        //----------------------------------------------------

        `uvm_info("DPU_SB", "Checking destination SRAM...", UVM_LOW)

        for (int i = 0; i < length; i++) begin

            actual = read_dut_mem(dst_addr + i);

            if (actual !== ref_mem[dst_addr + i]) begin
                `uvm_error("DPU_SB", $sformatf("DATA MISMATCH: DST[%0d] actual=0x%08h expected=0x%08h", dst_addr + i, actual, ref_mem[dst_addr + i]))
            end

            else begin
                `uvm_info("DPU_SB", $sformatf("PASS: DST[%0d] = 0x%08h", dst_addr + i, actual), UVM_LOW)
            end

        end

        `uvm_info("DPU_SB", $sformatf("Transfer check completed: SRC=%0d DST=%0d LENGTH=%0d", src_addr, dst_addr, length), UVM_LOW)

    endfunction

endclass
