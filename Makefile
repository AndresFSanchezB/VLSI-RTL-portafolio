# Run all testbenches with Icarus Verilog (iverilog 11+):
#   make sim        -> every project
#   make iir        -> one project (led, acc, alu, iir, iir_check, uart, apb, sync, alu16, apb_uart)
#   make clean
IVERILOG = iverilog -g2005 -Wall
BUILD    = build/sim

.PHONY: sim led acc alu iir iir_check uart apb sync alu16 apb_uart clean

sim: led acc alu iir iir_check uart apb sync alu16 apb_uart

$(BUILD):
	mkdir -p $(BUILD)

led: | $(BUILD)
	$(IVERILOG) -o $(BUILD)/led.vvp 01-led-shifter-fpga/rtl/*.v 01-led-shifter-fpga/sim/xilinx_debug_stubs.v 01-led-shifter-fpga/tb/tb_top.v
	cd $(BUILD) && vvp -n led.vvp

acc: | $(BUILD)
	$(IVERILOG) -o $(BUILD)/acc.vvp 02-accumulator/rtl/acc.v 02-accumulator/tb/tb_acc.v
	cd $(BUILD) && vvp -n acc.vvp

alu: | $(BUILD)
	$(IVERILOG) -o $(BUILD)/alu.vvp 03-alu-4op/rtl/mux_op.v 03-alu-4op/tb/tb_mux_op.v
	cd $(BUILD) && vvp -n alu.vvp

iir: | $(BUILD)
	$(IVERILOG) -o $(BUILD)/iir.vvp 05-iir-filter/rtl/iir_filter.v 05-iir-filter/tb/tb_iir_filter.v
	cd $(BUILD) && vvp -n iir.vvp

iir_check: | $(BUILD)
	$(IVERILOG) -o $(BUILD)/iir_check.vvp 05-iir-filter/rtl/iir_filter.v 05-iir-filter/tb/tb_iir_filter_autocheck.v
	cd $(BUILD) && vvp -n iir_check.vvp

uart: | $(BUILD)
	$(IVERILOG) -o $(BUILD)/uart.vvp 06-uart-receiver/rtl/uart_receiver.v 06-uart-receiver/tb/tb_uart_receiver.v
	cd $(BUILD) && vvp -n uart.vvp

apb: | $(BUILD)
	$(IVERILOG) -o $(BUILD)/apb.vvp 07-apb-timer/rtl/apb_timer.v 07-apb-timer/tb/tb_apb_timer.v
	cd $(BUILD) && vvp -n apb.vvp

sync: | $(BUILD)
	$(IVERILOG) -o $(BUILD)/sync.vvp 08-reset-cdc-synchronizers/tb/tb_synchronizers.v 08-reset-cdc-synchronizers/rtl/*.v
	cd $(BUILD) && vvp -n sync.vvp

alu16: | $(BUILD)
	$(IVERILOG) -o $(BUILD)/alu16.vvp 09-alu-rtl-to-gds/tb/tb_my_alu.v 09-alu-rtl-to-gds/rtl/my_alu.v
	cd $(BUILD) && vvp -n alu16.vvp

apb_uart: | $(BUILD)
	$(IVERILOG) -o $(BUILD)/apb_uart.vvp 10-apb-uart/tb/tb_apb_uart.v 10-apb-uart/rtl/*.v 06-uart-receiver/rtl/uart_receiver.v
	cd $(BUILD) && vvp -n apb_uart.vvp

clean:
	rm -rf build
