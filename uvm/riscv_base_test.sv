// riscv_base_test.sv
`timescale 1ns/1ps
import uvm_pkg::*;
`include "uvm_macros.svh"

class riscv_base_test extends uvm_test;
  `uvm_component_utils(riscv_base_test)

  riscv_env env;
  int unsigned NUM_INSTRS = 1000;

  function new(string name = "riscv_base_test", uvm_component parent = null);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    env = riscv_env::type_id::create("env", this);
  endfunction

  task run_phase(uvm_phase phase);
    riscv_base_sequence seq;
    phase.raise_objection(this, "Test start");

    // ---------------------------------------------------------------
    // Phase 1: Load all 1000 instructions while reset is asserted.
    // The driver writes directly into the interface's imem[] array.
    // ---------------------------------------------------------------
    `uvm_info("TEST", $sformatf("Loading %0d instructions into IMEM (reset asserted)...", NUM_INSTRS), UVM_LOW)
    seq = riscv_base_sequence::type_id::create("seq");
    seq.start(env.agent.sqr);

    // ---------------------------------------------------------------
    // Phase 2: Signal tb_top that program is ready; tb_top deasserts reset.
    // ---------------------------------------------------------------
    env.agent.drv.vif.prog_loaded = 1;
    `uvm_info("TEST", "IMEM loaded - signalling reset deassert", UVM_LOW)

    // Wait for rst_n to go high (tb_top deasserts it on next posedge after prog_loaded)
    @(posedge env.agent.drv.vif.rst_n);
    `uvm_info("TEST", "Reset deasserted - CPU is now executing", UVM_LOW)

    // ---------------------------------------------------------------
    // Phase 3: Wait for all instructions + pipeline drain cycles.
    // Each instruction takes ~1 cycle; add 20 extra for pipeline stalls.
    // ---------------------------------------------------------------
    repeat (NUM_INSTRS + 20) @(posedge env.agent.drv.vif.clk);
    `uvm_info("TEST", "Pipeline drained - dropping objection", UVM_LOW)

    phase.drop_objection(this, "Test done");
  endtask

  function void report_phase(uvm_phase phase);
    uvm_report_server svr = uvm_report_server::get_server();
    super.report_phase(phase);
    if (svr.get_severity_count(UVM_FATAL) == 0 &&
        svr.get_severity_count(UVM_ERROR) == 0)
      `uvm_info("TEST", "*** TEST PASSED - 0 Errors, 0 Fatals ***", UVM_NONE)
    else
      `uvm_error("TEST", "*** TEST FAILED ***")
  endfunction

endclass
