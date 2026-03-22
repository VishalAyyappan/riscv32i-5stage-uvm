// riscv_coverage.sv

class riscv_coverage extends uvm_subscriber #(riscv_instr_item);
  `uvm_component_utils(riscv_coverage)

  riscv_instr_item tr;

  // Covergroup for instruction types and opcodes
  covergroup cg_instr;
    cp_opcode: coverpoint tr.opcode {
      bins load   = {7'b000_0011};
      bins store  = {7'b010_0011};
      bins branch = {7'b110_0011};
      bins jalr   = {7'b110_0111};
      bins jal    = {7'b110_1111};
      bins op_imm = {7'b001_0011};
      bins op     = {7'b011_0011};
      bins lui    = {7'b011_0111};
      bins auipc  = {7'b001_0111};
    }
    
    cp_rs1: coverpoint tr.rs1 {
      bins all_regs[] = {[0:31]};
    }
    
    cp_rs2: coverpoint tr.rs2 {
      bins all_regs[] = {[0:31]};
    }
    
    cp_rd: coverpoint tr.rd {
      bins all_regs[] = {[0:31]};
    }
    
    // Cross coverage to ensure every register is used with every type of operation
    cross_op_regs: cross cp_opcode, cp_rs1, cp_rd;
  endgroup

  function new(string name = "riscv_coverage", uvm_component parent = null);
    super.new(name, parent);
    cg_instr = new();
  endfunction

  function void write(riscv_instr_item t);
    tr = t;
    cg_instr.sample();
  endfunction

endclass
