// riscv_scoreboard.sv
`timescale 1ns/1ps
import uvm_pkg::*;
`include "uvm_macros.svh"

class riscv_scoreboard extends uvm_scoreboard;
  `uvm_component_utils(riscv_scoreboard)

  uvm_analysis_export #(riscv_instr_item) item_collected_export;
  uvm_tlm_analysis_fifo #(riscv_instr_item) item_collected_fifo;

  // Counters per instruction type
  int unsigned r_count   = 0;
  int unsigned i_count   = 0;
  int unsigned load_count   = 0;
  int unsigned store_count  = 0;
  int unsigned branch_count = 0;
  int unsigned u_count   = 0;
  int unsigned jal_count = 0;
  int unsigned total     = 0;

  function new(string name = "riscv_scoreboard", uvm_component parent = null);
    super.new(name, parent);
    item_collected_export = new("item_collected_export", this);
    item_collected_fifo   = new("item_collected_fifo",   this);
  endfunction

  function void connect_phase(uvm_phase phase);
    item_collected_export.connect(item_collected_fifo.analysis_export);
  endfunction

  task run_phase(uvm_phase phase);
    riscv_instr_item item;
    forever begin
      item_collected_fifo.get(item);
      total++;

      case (item.opcode)
        7'b011_0011: r_count++;       // R-type
        7'b001_0011: i_count++;       // OP-IMM
        7'b000_0011: load_count++;    // LOAD
        7'b010_0011: store_count++;   // STORE
        7'b110_0011: branch_count++;  // BRANCH
        7'b011_0111,
        7'b001_0111: u_count++;       // LUI / AUIPC
        7'b110_1111: jal_count++;     // JAL
      endcase

      if (total % 100 == 0)
        `uvm_info("SCB",
          $sformatf("Progress: %0d instructions executed", total), UVM_LOW)
    end
  endtask

  function void report_phase(uvm_phase phase);
    super.report_phase(phase);
    `uvm_info("SCB", "====== SCOREBOARD FINAL REPORT ======", UVM_NONE)
    `uvm_info("SCB", $sformatf("  R-type  (ALU reg-reg) : %0d", r_count),      UVM_NONE)
    `uvm_info("SCB", $sformatf("  I-type  (ALU imm    ) : %0d", i_count),      UVM_NONE)
    `uvm_info("SCB", $sformatf("  LOAD                  : %0d", load_count),   UVM_NONE)
    `uvm_info("SCB", $sformatf("  STORE                 : %0d", store_count),  UVM_NONE)
    `uvm_info("SCB", $sformatf("  BRANCH                : %0d", branch_count), UVM_NONE)
    `uvm_info("SCB", $sformatf("  U-type (LUI/AUIPC)    : %0d", u_count),      UVM_NONE)
    `uvm_info("SCB", $sformatf("  JAL                   : %0d", jal_count),    UVM_NONE)
    `uvm_info("SCB", $sformatf("  TOTAL instructions    : %0d", total),        UVM_NONE)
    `uvm_info("SCB", "=====================================", UVM_NONE)
  endfunction

endclass
