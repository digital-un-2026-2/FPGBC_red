"""Adaptador CSR de LINK32 modular; rol del puerto controlado por firmware."""
import os
from pathlib import Path
from migen import Array, Cat, ClockSignal, If, Instance, Module, Mux, ResetInserter, ResetSignal, Signal, TSTriple
from litex.gen import LiteXModule
from litex.soc.interconnect.csr import CSRStorage, CSRStatus
from litex.soc.cores.uart import RS232PHYRX, RS232PHYTX


class RoleControl(Module):
    """0=alta impedancia, 1=HOST, 2=GUEST; desarmar y resetear al cambiar."""

    def __init__(self):
        self.requested = Signal(2)
        self.grant = Signal(2)
        self.reset = Signal()
        self.translator_enable = Signal()
        target = Signal(2)
        safe_request = Signal(2)
        hold = Signal(2)
        self.comb += [
            safe_request.eq(Mux((self.requested == 1) | (self.requested == 2), self.requested, 0)),
            self.reset.eq(self.grant == 0),
            self.translator_enable.eq(self.grant != 0),
        ]
        self.sync += If(safe_request != target,
            target.eq(safe_request), self.grant.eq(0), hold.eq(3)
        ).Elif(hold != 0,
            self.grant.eq(0), hold.eq(hold - 1)
        ).Else(self.grant.eq(target))


class ByteFIFO(Module):
    """Cola de bytes de potencia de dos, con lectura combinacional."""

    def __init__(self, depth):
        assert depth > 1 and depth & (depth - 1) == 0
        self.din, self.dout = Signal(8), Signal(8)
        self.we, self.re, self.writable, self.readable = (Signal() for _ in range(4))
        wr, rd = Signal(max=depth), Signal(max=depth)
        count = Signal(max=depth + 1)
        memory = Array(Signal(8) for _ in range(depth))
        write = Signal()
        read = Signal()
        self.comb += [
            self.writable.eq(count != depth), self.readable.eq(count != 0),
            write.eq(self.we & self.writable), read.eq(self.re & self.readable),
            self.dout.eq(memory[rd]),
        ]
        self.sync += [
            If(write, memory[wr].eq(self.din), wr.eq(wr + 1)),
            If(read, rd.eq(rd + 1)),
            If(write & ~read, count.eq(count + 1))
            .Elif(read & ~write, count.eq(count - 1)),
        ]


class Link32Queue(Module):
    """FIFO de palabras (un byte válido por palabra) entre CSR y LINK32."""

    def __init__(self, depth=64):
        self.tx_word, self.core_tx_data = Signal(32), Signal(32)
        self.tx_enqueue, self.tx_ready = Signal(), Signal()
        self.core_tx_valid, self.core_tx_ready = Signal(), Signal()
        self.core_rx_data, self.rx_word = Signal(32), Signal(32)
        self.core_rx_valid, self.core_rx_ready = Signal(), Signal()
        self.rx_valid, self.rx_pop = Signal(), Signal()
        self.submodules.tx_fifo = ByteFIFO(depth)
        self.submodules.rx_fifo = ByteFIFO(depth)
        self.comb += [
            self.tx_fifo.din.eq(self.tx_word),
            self.tx_fifo.we.eq(self.tx_enqueue & self.tx_fifo.writable),
            self.tx_ready.eq(self.tx_fifo.writable),
            self.core_tx_data.eq(self.tx_fifo.dout),
            self.core_tx_valid.eq(self.tx_fifo.readable),
            self.tx_fifo.re.eq(self.core_tx_ready & self.tx_fifo.readable),
            self.rx_fifo.din.eq(self.core_rx_data),
            self.rx_fifo.we.eq(self.core_rx_valid & self.rx_fifo.writable),
            self.core_rx_ready.eq(self.rx_fifo.writable),
            self.rx_word.eq(self.rx_fifo.dout),
            self.rx_valid.eq(self.rx_fifo.readable),
            self.rx_fifo.re.eq(self.rx_pop & self.rx_fifo.readable),
        ]


class AsyncByteLink(Module):
    """Bytes 8N1 por los hilos de datos, sin SC. Misma interfaz que link32_top hacia las colas."""

    def __init__(self, sys_clk_freq, baud=9600):
        self.tx, self.rx = Signal(reset=1), Signal(reset=1)
        self.tx_data, self.rx_data = Signal(32), Signal(32)
        self.tx_valid, self.tx_ready = Signal(), Signal()
        self.rx_valid, self.overflow = Signal(), Signal()
        self.rx_ready = Signal()
        palabra = int(baud / sys_clk_freq * 2**32)
        self.submodules.phy_tx = RS232PHYTX(self, palabra)
        self.submodules.phy_rx = RS232PHYRX(self, palabra)
        self.comb += [
            self.phy_tx.sink.valid.eq(self.tx_valid), self.phy_tx.sink.data.eq(self.tx_data[:8]),
            self.tx_ready.eq(self.phy_tx.sink.ready),
            self.rx_valid.eq(self.phy_rx.source.valid), self.rx_data.eq(self.phy_rx.source.data),
            self.phy_rx.source.ready.eq(self.rx_ready),
        ]
        self.sync += If(self.phy_rx.overflow, self.overflow.eq(1))


class UartVerilog(Module):
    """UART propia (uart_link/rtl/uart_top.v). Misma interfaz que AsyncByteLink."""

    def __init__(self, platform, sys_clk_freq, baud):
        rtl = Path(__file__).resolve().parents[2] / 'uart_link' / 'rtl'
        for src in sorted(rtl.glob('*.v')):
            platform.add_source(str(src))
        self.tx, self.rx = Signal(reset=1), Signal(reset=1)
        self.tx_data, self.rx_data = Signal(32), Signal(32)
        self.tx_valid, self.tx_ready = Signal(), Signal()
        self.rx_valid, self.rx_ready = Signal(), Signal()
        self.overflow, self.framing_error, self.reset = Signal(), Signal(), Signal()
        self.specials += Instance('uart_top', p_DIV=round(sys_clk_freq / baud),
            i_clk=ClockSignal(), i_rst=self.reset,
            i_rx=self.rx, o_tx=self.tx,
            i_tx_data=self.tx_data[:8], i_tx_valid=self.tx_valid, o_tx_ready=self.tx_ready,
            o_rx_data=self.rx_data[:8], o_rx_valid=self.rx_valid, i_rx_ready=self.rx_ready,
            o_desborde=self.overflow, o_error_trama=self.framing_error)


class Link32Host(LiteXModule):
    def __init__(self, platform, pads, sys_clk_freq):
        rtl = Path(__file__).resolve().parents[2] / 'rtl'
        if not (rtl / 'estados.vh').is_file():
            raise FileNotFoundError(f'Falta el submódulo con el RTL modular: {rtl}')
        platform.add_verilog_include_path(str(rtl))
        for src in sorted(rtl.glob('*.v')):
            platform.add_source(str(src))
        self.tx_data = CSRStorage(32, name='tx_data')
        self.rx_data = CSRStatus(32, name='rx_data')
        self.status = CSRStatus(4, name='status')
        self.cmd = CSRStorage(2, name='cmd')
        self.role = CSRStorage(2, name='role', reset=0)
        self.submodules.role_control = RoleControl()
        self.submodules.queue = ResetInserter()(Link32Queue())
        self.comb += [
            self.role_control.requested.eq(self.role.storage),
            self.queue.reset.eq(ResetSignal() | self.role_control.reset),
            self.queue.tx_word.eq(self.tx_data.storage),
            self.queue.tx_enqueue.eq(self.cmd.wr_stb & self.cmd.storage[0]),
            self.queue.rx_pop.eq(self.cmd.wr_stb & self.cmd.storage[1]),
            self.rx_data.status.eq(self.queue.rx_word),
        ]
        overflow, loss = Signal(), Signal()
        sc, so = TSTriple(), TSTriple()
        self.specials += sc.get_tristate(pads.clk), so.get_tristate(pads.serial_out)
        # OE habilita el traductor también en GUEST; solo sc.oe gobierna quién conduce SC.
        self.comb += [pads.clk_oe.eq(self.role_control.translator_enable),
                      self.status.status.eq(Cat(self.queue.tx_ready, self.queue.rx_valid, overflow, loss))]
        # Diagnóstico: pulsos por segundo y nivel de lo que la FPGA ve en SC y en la entrada de datos.
        self.diag_rate = CSRStatus(32, name='diag_rate')   # [15:0] SC, [31:16] datos
        self.diag_level = CSRStatus(2, name='diag_level')  # bit0 SC, bit1 datos
        tick, segundo = Signal(), Signal(max=int(sys_clk_freq))
        self.comb += tick.eq(segundo == int(sys_clk_freq) - 1)
        self.sync += If(tick, segundo.eq(0)).Else(segundo.eq(segundo + 1))
        for i, pin in enumerate((sc.i, pads.serial_in)):
            ff, cuenta, tasa = Signal(3), Signal(16), Signal(16)
            self.sync += [
                ff.eq(Cat(pin, ff[:2])),
                If(tick, tasa.eq(cuenta), cuenta.eq(0))
                .Elif(ff[1] & ~ff[2] & (cuenta != 0xffff), cuenta.eq(cuenta + 1)),
            ]
            self.comb += [self.diag_rate.status[16*i:16*(i+1)].eq(tasa), self.diag_level.status[i].eq(ff[2])]
        if os.environ.get('LINK_ASYNC') == '1':
            # Variante sin reloj: SC nunca se conduce; GRANT solo habilita la salida de datos.
            baud = int(os.environ.get('LINK_BAUD', '9600'))
            if os.environ.get('LINK_VERILOG') == '1':
                self.submodules.serie = UartVerilog(platform, sys_clk_freq, baud)
                self.comb += loss.eq(self.serie.framing_error)
            else:
                self.submodules.serie = ResetInserter()(AsyncByteLink(sys_clk_freq, baud))
            self.comb += [
                self.serie.reset.eq(ResetSignal() | self.role_control.reset),
                sc.o.eq(0), sc.oe.eq(0),
                so.o.eq(self.serie.tx), so.oe.eq(self.role_control.grant != 0),
                self.serie.rx.eq(pads.serial_in),
                self.serie.tx_data.eq(self.queue.core_tx_data), self.serie.tx_valid.eq(self.queue.core_tx_valid),
                self.queue.core_tx_ready.eq(self.serie.tx_ready),
                self.queue.core_rx_data.eq(self.serie.rx_data), self.queue.core_rx_valid.eq(self.serie.rx_valid),
                self.serie.rx_ready.eq(self.queue.core_rx_ready), overflow.eq(self.serie.overflow),
            ]
            return
        # Conservar los tiempos del ensayo físico (clk40 / 256), sin crear otro dominio.
        scale = max(1, round(float(sys_clk_freq) * 256 / 40_000_000))
        self.specials += Instance('link32_top', p_HALF=24*scale, p_GAP=192*scale, p_QUIET=64*scale,
            p_FILTRO=scale,  # ~6,4 us a 40 MHz: ignora rebotes de SC; HALF es 24 veces mayor

            i_clk_sys=ClockSignal(), i_rst=ResetSignal() | self.role_control.reset,
            i_grant=self.role_control.grant,
            i_sc_in=sc.i, o_sc_out=sc.o, o_sc_oe=sc.oe,
            i_data_in=pads.serial_in, o_data_out=so.o, o_data_oe=so.oe,
            i_tx_data=self.queue.core_tx_data, i_tx_valid=self.queue.core_tx_valid,
            o_tx_ready=self.queue.core_tx_ready,
            o_rx_data=self.queue.core_rx_data, o_rx_valid=self.queue.core_rx_valid,
            i_rx_ready=self.queue.core_rx_ready,
            o_overflow=overflow, o_frame_loss=loss)
