//============================================================
// File Name   : irq_monitor.sv
// Description : IRQ monitor for Mini DPU UVM environment
//
// Purpose:
// - Passively monitors DUT interrupt output
// - Detects IRQ assertion
// - Publishes IRQ events to scoreboard / subscribers
//============================================================

class irq_monitor extends uvm_monitor;

    `uvm_component_utils(irq_monitor)

    virtual apb_if vif;

    uvm_analysis_port #(bit) irq_ap;


    //========================================================
    // Constructor
    //========================================================
    function new(
        string name = "irq_monitor",
        uvm_component parent = null
    );

        super.new(name, parent);

        irq_ap = new("irq_ap", this);

    endfunction


    //========================================================
    // Build Phase
    //========================================================
    function void build_phase(uvm_phase phase);

        super.build_phase(phase);

        if (!uvm_config_db#(virtual apb_if)::get(
                this,
                "",
                "vif",
                vif
            )) begin

            `uvm_fatal(
                "IRQ_MON",
                "Unable to get virtual APB interface"
            )

        end

    endfunction


    //========================================================
    // Run Phase
    //========================================================
    task run_phase(uvm_phase phase);

        bit irq_event;

        forever begin

            //------------------------------------------------
            // Wait for IRQ assertion
            //------------------------------------------------
            @(posedge vif.irq);

            irq_event = 1'b1;

            `uvm_info(
                "IRQ_MON",
                "IRQ asserted",
                UVM_LOW
            )

            //------------------------------------------------
            // Publish IRQ event
            //------------------------------------------------
            irq_ap.write(irq_event);

        end

    endtask

endclass
