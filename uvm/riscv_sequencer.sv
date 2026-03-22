// riscv_sequencer.sv
// `include "riscv_instr_item.sv" is assumed to be included in pkg

class riscv_sequencer extends uvm_sequencer #(riscv_instr_item);
  `uvm_component_utils(riscv_sequencer)

  function new(string name = "riscv_sequencer", uvm_component parent = null);
    super.new(name, parent);
  endfunction
  
endclass
