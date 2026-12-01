from pathlib import Path
import serial, subprocess,time,re
from datetime import datetime
b=Path.home()/'semestre_8/digital2/comunication/bitstream_link32_tx'; tool=b.parents[1]/'FPGBC_digital_UN/.pixi/envs/default/bin/openFPGALoader'; opts=['--cable','ft232RL','--pins','TXD:CTS:DTR:RXD','--freq','3000000']; log=b/('ensayo_esp_'+datetime.now().strftime('%Y%m%d_%H%M%S')+'.log')
def say(x):
 print(x,flush=True)
 with log.open('a') as f:f.write(x+'\n')
def cmd(args):
 r=subprocess.run([str(tool),*args],capture_output=True,text=True,timeout=120); msg=r.stdout+r.stderr;say(msg[-3500:]); assert r.returncode==0,'Fallo de openFPGALoader';return msg
say(str(log));
with serial.Serial('/dev/serial/by-id/usb-1a86_USB_Serial-if00-port0',115200,timeout=.25) as s:
 time.sleep(2);s.reset_input_buffer();s.write(b'?');time.sleep(.4); before=s.read_all().decode(errors='replace');say('ANTES '+before);assert 'SELFTEST=PASS RX=0 LOST=0' in before,'Receptor no listo o conteo inicial distinto de cero'
 j=cmd(['--detect',*opts]);assert re.search(r'idcode\s+0x0*81b\b',j,re.I) and 'GW2A(R)-18(C)' in j,'ID inesperado'
 cmd(['--write-sram',*opts,str(b/'build/link32_tx.fs')]);time.sleep(2);s.write(b'?');time.sleep(.6); txt=s.read_all().decode(errors='replace');say('DESPUES '+txt);ok=re.findall(r'(?m)^RX #(\d+) 0x12345678 OK\r?$',txt);say('10/10 PASS' if ok==list(map(str,range(1,11))) and 'SELFTEST=PASS RX=10 LOST=0' in txt else 'NO PASS')

 if not (ok==list(map(str,range(1,11))) and 'SELFTEST=PASS RX=10 LOST=0' in txt): raise SystemExit(1)
