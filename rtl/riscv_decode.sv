`timescale 1ns/1ps
// riscv_decode.sv
// Instruction Decode Stage
import riscv_pkg::*;

module riscv_decode (
  input  logic        clk,
  input  logic        rst_n,
  
  input  logic [31:0] if_id_pc,
  input  logic [31:0] if_id_pc_plus4,
  input  logic [31:0] if_id_instr,
  
  // From Writeback
  input  logic        we_w,
  input  logic [4:0]  rd_w,
  input  logic [31:0] result_w,
  
  // Hazard control
  input  logic        stall_d,
  input  logic        flush_e,
  
  // ID/EX Pipeline Register Outputs
  output logic [31:0] id_ex_pc,
  output logic [31:0] id_ex_pc_plus4,
  output logic [31:0] id_ex_rs1_data,
  output logic [31:0] id_ex_rs2_data,
  output logic [31:0] id_ex_imm,
  output logic [4:0]  id_ex_rs1_addr,
  output logic [4:0]  id_ex_rs2_addr,
  output logic [4:0]  id_ex_rd_addr,
  output control_signals_t id_ex_ctrl,
  output branch_op_t  id_ex_br_op
);

  logic [6:0] opcode;
  logic [2:0] funct3;
  logic [6:0] funct7;
  logic [4:0] rs1, rs2, rd;
  logic [31:0] imm_ext;
  control_signals_t ctrl;

  // Extract fields
  assign opcode = if_id_instr[6:0];
  assign rd     = if_id_instr[11:7];
  assign funct3 = if_id_instr[14:12];
  assign rs1    = if_id_instr[19:15];
  assign rs2    = if_id_instr[24:20];
  assign funct7 = if_id_instr[31:25];

  // Register File
  logic [31:0] reg_file [0:31];
  logic [31:0] rs1_data, rs2_data;

  always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      for (int i=0; i<32; i++) reg_file[i] <= 0;
    end else if (we_w && rd_w != 0) begin
      reg_file[rd_w] <= result_w;
    end
  end

  // Read ports (with internal forwarding for WB->ID)
  assign rs1_data = (rs1 == 0) ? 32'b0 : ((we_w && rs1 == rd_w) ? result_w : reg_file[rs1]);
  assign rs2_data = (rs2 == 0) ? 32'b0 : ((we_w && rs2 == rd_w) ? result_w : reg_file[rs2]);

  // Immediate Gen
  always_comb begin
    case (opcode)
      OP_LOAD, OP_OP_IMM, OP_JALR: // I-type
        imm_ext = {{20{if_id_instr[31]}}, if_id_instr[31:20]};
      OP_STORE: // S-type
        imm_ext = {{20{if_id_instr[31]}}, if_id_instr[31:25], if_id_instr[11:7]};
      OP_BRANCH: // B-type
        imm_ext = {{20{if_id_instr[31]}}, if_id_instr[7], if_id_instr[30:25], if_id_instr[11:8], 1'b0};
      OP_JAL: // J-type
        imm_ext = {{12{if_id_instr[31]}}, if_id_instr[19:12], if_id_instr[20], if_id_instr[30:21], 1'b0};
      OP_LUI, OP_AUIPC: // U-type
        imm_ext = {if_id_instr[31:12], 12'b0};
      default: imm_ext = 32'b0;
    endcase
  end

  // Control Unit
  always_comb begin
    // Defaults
    ctrl.reg_write = 1'b0;
    ctrl.result_src = 2'b00;
    ctrl.mem_write = 1'b0;
    ctrl.mem_read = 1'b0;
    ctrl.mem_size = 3'b000;
    ctrl.jump = 2'b00;
    ctrl.branch = 1'b0;
    ctrl.alu_src_b = 1'b0;
    ctrl.alu_src_a = 1'b0;
    ctrl.alu_control = ALU_ADD;

    case (opcode)
      OP_OP_IMM: begin
        ctrl.reg_write = 1'b1;
        ctrl.alu_src_b = 1'b1;
        case (funct3)
          3'b000: ctrl.alu_control = ALU_ADD;
          3'b010: ctrl.alu_control = ALU_SLT;
          3'b011: ctrl.alu_control = ALU_SLTU;
          3'b100: ctrl.alu_control = ALU_XOR;
          3'b110: ctrl.alu_control = ALU_OR;
          3'b111: ctrl.alu_control = ALU_AND;
          3'b001: ctrl.alu_control = ALU_SLL;
          3'b101: ctrl.alu_control = (funct7[5]) ? ALU_SRA : ALU_SRL;
        endcase
      end
      OP_OP: begin
        ctrl.reg_write = 1'b1;
        case (funct3)
          3'b000: ctrl.alu_control = (funct7[5]) ? ALU_SUB : ALU_ADD;
          3'b010: ctrl.alu_control = ALU_SLT;
          3'b011: ctrl.alu_control = ALU_SLTU;
          3'b100: ctrl.alu_control = ALU_XOR;
          3'b110: ctrl.alu_control = ALU_OR;
          3'b111: ctrl.alu_control = ALU_AND;
          3'b001: ctrl.alu_control = ALU_SLL;
          3'b101: ctrl.alu_control = (funct7[5]) ? ALU_SRA : ALU_SRL;
        endcase
      end
      OP_LOAD: begin
        ctrl.reg_write = 1'b1;
        ctrl.result_src = 2'b01;
        ctrl.mem_read = 1'b1;
        ctrl.alu_src_b = 1'b1;
        ctrl.alu_control = ALU_ADD;
        ctrl.mem_size = funct3;
      end
      OP_STORE: begin
        ctrl.mem_write = 1'b1;
        ctrl.alu_src_b = 1'b1;
        ctrl.alu_control = ALU_ADD;
        ctrl.mem_size = funct3;
      end
      OP_BRANCH: begin
        ctrl.branch = 1'b1;
      end
      OP_LUI: begin
        ctrl.reg_write = 1'b1;
        ctrl.result_src = 2'b11; // Imm
      end
      OP_AUIPC: begin
        ctrl.reg_write = 1'b1;
        ctrl.alu_src_b = 1'b1; // Imm
        ctrl.alu_src_a = 1'b1; // PC
        ctrl.alu_control = ALU_ADD;
      end
      OP_JAL: begin
        ctrl.reg_write = 1'b1;
        ctrl.result_src = 2'b10; // PC+4
        ctrl.jump = 2'b01;
      end
      OP_JALR: begin
        ctrl.reg_write = 1'b1;
        ctrl.result_src = 2'b10; // PC+4
        ctrl.jump = 2'b10;
        ctrl.alu_src_b = 1'b1;
        ctrl.alu_control = ALU_ADD;
      end
    endcase
  end

  // ID/EX Pipeline Register
  always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      id_ex_pc       <= 0;
      id_ex_pc_plus4 <= 0;
      id_ex_rs1_data <= 0;
      id_ex_rs2_data <= 0;
      id_ex_imm      <= 0;
      id_ex_rs1_addr <= 0;
      id_ex_rs2_addr <= 0;
      id_ex_rd_addr  <= 0;
      id_ex_ctrl     <= '0;
      id_ex_br_op    <= BR_BEQ;
    end else if (flush_e) begin
      id_ex_pc       <= 0;
      id_ex_pc_plus4 <= 0;
      id_ex_rs1_data <= 0;
      id_ex_rs2_data <= 0;
      id_ex_imm      <= 0;
      id_ex_rs1_addr <= 0;
      id_ex_rs2_addr <= 0;
      id_ex_rd_addr  <= 0;
      id_ex_ctrl     <= '0;
      id_ex_br_op    <= BR_BEQ;
    end else if (!stall_d) begin
      id_ex_pc       <= if_id_pc;
      id_ex_pc_plus4 <= if_id_pc_plus4;
      id_ex_rs1_data <= rs1_data;
      id_ex_rs2_data <= rs2_data;
      id_ex_imm      <= imm_ext;
      id_ex_rs1_addr <= rs1;
      id_ex_rs2_addr <= rs2;
      id_ex_rd_addr  <= rd;
      id_ex_ctrl     <= ctrl;
      id_ex_br_op    <= branch_op_t'(funct3);
    end
  end

endmodule
