// riscv_instr_item.sv
import uvm_pkg::*;
`include "uvm_macros.svh"

class riscv_instr_item extends uvm_sequence_item;

  rand bit [6:0]  opcode;
  rand bit [2:0]  funct3;
  rand bit [6:0]  funct7;
  rand bit [4:0]  rs1;
  rand bit [4:0]  rs2;
  rand bit [4:0]  rd;
  rand bit [31:0] imm;

  bit [31:0] instr; // Final assembled instruction word

  typedef enum bit [2:0] {R_TYPE, I_ARITH, I_LOAD, S_TYPE, B_TYPE, U_TYPE, J_TYPE} instr_type_e;
  rand instr_type_e instr_type;

  `uvm_object_utils_begin(riscv_instr_item)
    `uvm_field_int(opcode,     UVM_ALL_ON)
    `uvm_field_int(funct3,     UVM_ALL_ON)
    `uvm_field_int(funct7,     UVM_ALL_ON)
    `uvm_field_int(rs1,        UVM_ALL_ON)
    `uvm_field_int(rs2,        UVM_ALL_ON)
    `uvm_field_int(rd,         UVM_ALL_ON)
    `uvm_field_int(imm,        UVM_ALL_ON)
    `uvm_field_int(instr,      UVM_ALL_ON)
    `uvm_field_enum(instr_type_e, instr_type, UVM_ALL_ON)
  `uvm_object_utils_end

  function new(string name = "riscv_instr_item");
    super.new(name);
  endfunction

  // ------------------------------------------------------------------
  // Type distribution: heavily favour arithmetic so PC stays sequential
  // ------------------------------------------------------------------
  constraint instr_type_c {
    instr_type dist {
      R_TYPE  := 35,
      I_ARITH := 35,
      I_LOAD  := 10,
      S_TYPE  := 10,
      B_TYPE  :=  5,   // small weight to avoid runaway PC
      U_TYPE  :=  3,
      J_TYPE  :=  2    // very rare, small offset constrained below
    };
  }

  // Opcode per type
  constraint valid_opcodes_c {
    if (instr_type == R_TYPE)   opcode == 7'b011_0011;
    if (instr_type == I_ARITH)  opcode == 7'b001_0011;  // OP-IMM
    if (instr_type == I_LOAD)   opcode == 7'b000_0011;  // LOAD
    if (instr_type == S_TYPE)   opcode == 7'b010_0011;  // STORE
    if (instr_type == B_TYPE)   opcode == 7'b110_0011;  // BRANCH
    if (instr_type == U_TYPE)   opcode inside {7'b011_0111, 7'b001_0111}; // LUI/AUIPC
    if (instr_type == J_TYPE)   opcode == 7'b110_1111;  // JAL only (no JALR)
  }

  // Valid funct3/funct7 for R-type
  constraint valid_r_type_c {
    if (instr_type == R_TYPE) {
      funct3 inside {3'b000, 3'b001, 3'b010, 3'b011,
                     3'b100, 3'b101, 3'b110, 3'b111};
      if (funct3 == 3'b000 || funct3 == 3'b101)
        funct7 inside {7'b000_0000, 7'b010_0000};
      else
        funct7 == 7'b000_0000;
    }
    if (instr_type != R_TYPE) funct7 == 7'b000_0000;
  }

  // Valid funct3 for I-arith (shift uses only lower 5 bits of imm)
  constraint valid_i_arith_c {
    if (instr_type == I_ARITH) {
      funct3 inside {3'b000, 3'b010, 3'b011, 3'b100,
                     3'b110, 3'b111, 3'b001, 3'b101};
    }
  }

  // Loads: use word (LW) or byte ops; access very small offsets
  constraint load_c {
    if (instr_type == I_LOAD) {
      funct3 inside {3'b000, 3'b001, 3'b010, 3'b100, 3'b101};
      imm[31:5] == 0;   // offset 0..31, stays in data region
    }
  }

  // Stores: mirror load constraints
  constraint store_c {
    if (instr_type == S_TYPE) {
      funct3 inside {3'b000, 3'b001, 3'b010};
      imm[31:5] == 0;
    }
  }

  // KEY FIX: Branches use only small POSITIVE offsets (2-30 bytes forward)
  // This keeps the PC inside [0, program_end] when branches are taken.
  constraint branch_c {
    if (instr_type == B_TYPE) {
      funct3 inside {3'b000, 3'b001, 3'b100, 3'b101, 3'b110, 3'b111};
      // imm for B-type: bits [12:1] are the offset, bit[0] always 0
      // Constrain to forward jumps of 2..30 instructions (4..120 bytes)
      imm[31:13] == 0;         // upper bits zero  -> positive small offset
      imm[12]    == 0;         // sign bit 0 (forward)
      imm[11:1]  inside {[2:60]}; // 4..120 bytes forward
      imm[0]     == 0;
    }
  }

  // KEY FIX: JAL uses only small positive offsets so it stays in range
  constraint jal_c {
    if (instr_type == J_TYPE) {
      // imm for J-type: bits [20:1] are the offset
      imm[31:21] == 0;
      imm[20]    == 0;         // forward jump only
      imm[19:1]  inside {[2:50]}; // small positive offset
      imm[0]     == 0;
    }
  }

  // Never write to x0
  constraint no_zero_rd_c {
    if (instr_type inside {R_TYPE, I_ARITH, I_LOAD, U_TYPE, J_TYPE})
      rd != 5'd0;
  }

  function void post_randomize();
    case (instr_type)
      R_TYPE:  instr = {funct7, rs2, rs1, funct3, rd, opcode};
      I_ARITH: begin
        if (funct3 == 3'b001 || funct3 == 3'b101)
          instr = {funct7, imm[4:0], rs1, funct3, rd, opcode}; // SLLI/SRLI/SRAI
        else
          instr = {imm[11:0], rs1, funct3, rd, opcode};
      end
      I_LOAD:  instr = {imm[11:0], rs1, funct3, rd, opcode};
      S_TYPE:  instr = {imm[11:5], rs2, rs1, funct3, imm[4:0], opcode};
      B_TYPE:  instr = {imm[12], imm[10:5], rs2, rs1, funct3,
                        imm[4:1], imm[11], opcode};
      U_TYPE:  instr = {imm[31:12], rd, opcode};
      J_TYPE:  instr = {imm[20], imm[10:1], imm[11], imm[19:12], rd, opcode};
      default: instr = 32'h0000_0013; // NOP fallback
    endcase
  endfunction

endclass
