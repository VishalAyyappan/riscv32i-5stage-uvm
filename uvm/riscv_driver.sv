// riscv_driver.sv
`timescale 1ns/1ps
import uvm_pkg::*;
`include "uvm_macros.svh"

class riscv_driver extends uvm_driver #(riscv_instr_item);
  `uvm_component_utils(riscv_driver)

  virtual riscv_if vif;
  logic [31:0] dmem [int]; // data memory model (associative)

  function new(string name = "riscv_driver", uvm_component parent = null);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    if (!uvm_config_db#(virtual riscv_if)::get(this, "", "vif", vif))
      `uvm_fatal("NO_VIF", "Driver: virtual interface not found")
  endfunction

  task run_phase(uvm_phase phase);
    // ---------- Phase 1: Pre-load instruction memory (reset is still asserted) ----------
    begin
      int unsigned word_idx = 0;
      vif.prog_loaded = 0;
      vif.dmem_rdata  = 32'h0;

      `uvm_info("DRV", "Pre-loading instruction memory ...", UVM_LOW)
      forever begin
        seq_item_port.get_next_item(req);
        vif.imem[word_idx] = req.instr; // write directly into interface array
        `uvm_info("DRV", $sformatf("imem[%0d] = %08h", word_idx, req.instr), UVM_HIGH)
        word_idx++;
        seq_item_port.item_done();
        // Once the sequence is exhausted, the forever loop will stall here
        // waiting for the next item – but the test drops objection, so this is fine.
        // break is not needed; we just stop getting items after 1000.
      end
    end
  endtask

endclass
