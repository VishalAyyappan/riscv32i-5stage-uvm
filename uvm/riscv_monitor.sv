// riscv_monitor.sv
`timescale 1ns/1ps
import uvm_pkg::*;
`include "uvm_macros.svh"

class riscv_monitor extends uvm_monitor;
  `uvm_component_utils(riscv_monitor)

  virtual riscv_if vif;
  uvm_analysis_port #(riscv_instr_item) item_collected_port;

  function new(string name = "riscv_monitor", uvm_component parent = null);
    super.new(name, parent);
    item_collected_port = new("item_collected_port", this);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    if (!uvm_config_db#(virtual riscv_if)::get(this, "", "vif", vif))
      `uvm_fatal("NO_VIF", "Monitor: virtual interface not found")
  endfunction

  task run_phase(uvm_phase phase);
    riscv_instr_item item;
    logic [31:0] prev_pc = 32'hFFFF_FFFF;

    // Wait for reset to deassert (prog_loaded asserted -> rst_n deasserted)
    @(posedge vif.rst_n);

    forever begin
      // Sample at posedge. The interface async ROM continuously drives
      // imem_rdata from the imem array, so at posedge imem_rdata is valid.
      @(posedge vif.clk);

      if (!vif.rst_n)                       continue; // reset re-asserted
      if (vif.imem_addr === prev_pc)        continue; // stall (PC not advanced)
      if (vif.imem_rdata === 32'h0000_0013) continue; // NOP / flush bubble

      prev_pc = vif.imem_addr;

      item = riscv_instr_item::type_id::create("mon_item");
      item.instr  = vif.imem_rdata;
      item.opcode = vif.imem_rdata[6:0];
      item.funct3 = vif.imem_rdata[14:12];
      item.funct7 = vif.imem_rdata[31:25];
      item.rs1    = vif.imem_rdata[19:15];
      item.rs2    = vif.imem_rdata[24:20];
      item.rd     = vif.imem_rdata[11:7];

      `uvm_info("MON",
        $sformatf("PC=%0h instr=%08h op=%07b", vif.imem_addr, item.instr, item.opcode),
        UVM_HIGH)

      item_collected_port.write(item);
    end
  endtask
endclass
