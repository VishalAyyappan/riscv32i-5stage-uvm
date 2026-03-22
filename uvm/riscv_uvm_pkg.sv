`timescale 1ns/1ps
// riscv_uvm_pkg.sv
package riscv_uvm_pkg;
  import uvm_pkg::*;
  `include "uvm_macros.svh"
  
  import riscv_pkg::*;

  `include "riscv_instr_item.sv"
  `include "riscv_sequencer.sv"
  `include "riscv_driver.sv"
  `include "riscv_monitor.sv"
  `include "riscv_agent.sv"
  `include "riscv_scoreboard.sv"
  `include "riscv_coverage.sv"
  `include "riscv_env.sv"
  `include "riscv_sequences.sv"
  `include "riscv_base_test.sv"
endpackage
