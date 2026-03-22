`timescale 1ns/1ps
// riscv_memory.sv
import riscv_pkg::*;

module riscv_memory (
  input  logic        clk,
  input  logic        rst_n,
  
  // Pipeline Inputs from EX/MEM
  input  logic [31:0] ex_mem_alu_result,
  input  logic [31:0] ex_mem_write_data,
  input  logic [4:0]  ex_mem_rd_addr,
  input  logic [31:0] ex_mem_pc_plus4,
  input  logic [31:0] ex_mem_imm,
  input  control_signals_t ex_mem_ctrl,
  
  // To Data Memory interface
  output logic        dmem_we,
  output logic        dmem_re,
  output logic [31:0] dmem_addr,
  output logic [31:0] dmem_wdata,
  output logic [2:0]  dmem_size,
  input  logic [31:0] dmem_rdata, // From Data Memory
  
  // MEM/WB Pipeline Outputs
  output logic [31:0] mem_wb_alu_result,
  output logic [31:0] mem_wb_dmem_data,
  output logic [4:0]  mem_wb_rd_addr,
  output logic [31:0] mem_wb_pc_plus4,
  output logic [31:0] mem_wb_imm,
  output control_signals_t mem_wb_ctrl
);

  assign dmem_re    = ex_mem_ctrl.mem_read;
  assign dmem_we    = ex_mem_ctrl.mem_write;
  assign dmem_addr  = ex_mem_alu_result;
  assign dmem_wdata = ex_mem_write_data;
  assign dmem_size  = ex_mem_ctrl.mem_size;

  // Sign/Zero extension handling
  logic [31:0] formatted_rdata;
  logic [7:0]  byte_data;
  logic [15:0] half_data;

  // Extraction based on bottom bits of address.
  always_comb begin
    byte_data = (ex_mem_alu_result[1:0] == 2'b00) ? dmem_rdata[7:0]   :
                (ex_mem_alu_result[1:0] == 2'b01) ? dmem_rdata[15:8]  :
                (ex_mem_alu_result[1:0] == 2'b10) ? dmem_rdata[23:16] : dmem_rdata[31:24];
                
    half_data = (ex_mem_alu_result[1] == 1'b0)    ? dmem_rdata[15:0]  : dmem_rdata[31:16];

    case (ex_mem_ctrl.mem_size)
      3'b000: formatted_rdata = {{24{byte_data[7]}}, byte_data}; // LB
      3'b001: formatted_rdata = {{16{half_data[15]}}, half_data}; // LH
      3'b010: formatted_rdata = dmem_rdata;                       // LW
      3'b100: formatted_rdata = {24'b0, byte_data};               // LBU
      3'b101: formatted_rdata = {16'b0, half_data};               // LHU
      default: formatted_rdata = dmem_rdata;
    endcase
  end

  // MEM/WB Pipeline Register
  always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      mem_wb_alu_result <= 0;
      mem_wb_dmem_data  <= 0;
      mem_wb_rd_addr    <= 0;
      mem_wb_pc_plus4   <= 0;
      mem_wb_imm        <= 0;
      mem_wb_ctrl       <= '0;
    end else begin
      mem_wb_alu_result <= ex_mem_alu_result;
      mem_wb_dmem_data  <= formatted_rdata;   
      mem_wb_rd_addr    <= ex_mem_rd_addr;
      mem_wb_pc_plus4   <= ex_mem_pc_plus4;
      mem_wb_imm        <= ex_mem_imm;
      mem_wb_ctrl       <= ex_mem_ctrl;
    end
  end

endmodule
