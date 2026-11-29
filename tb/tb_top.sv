
module tb_top;

    // imports UVM and the project package
    import uvm_pkg::*;
    import dpu_tb_pkg::*;

    logic pclk;

    //--------------------------------------------------------
    // Physical APB Interface Creation
    //--------------------------------------------------------
    apb_if apb_vif(pclk);

    //--------------------------------------------------------
    // Connects APB interface to DUT
    //--------------------------------------------------------
    dpu_top dut (
      .pclk      (pclk),
      .preset_n  (apb_vif.preset_n),

      .psel      (apb_vif.psel),
      .penable   (apb_vif.penable),
      .pwrite    (apb_vif.pwrite),
      .paddr     (apb_vif.paddr),
      .pwdata    (apb_vif.pwdata),

      .prdata    (apb_vif.prdata),
      .pready    (apb_vif.pready),
      .pslverr   (apb_vif.pslverr),

      .irq       (apb_vif.irq)
    );

    //--------------------------------------------------------
    // Clock Generation
    //--------------------------------------------------------
    initial begin
      pclk = 1'b0;
      forever #5 pclk = ~pclk;
    end

    //--------------------------------------------------------
    // Reset Logic
    //--------------------------------------------------------
    initial begin

      apb_vif.preset_n = 1'b0;
      $display("[TB] Reset asserted at %0t", $time);

      repeat (5)
        @(posedge pclk);
      apb_vif.preset_n = 1'b1;
      $display("[TB] Reset deasserted at %0t", $time);

    end

    //--------------------------------------------------------
    // UVM - puts virtual interface into config_db
    //--------------------------------------------------------
    initial begin
      uvm_config_db#(virtual apb_if)::set(null,"*", "vif", apb_vif);
    end

    //--------------------------------------------------------
    // calls run_test()
    //--------------------------------------------------------
    initial begin
      run_test();    // starts the UVM test selected by +UVM_TESTNAME=<test_name>
    end

    //--------------------------------------------------------
    // FSDB
    //--------------------------------------------------------
    initial begin

      string fsdb_file;

      // Enable waveform dumping only when +WAVES is provided
      if ($test$plusargs("WAVES")) begin

          if (!$value$plusargs("FSDB_FILE=%s", fsdb_file))
              fsdb_file = "waves/dpu.fsdb";

          $display("[TB] Wave dumping ENABLED");
          $display("[TB] FSDB file = %s", fsdb_file);

          $fsdbDumpfile(fsdb_file);
          $fsdbDumpvars(0, tb_top);

      end
      else begin

          $display("[TB] Wave dumping DISABLED");

      end

    end

endmodule
