//============================================================
// File Name   : dpu_basic_transfer_test.sv
// Description : Basic valid DPU transfer test
//
// Test Flow:
// 1. Wait for reset release
// 2. Initialize source SRAM
// 3. Program SRC_ADDR / DST_ADDR / LENGTH
// 4. Write CTRL.START
// 5. Wait for IRQ
// 6. Scoreboard checks destination SRAM
// 7. Clear IRQ
//
// Transfer:
//   SRC    = 0
//   DST    = 16
//   LENGTH = 8 words
//============================================================

class dpu_basic_transfer_test extends dpu_base_test;

    `uvm_component_utils(dpu_basic_transfer_test)

    //========================================================
    // Constructor
    //========================================================
    function new(string name = "dpu_basic_transfer_test", uvm_component parent = null);
      super.new(name, parent);
    endfunction

    //========================================================
    // Run Phase
    //========================================================
    task run_phase(uvm_phase phase);

        dpu_transfer_seq transfer_seq;
        apb_write_seq    irq_clear_seq;

        uvm_hdl_data_t data;
        string         path;

        //----------------------------------------------------
        // Keep run phase alive
        //----------------------------------------------------
        phase.raise_objection(this);

        //====================================================
        // 1. Wait for reset
        //====================================================
        wait_for_reset_release();

        `uvm_info("DPU_BASIC_TRANSFER_TEST", "Reset complete - starting basic DPU transfer test", UVM_LOW)

        //====================================================
        // 2. Initialize source SRAM
        //
        // mem[0] = A5A50000
        // mem[1] = A5A50001
        // ...
        // mem[7] = A5A50007
        //====================================================
        `uvm_info("DPU_BASIC_TRANSFER_TEST", "Initializing source SRAM locations 0 to 7", UVM_LOW)

        for (int i = 0; i < 8; i++) begin

            path = $sformatf("tb_top.dut.u_sram_model.mem[%0d]", i);
            data = 32'hA5A5_0000 + i;

            if (!uvm_hdl_deposit(path, data)) begin
                `uvm_fatal("DPU_BASIC_TRANSFER_TEST", $sformatf("Unable to initialize SRAM location %s", path))
            end

            `uvm_info("DPU_BASIC_TRANSFER_TEST",  $sformatf("SRC MEM[%0d] = 0x%08h", i, data), UVM_MEDIUM)

        end

        //====================================================
        // 3. Create DPU transfer sequence
        //====================================================
        transfer_seq = dpu_transfer_seq::type_id::create("transfer_seq");

        //----------------------------------------------------
        // Transfer configuration
        //----------------------------------------------------
        transfer_seq.src_addr = 8'd0;
        transfer_seq.dst_addr = 8'd16;
        transfer_seq.length   = 16'd8;

        //====================================================
        // 4. Program DPU and START
        //====================================================
        `uvm_info("DPU_BASIC_TRANSFER_TEST", "Programming DPU: SRC=0 DST=16 LENGTH=8", UVM_LOW)

        transfer_seq.start(env.apb.sqr);

        //====================================================
        // 5. Wait for IRQ
        //====================================================
        `uvm_info("DPU_BASIC_TRANSFER_TEST", "Waiting for IRQ assertion...", UVM_LOW)

        @(posedge vif.irq);

        `uvm_info("DPU_BASIC_TRANSFER_TEST", "IRQ received - DPU transfer completed", UVM_LOW)

        //----------------------------------------------------
        // Allow IRQ monitor / scoreboard to process event
        //----------------------------------------------------
        repeat (2)
            @(posedge vif.pclk);

        //====================================================
        // 6. Scoreboard checks destination SRAM automatically
        //
        // irq_monitor
        //      ↓
        // scoreboard.write_irq()
        //      ↓
        // compare mem[16..23]
        //====================================================

        //====================================================
        // 7. Clear IRQ
        //====================================================
        irq_clear_seq = apb_write_seq::type_id::create("irq_clear_seq");

        irq_clear_seq.addr = `IRQ_CLEAR_REG_ADDR;
        irq_clear_seq.data = 32'h0000_0001;

        `uvm_info("DPU_BASIC_TRANSFER_TEST", "Clearing DPU IRQ", UVM_LOW)

        irq_clear_seq.start(env.apb.sqr);

        //----------------------------------------------------
        // Give DUT time to return to IDLE
        //----------------------------------------------------
        repeat (3)
            @(posedge vif.pclk);

        `uvm_info("DPU_BASIC_TRANSFER_TEST", "Basic DPU transfer test completed", UVM_LOW)

        //----------------------------------------------------
        // End test
        //----------------------------------------------------
        phase.drop_objection(this);

    endtask

endclass
