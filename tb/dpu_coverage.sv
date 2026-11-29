//============================================================
// File Name   : dpu_coverage.sv
// Description : Functional coverage model for Mini DPU.
//
// Purpose:
// - Observes DPU configuration through APB transactions.
// - Samples coverage when CTRL.START is written.
// - Measures address, length and valid/error scenarios.
//============================================================

class dpu_coverage extends uvm_subscriber #(apb_txn);

    `uvm_component_utils(dpu_coverage)

    //--------------------------------------------------------
    // Current programmed configuration
    //--------------------------------------------------------
    bit [7:0]  src_addr;
    bit [7:0]  dst_addr;
    bit [15:0] length;

    bit        invalid_config;

    //========================================================
    // DPU Configuration Covergroup
    //========================================================
    covergroup dpu_cfg_cg;

        option.per_instance = 1;

        //----------------------------------------------------
        // Source Address
        //----------------------------------------------------
        cp_src_addr : coverpoint src_addr {

            bins low  = {[0:63]};
            bins mid1 = {[64:127]};
            bins mid2 = {[128:191]};
            bins high = {[192:255]};

        }

        //----------------------------------------------------
        // Destination Address
        //----------------------------------------------------
        cp_dst_addr : coverpoint dst_addr {

            bins low  = {[0:63]};
            bins mid1 = {[64:127]};
            bins mid2 = {[128:191]};
            bins high = {[192:255]};

        }

        //----------------------------------------------------
        // Transfer Length
        //----------------------------------------------------
        cp_length : coverpoint length {

            bins len_zero   = {0};
            bins len_single = {1};
            bins len_2_4  = {[2:4]};
            bins len_5_16 = {[5:16]};
            bins len_17_255  = {[17:255]};

        }

        //----------------------------------------------------
        // Configuration validity
        //----------------------------------------------------
        cp_validity : coverpoint invalid_config {

            bins valid   = {0};
            bins invalid = {1};

        }

        //----------------------------------------------------
        // Cross Coverage
        //----------------------------------------------------
        src_dst_cross         : cross cp_src_addr, cp_dst_addr;
        length_validity_cross : cross cp_length, cp_validity;

    endgroup

    //========================================================
    // Constructor
    //========================================================
    function new(string name = "dpu_coverage", uvm_component parent = null);
      super.new(name, parent);
      dpu_cfg_cg = new();
    endfunction

    //========================================================
    // Analysis Write
    //========================================================
    function void write(apb_txn t);

      //----------------------------------------------------
      // Only interested in APB writes
      //----------------------------------------------------
      if (!t.write)
          return;

      case (t.addr)

          `SRC_ADDR_REG_ADDR : src_addr = t.data[7:0];
          `DST_ADDR_REG_ADDR : dst_addr = t.data[7:0];
          `LENGTH_REG_ADDR   : length = t.data[15:0];

          //------------------------------------------------
          // Sample complete configuration at START
          //------------------------------------------------
          `CTRL_REG_ADDR: begin
              if (t.data[0]) begin
                  invalid_config = (length == 0) || ((int'(src_addr) + int'(length)) > `SRAM_DEPTH) || ((int'(dst_addr) + int'(length)) > `SRAM_DEPTH);
                  dpu_cfg_cg.sample();
                  `uvm_info("DPU_COV", $sformatf("Sampled SRC=%0d DST=%0d LEN=%0d INVALID=%0b", src_addr, dst_addr, length, invalid_config), UVM_HIGH)
              end
          end

          default: begin
          end

      endcase

    endfunction

endclass
