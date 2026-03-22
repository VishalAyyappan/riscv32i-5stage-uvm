`timescale 1ns/1ps
// riscv_hazard_unit.sv
import riscv_pkg::*;

module riscv_hazard_unit (
  // ID Stage inputs
  input  logic [4:0] rs1_d,
  input  logic [4:0] rs2_d,
  
  // EX Stage inputs
  input  logic [4:0] rd_e,
  input  control_signals_t ctrl_e,
  input  logic       pc_src_e, // Branch taken or Jump in EX
  
  // Pipeline Controls
  output logic stall_f,
  output logic stall_d,
  output logic flush_d,
  output logic flush_e
);

  logic lw_stall;

  // Load-Use Data Hazard Detection
  // If instruction in EX is a Load (mem_read is 1) and its destination register
  // is needed by the instruction in ID stage.
  always_comb begin
    lw_stall = 1'b0;
    if (ctrl_e.mem_read) begin
      if ((rd_e == rs1_d) || (rd_e == rs2_d)) begin
        if (rd_e != 0) begin
          lw_stall = 1'b1;
        end
      end
    end
  end

  // Control Hazard Detection (Branch/Jump resolution in EX stage)
  // If a branch is taken or jump happens, we must flush the IF/ID and ID/EX registers
  // because we fetched the wrong instructions.
  
  assign stall_f = lw_stall;
  assign stall_d = lw_stall;
  
  // Flush ID if we branched/jumped (pc_src_e is 1).
  assign flush_d = pc_src_e;
  
  // Flush EX if load-use hazard (to insert bubble) OR we branched/jumped.
  assign flush_e = lw_stall | pc_src_e;

endmodule
