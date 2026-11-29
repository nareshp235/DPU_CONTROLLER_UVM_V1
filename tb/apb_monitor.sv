//============================================================
// File Name   : apb_monitor.sv
// Description : APB monitor for Mini DPU UVM environment
//
// Purpose:
// - Passively observes APB transfers
// - Reconstructs APB transactions from interface activity
// - Publishes transactions through analysis port
//============================================================

class apb_monitor extends uvm_monitor;

    `uvm_component_utils(apb_monitor)

    virtual apb_if vif;

    uvm_analysis_port #(apb_txn) ap;


    //========================================================
    // Constructor
    //========================================================
    function new(
        string name = "apb_monitor",
        uvm_component parent = null
    );

        super.new(name, parent);

        ap = new("ap", this);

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
                "APB_MON",
                "Unable to get virtual APB interface"
            )

        end

    endfunction


    //========================================================
    // Run Phase
    //========================================================
    task run_phase(uvm_phase phase);

        apb_txn tr;

        forever begin

            //------------------------------------------------
            // Sample APB bus on each clock
            //------------------------------------------------
            @(vif.mon_cb);


            //------------------------------------------------
            // Valid APB transfer completes when:
            //
            // PSEL    = 1
            // PENABLE = 1
            // PREADY  = 1
            //------------------------------------------------
            if (
                vif.mon_cb.psel    &&
                vif.mon_cb.penable &&
                vif.mon_cb.pready
            ) begin

                tr = apb_txn::type_id::create("tr");

                //------------------------------------------------
                // Common fields
                //------------------------------------------------
                tr.write  = vif.mon_cb.pwrite;
                tr.addr   = vif.mon_cb.paddr;
                tr.slverr = vif.mon_cb.pslverr;


                //------------------------------------------------
                // WRITE transaction
                //------------------------------------------------
                if (tr.write) begin

                    tr.data = vif.mon_cb.pwdata;

                    `uvm_info(
                        "APB_MON",
                        $sformatf(
                            "Observed WRITE addr=0x%04h data=0x%08h slverr=%0b",
                            tr.addr,
                            tr.data,
                            tr.slverr
                        ),
                        UVM_MEDIUM
                    )

                end


                //------------------------------------------------
                // READ transaction
                //------------------------------------------------
                else begin

                    tr.rdata = vif.mon_cb.prdata;

                    `uvm_info(
                        "APB_MON",
                        $sformatf(
                            "Observed READ addr=0x%04h rdata=0x%08h slverr=%0b",
                            tr.addr,
                            tr.rdata,
                            tr.slverr
                        ),
                        UVM_MEDIUM
                    )

                end


                //------------------------------------------------
                // Publish transaction
                //------------------------------------------------
                ap.write(tr);

            end

        end

    endtask

endclass
