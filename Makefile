TARGET = link32
TOP = link32_top
BUILD_DIR = build
OBJS = $(addprefix rtl/,maquina_estados.v control_entrada.v)
PER_OBJS = $(OBJS) $(addprefix rtl/,link32_top.v decodificador_rol.v generador_sc.v \
 filtro_sc.v detector_sc.v sync_datos.v control_buzones.v reg_diagnostico.v reg_pending.v \
 reg_active_word.v reg_header_tx.v control_tx.v reg_tx_shift.v puerta_tx.v mux_datos.v \
 reg_header_rx.v reg_core_rx.v control_rx.v rx_siguiente.v reg_rx_shift.v reg_core_word.v reg_rx_data.v)
UART_DIR = uart_link
UART_RTL = $(wildcard $(UART_DIR)/rtl/*.v)
UART_SIM = $(UART_DIR)/sim/tb_uart.v
BENCH_FLAGS = -g2012 -Wall -DBENCH -Irtl
GTKWAVE ?= gtkwave

.PHONY: all sim sim_per test ondas svg synth clean uart_sim uart_synth uart_post uart_clean
all: sim

# Banco unitario de la máquina de estados.
sim: $(BUILD_DIR)/tb_fsm
	cd $(BUILD_DIR) && vvp ./tb_fsm +ondas
	$(GTKWAVE) $(BUILD_DIR)/fsm.vcd sim/fsm.gtkw

# Periférico completo: dos instancias HOST / GUEST.
sim_per: ondas
	$(GTKWAVE) $(BUILD_DIR)/$(TARGET).vcd sim/link32.gtkw

ondas: $(BUILD_DIR)/tb
	cd $(BUILD_DIR) && vvp ./tb +ondas

$(BUILD_DIR)/tb_fsm: sim/tb_fsm.v $(OBJS) rtl/estados.vh Makefile | $(BUILD_DIR)
	iverilog $(BENCH_FLAGS) -s tb_fsm -o $@ $< $(OBJS)
$(BUILD_DIR)/tb: sim/tb_link32.v $(PER_OBJS) rtl/estados.vh Makefile | $(BUILD_DIR)
	iverilog $(BENCH_FLAGS) -s tb_link32 -o $@ $< $(PER_OBJS)
$(BUILD_DIR)/tb_buzon: sim/tb_buzon.v $(PER_OBJS) rtl/estados.vh Makefile | $(BUILD_DIR)
	iverilog $(BENCH_FLAGS) -s tb_buzon -o $@ $< $(PER_OBJS)

test: $(BUILD_DIR)/tb_fsm $(BUILD_DIR)/tb $(BUILD_DIR)/tb_buzon
	vvp $(BUILD_DIR)/tb_fsm
	vvp $(BUILD_DIR)/tb
	vvp $(BUILD_DIR)/tb_buzon

# UART del cable en Verilog: simulacion, sintetizacion y post-sintesis.
uart_sim: $(UART_RTL) $(UART_SIM)
	$(MAKE) -C $(UART_DIR) sim

uart_synth: $(UART_RTL)
	$(MAKE) -C $(UART_DIR) synth

uart_post: $(UART_RTL)
	$(MAKE) -C $(UART_DIR) post

uart_clean:
	$(MAKE) -C $(UART_DIR) clean

# Sin -DBENCH: el decodificador de nombres no existe en hardware.
svg: $(BUILD_DIR)/$(TARGET).svg $(BUILD_DIR)/$(TARGET)_flat.svg
$(BUILD_DIR)/$(TARGET).json: $(PER_OBJS) rtl/estados.vh Makefile | $(BUILD_DIR)
	yosys -Q -l $(BUILD_DIR)/svg.log -p 'read_verilog -Irtl $(PER_OBJS); prep -top $(TOP); write_json $@'
$(BUILD_DIR)/$(TARGET)_flat.json: $(PER_OBJS) rtl/estados.vh Makefile | $(BUILD_DIR)
	yosys -Q -l $(BUILD_DIR)/svg_flat.log -p 'read_verilog -Irtl $(PER_OBJS); prep -top $(TOP) -flatten; write_json $@'
$(BUILD_DIR)/%.svg: $(BUILD_DIR)/%.json
	netlistsvg $< -o $@
synth: | $(BUILD_DIR)
	yosys -Q -l $(BUILD_DIR)/yosys.log -p 'read_verilog -Irtl $(PER_OBJS); synth -top $(TOP); check -assert'
$(BUILD_DIR):
	mkdir -p $@
clean:
	$(MAKE) -C $(UART_DIR) clean
	$(RM) -r -- $(BUILD_DIR)
