# UART del cable Link en Verilog.
#   make sim    simula y debe terminar en PASA
#   make ondas  simula y abre GTKWave
#   make synth  sintetiza para la FPGA (Gowin) y cuenta recursos
#   make post   repite la simulacion sobre las compuertas sintetizadas
TOP    = uart_top
DIV   ?= 1042
B      = build
RTL    = $(wildcard rtl/*.v)
CELDAS = $(shell yosys-config --datdir 2>/dev/null)/gowin/cells_sim.v

.PHONY: all sim ondas synth post clean
all: sim

sim: $(B)/tb_rapido $(B)/tb_lento
	vvp $(B)/tb_rapido
	vvp $(B)/tb_lento

# La otra consola 2 % mas rapida y 2 % mas lenta
$(B)/tb_rapido: $(RTL) sim/tb_uart.v Makefile | $(B)
	iverilog -g2012 -Wall -Ptb_uart.DIV=$(DIV) -Ptb_uart.DESVIO=0.98 -s tb_uart -o $@ sim/tb_uart.v $(RTL)
$(B)/tb_lento: $(RTL) sim/tb_uart.v Makefile | $(B)
	iverilog -g2012 -Wall -Ptb_uart.DIV=$(DIV) -Ptb_uart.DESVIO=1.02 -s tb_uart -o $@ sim/tb_uart.v $(RTL)

ondas: $(B)/tb_lento
	cd $(B) && vvp tb_lento +ondas && gtkwave uart.vcd

synth: $(B)/sintesis.v
$(B)/sintesis.v: $(RTL) Makefile | $(B)
	yosys -q -l $(B)/yosys.log -p 'read_verilog $(RTL); chparam -set DIV $(DIV) $(TOP); synth_gowin -top $(TOP) -noiopads; check -assert; tee -o $(B)/recursos.txt stat; write_verilog -noattr $@'
	cat $(B)/recursos.txt

# El modulo ya sintetizado tiene DIV fijo: se quita el parametro del banco
post: $(B)/sintesis.v
	sed 's/uart_top #(.DIV(DIV))/uart_top/' sim/tb_uart.v > $(B)/tb_post.v
	iverilog -g2012 -DPOST -Ptb_uart.DIV=$(DIV) -s tb_uart -o $(B)/tb_post $(B)/tb_post.v $(B)/sintesis.v $(CELDAS)
	vvp $(B)/tb_post

$(B):
	mkdir -p $@
clean:
	$(RM) -r -- $(B)
