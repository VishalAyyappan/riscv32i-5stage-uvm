// riscv_env.sv

class riscv_env extends uvm_env;
  `uvm_component_utils(riscv_env)

  riscv_agent      agent;
  riscv_scoreboard scb;
  riscv_coverage   cov;

  function new(string name = "riscv_env", uvm_component parent = null);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    agent = riscv_agent::type_id::create("agent", this);
    scb   = riscv_scoreboard::type_id::create("scb", this);
    cov   = riscv_coverage::type_id::create("cov", this);
  endfunction

  function void connect_phase(uvm_phase phase);
    super.connect_phase(phase);
    agent.mon.item_collected_port.connect(scb.item_collected_export);
    agent.mon.item_collected_port.connect(cov.analysis_export);
  endfunction
  
endclass
