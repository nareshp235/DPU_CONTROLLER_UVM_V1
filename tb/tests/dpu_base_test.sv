//============================================================
// File Name   : dpu_base_test.sv
// Description : Base UVM test for Mini DPU Controller
//
// Purpose:
// - Creates the common DPU environment
// - Gets the virtual APB interface
// - Provides common infrastructure for derived tests
// - Prints UVM topology for debug
//============================================================

class dpu_base_test extends uvm_test;

    `uvm_component_utils(dpu_base_test)

    //--------------------------------------------------------
    // Environment
    //--------------------------------------------------------
    dpu_env env;

    //--------------------------------------------------------
    // Virtual Interface
    //--------------------------------------------------------
    virtual apb_if vif;

    //========================================================
    // Constructor
    //========================================================
    function new(string name = "dpu_base_test", uvm_component parent = null);
        super.new(name, parent);
    endfunction

    //========================================================
    // Build Phase
    //========================================================
    function void build_phase(uvm_phase phase);

        super.build_phase(phase);

        //----------------------------------------------------
        // Create DPU environment
        //----------------------------------------------------
        env = dpu_env::type_id::create("env", this);

        //----------------------------------------------------
        // Get virtual APB interface
        //----------------------------------------------------
        if (!uvm_config_db#(virtual apb_if)::get(this, "", "vif", vif)) begin
            `uvm_fatal("DPU_BASE_TEST", "Unable to get virtual APB interface")
        end

    endfunction

    //========================================================
    // Common Reset Synchronization Task
    //========================================================
    task wait_for_reset_release();

        `uvm_info("DPU_BASE_TEST", "Waiting for reset deassertion...", UVM_LOW)

        //----------------------------------------------------
        // Wait until reset becomes HIGH
        //----------------------------------------------------
        wait (vif.preset_n == 1'b1);

        //----------------------------------------------------
        // Wait a couple of clean clocks after reset
        //----------------------------------------------------
        repeat (2)
            @(posedge vif.pclk);
        `uvm_info("DPU_BASE_TEST", "Reset released - test stimulus can start", UVM_LOW)

    endtask

    //========================================================
    // End Of Elaboration Phase
    //========================================================
    function void end_of_elaboration_phase(uvm_phase phase);

        super.end_of_elaboration_phase(phase);

        //----------------------------------------------------
        // Print complete UVM component hierarchy
        //----------------------------------------------------
        uvm_top.print_topology();

    endfunction

endclass
