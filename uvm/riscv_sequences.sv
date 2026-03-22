// riscv_sequences.sv

class riscv_base_sequence extends uvm_sequence #(riscv_instr_item);
  `uvm_object_utils(riscv_base_sequence)

  function new(string name = "riscv_base_sequence");
    super.new(name);
  endfunction
  
  task body();
    riscv_instr_item item;
    
    `uvm_info("SEQ", "Starting random sequence of 1000 instructions", UVM_LOW)
    
    for(int i=0; i<1000; i++) begin
      item = riscv_instr_item::type_id::create("item");
      start_item(item);
      assert(item.randomize());
      finish_item(item);
    end
    
    `uvm_info("SEQ", "Sequence complete", UVM_LOW)
  endtask
endclass
