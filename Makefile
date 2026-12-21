# Reproduce everything from the command line.
#   make sim        Icarus Verilog: core (2904 vectors), board wrapper, both UART harnesses
#   make vectors    regenerate golden vectors (Octave/MATLAB model) into vectors/
#   make analysis   Octave: every analytical number in the paper -> results/
#   make check      Octave: compare against the published numbers (exit 1 on any FAIL)
#   make figures    Python: PNG figures in docs/images
#   make mock       host script against a software FPGA (no board needed)
#   make negtest    corrupt one golden word and confirm the testbench catches it
#   make all        sim + check + mock
IVERILOG ?= iverilog
VVP      ?= vvp
OCTAVE   ?= octave --no-gui --quiet
PYTHON   ?= python3
BUILD    := build
RTL      := rtl
SIM      := sim

.PHONY: prep all sim sim-core sim-top sim-uart sim-uart1 negtest vectors analysis check figures mock clean

all: sim check mock

prep:
	@mkdir -p $(BUILD)
	@cp vectors/*.hex $(BUILD)/
	@rm -f $(BUILD)/sim.log

sim: sim-core sim-top sim-uart sim-uart1

sim-core: prep
	@for B in 3 4 5 6; do \
	  $(IVERILOG) -g2012 -P tb_beam_ctrl.B=$$B -o $(BUILD)/sim_core_B$$B $(SIM)/tb_beam_ctrl.v $(RTL)/beam_ctrl.v || exit 1; \
	  (cd $(BUILD) && $(VVP) -n sim_core_B$$B) | grep -E "vectors|FATAL" | tee -a $(BUILD)/sim.log; \
	done
	@! grep -q FAIL $(BUILD)/sim.log

sim-top: prep
	$(IVERILOG) -g2012 -o $(BUILD)/sim_top $(SIM)/tb_top.v $(RTL)/beam_top.v $(RTL)/beam_ctrl.v
	cd $(BUILD) && $(VVP) -n sim_top | grep frame

sim-uart: prep
	$(IVERILOG) -g2012 -o $(BUILD)/sim_uart $(SIM)/tb_uart_top.v $(RTL)/uart_top.v $(RTL)/uart_rx.v $(RTL)/uart_tx.v $(RTL)/beam_ctrl.v
	cd $(BUILD) && $(VVP) -n sim_uart | grep -E "vectors|MISMATCH" | tee -a sim.log
	@! grep -q FAIL $(BUILD)/sim.log

sim-uart1: prep
	@for B in 3 4 5 6; do \
	  $(IVERILOG) -g2012 -P tb_uart_top1.BT=$$B -o $(BUILD)/sim_uart1_B$$B $(SIM)/tb_uart_top1.v $(RTL)/uart_top1.v $(RTL)/uart_rx.v $(RTL)/uart_tx.v $(RTL)/beam_ctrl.v || exit 1; \
	  (cd $(BUILD) && $(VVP) -n sim_uart1_B$$B) | grep -E "vectors|MISMATCH" | sed "s/^/uart_top1 B=$$B: /" | tee -a $(BUILD)/sim.log; \
	done
	@! grep -q FAIL $(BUILD)/sim.log

negtest:
	mkdir -p $(BUILD)/neg
	sed '7s/ [0-9A-F]* \([0-9A-F]*\)$$/ 00000000000000000000 \1/' vectors/golden_B5.hex > $(BUILD)/neg/golden_B5.hex
	$(IVERILOG) -g2012 -P tb_beam_ctrl.B=5 -o $(BUILD)/neg/sim $(SIM)/tb_beam_ctrl.v $(RTL)/beam_ctrl.v
	cd $(BUILD)/neg && $(VVP) -n sim | grep vectors | tee result.txt
	@grep -q "FAIL" $(BUILD)/neg/result.txt && echo "negative test OK: the corrupted vector was caught"

vectors:
	cd matlab && $(OCTAVE) --eval "export_golden_vectors"

analysis:
	cd matlab && $(OCTAVE) --eval "R = paa_analysis; print_summary(1, R); acc_width_study;"

check:
	cd matlab && $(OCTAVE) --eval "check_paper_numbers;"

figures:
	$(PYTHON) python/make_figures.py

mock:
	$(PYTHON) host/mock_fpga_test.py

clean:
	rm -rf $(BUILD)
