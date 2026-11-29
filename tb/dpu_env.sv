//============================================================
// File Name   : dpu_env.sv
// Description : UVM environment for Mini DPU Controller
//
// Purpose:
// - Instantiates APB agent
// - Instantiates IRQ monitor
// - Instantiates DPU scoreboard
// - Connects monitor analysis ports to scoreboard
//============================================================

class dpu_env extends uvm_env;

    `uvm_component_utils(dpu_env)

    //--------------------------------------------------------
    // Environment Components
    //--------------------------------------------------------
    apb_agent      apb;
    irq_monitor    irq_mon;
    dpu_scoreboard sb;
    dpu_coverage   cov;

    //========================================================
    // Constructor
    //========================================================
    function new(string name = "dpu_env", uvm_component parent = null);
        super.new(name, parent);
    endfunction

    //========================================================
    // Build Phase
    //========================================================
    function void build_phase(uvm_phase phase);

      super.build_phase(phase);

      apb = apb_agent::type_id::create("apb", this);
      irq_mon = irq_monitor::type_id::create("irq_mon", this);
      sb = dpu_scoreboard::type_id::create("sb", this);
      cov = dpu_coverage::type_id::create("cov", this);

    endfunction

    //========================================================
    // Connect Phase
    //========================================================
    function void connect_phase(uvm_phase phase);

        super.connect_phase(phase);

        //----------------------------------------------------
        // APB monitor -> scoreboard
        //----------------------------------------------------
        apb.mon.ap.connect(sb.apb_imp);
	apb.mon.ap.connect(cov.analysis_export);

        //----------------------------------------------------
        // IRQ monitor -> scoreboard
        //----------------------------------------------------
        irq_mon.irq_ap.connect(sb.irq_imp);

    endfunction

endclass
