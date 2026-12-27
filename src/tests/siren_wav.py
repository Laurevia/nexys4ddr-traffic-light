"""Resample the supplied WAV to 15750 Hz and simulate the actual tone discriminator."""
from pathlib import Path
from tempfile import TemporaryDirectory
import subprocess
import struct
import wave

base=Path(__file__).resolve().parents[1]
with wave.open(str(base/'SirenDemo.wav'),'rb') as w:
    rate=w.getframerate()
    pcm=struct.unpack('<%dh'%w.getnframes(),w.readframes(w.getnframes()))
with TemporaryDirectory() as directory:
    cwd=Path(directory)
    with (cwd/'samples.mem').open('w') as out:
        for n in range(len(pcm)*15750//rate):
            idx,part=divmod(n*rate,15750)
            v=(pcm[idx]*(15750-part)+pcm[min(idx+1,len(pcm)-1)]*part)//15750
            out.write('%04x\n'%((v//20)&0xffff))
    tb=cwd/'wav.v'
    tb.write_text('''
`timescale 1ns/1ps
module wav;
    reg clk=0,rst=0,valid=0;
    reg signed [15:0] sample;
    wire clap,siren;
    integer events=0,i=0,f;
    always #1 clk=~clk;
    city_sound dut(.clk(clk),.reset_n(rst),.valid(valid),.pcm(sample),.clap_event(clap),.siren_event(siren));
    always @(posedge clk) begin
        if(clap) $fatal(1,"WAV falsely triggered walk");
        if(siren) events=events+1;
    end
    initial begin
        f=$fopen("samples.mem","r");
        repeat(3) @(negedge clk);
        rst=1;
        while ($fscanf(f,"%h",sample)==1) begin
            valid=1; @(negedge clk); valid=0; repeat(2) @(negedge clk); i=i+1;
        end
        if(events!=1) $fatal(1,"expected exactly one siren event");
        $display("SIREN_WAV_PASS samples=%d events=%d",i,events);
        $finish;
    end
endmodule
''')
    subprocess.run(['iverilog','-g2005','-s','wav','-o','wav',str(base/'city_audio.v'),str(tb)],cwd=cwd,check=True)
    subprocess.run(['vvp','wav'],cwd=cwd,check=True)
