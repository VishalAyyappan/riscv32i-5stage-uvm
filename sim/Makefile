# Makefile for Cadence Xcelium
# Run `make run_batch` for batch simulation or `make run_gui` to open SimVision

RTL_DIR = ../rtl
UVM_DIR = ../uvm

RTL_FILES = \
	$(RTL_DIR)/riscv_pkg.sv \
	$(RTL_DIR)/riscv_fetch.sv \
	$(RTL_DIR)/riscv_decode.sv \
	$(RTL_DIR)/riscv_execute.sv \
	$(RTL_DIR)/riscv_memory.sv \
	$(RTL_DIR)/riscv_writeback.sv \
	$(RTL_DIR)/riscv_hazard_unit.sv \
	$(RTL_DIR)/riscv_forwarding_unit.sv \
	$(RTL_DIR)/riscv_core.sv

UVM_FILES = \
	$(UVM_DIR)/riscv_if.sv \
	$(UVM_DIR)/riscv_uvm_pkg.sv \
	$(UVM_DIR)/tb_top.sv

INCDIRS = -incdir $(UVM_DIR)

# Cadence Xcelium execution command (xrun)
# -sv: SystemVerilog compilation
# -uvm: Enable UVM
# -access +rwc: Enable read/write/connectivity access for probing
# -coverage all -covoverwrite: Enable 100% coverage collection and overwrite DBs
XRUN_OPTS = -sv -uvm -access +rwc -coverage all -covoverwrite $(INCDIRS)
XRUN_GUI_OPTS = -gui

.PHONY: compile run_batch run_gui clean cm_view

compile:
	xrun -c $(XRUN_OPTS) $(RTL_FILES) $(UVM_FILES)

run_batch:
	xrun $(XRUN_OPTS) $(RTL_FILES) $(UVM_FILES)

run_gui:
	xrun $(XRUN_OPTS) $(XRUN_GUI_OPTS) $(RTL_FILES) $(UVM_FILES)

cm_view:
	imc -gui -load cov_work/scope/test_sv&

clean:
	rm -rf INCA_libs xcelium.d xrun.history xrun.log waves.shm dump.vcd cov_work .simvision
