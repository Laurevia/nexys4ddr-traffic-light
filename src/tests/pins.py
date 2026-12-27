"""Compare actual fixed pads to the board XDC and the new top-level constraints."""
from pathlib import Path
import re
import sys

root=Path(__file__).resolve().parents[1]
master=(root.parent/'constraints'/'Nexys-4-DDR-Master.xdc').read_text()
ref={name:(pin,std) for pin,std,name in re.findall(
    r'PACKAGE_PIN\s+(\w+)\s+IOSTANDARD\s+(\w+).*?get_ports \{ (\S+) \}',master)}
ports={}
for line in (root/'traffic_city.xdc').read_text().splitlines():
    match=re.fullmatch(r'set_property PACKAGE_PIN (\w+) \[get_ports (.+)\]',line)
    if not match: continue
    pin,name=match.groups()
    name=name.strip('{}')
    assert name not in ports and pin not in ports.values(),(name,pin)
    ports[name]=pin
    alt=re.sub(r'^(SW|LED)(\d+)$',r'\1[\2]',name)
    for n in range(3):
        if name==f'EW_LAMPS[{n}]': alt=f'LED[{13+n}]'
        if name==f'NS_LAMPS[{n}]': alt=f'LED[{n}]'
    if name.startswith('SEG'): alt='C'+'ABCDEFG'[int(name[4])]
    assert ref.get(alt)==(pin,'LVCMOS18' if name in ('SW8','SW9') else 'LVCMOS33'),(name,pin,alt,ref.get(alt))
assert len(ports)==75
print('BOARD_XDC_PASS',len(ports))
if len(sys.argv)>1:
    pads={}
    for line in Path(sys.argv[1]).read_text(errors='replace').splitlines():
        row=[cell.strip() for cell in line.split('|')]
        if len(row)>6 and row[2] in ports:
            assert row[6]==('LVCMOS18' if row[2] in ('SW8','SW9') else 'LVCMOS33') and 'FIXED' in row, row
            pads[row[2]]=row[1]
    assert ports==pads,ports.items()^pads.items()
    print('PLACED_PINS_PASS',len(pads))
