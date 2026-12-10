"""Adaptador CSR de LINK32 modular; HOST exclusivo en el puerto Link."""
from pathlib import Path
from migen import Cat, ClockSignal, Instance, ResetSignal, Signal, TSTriple
from litex.gen import LiteXModule
from litex.soc.interconnect.csr import CSRStorage, CSRStatus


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
        ready, valid, overflow, loss = (Signal() for _ in range(4))
        sc, so = TSTriple(), TSTriple()
        self.specials += sc.get_tristate(pads.clk), so.get_tristate(pads.serial_out)
        self.comb += [pads.clk_oe.eq(sc.oe), self.status.status.eq(Cat(ready, valid, overflow, loss))]
        # Conservar los tiempos del ensayo físico (clk40 / 256), sin crear otro dominio.
        scale = max(1, round(float(sys_clk_freq) * 256 / 40_000_000))
        self.specials += Instance('link32_top', p_HALF=24*scale, p_GAP=192*scale, p_QUIET=64*scale,
            i_clk_sys=ClockSignal(), i_rst=ResetSignal(), i_grant=1,
            i_sc_in=sc.i, o_sc_out=sc.o, o_sc_oe=sc.oe,
            i_data_in=pads.serial_in, o_data_out=so.o, o_data_oe=so.oe,
            i_tx_data=self.tx_data.storage, i_tx_valid=self.cmd.wr_stb & self.cmd.storage[0], o_tx_ready=ready,
            o_rx_data=self.rx_data.status, o_rx_valid=valid, i_rx_ready=self.cmd.wr_stb & self.cmd.storage[1],
            o_overflow=overflow, o_frame_loss=loss)
