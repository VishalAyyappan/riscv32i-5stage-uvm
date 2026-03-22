`timescale 1ns/1ps
// riscv_forwarding_unit.sv
import riscv_pkg::*;

module riscv_forwarding_unit (
  // Source registers in EX stage
  input  logic [4:0] rs1_e,
  input  logic [4:0] rs2_e,
  
  // Dest register and control in MEM stage
  input  logic [4:0] rd_m,
  input  control_signals_t ctrl_m,
  
  // Dest register and control in WB stage
  input  logic [4:0] rd_w,
  input  control_signals_t ctrl_w,
  
  // Forwarding selectors
  output logic [1:0] forward_a,
  output logic [1:0] forward_b
);

  always_comb begin
    // Default: No forwarding (00)
    forward_a = 2'b00;
    forward_b = 2'b00;

    // Forwarding to ALU Src A
    if (ctrl_m.reg_write && (rd_m != 0) && (rd_m == rs1_e)) begin
      forward_a = 2'b10; // Forward from EX/MEM
    end else if (ctrl_w.reg_write && (rd_w != 0) && (rd_w == rs1_e)) begin
      forward_a = 2'b01; // Forward from MEM/WB
    end

    // Forwarding to ALU Src B
    if (ctrl_m.reg_write && (rd_m != 0) && (rd_m == rs2_e)) begin
      forward_b = 2'b10; // Forward from EX/MEM
    end else if (ctrl_w.reg_write && (rd_w != 0) && (rd_w == rs2_e)) begin
      forward_b = 2'b01; // Forward from MEM/WB
    end
  end

endmodule
