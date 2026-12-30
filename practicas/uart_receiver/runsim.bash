#!/bin/bash
set -e
TOP=uart_receiver_tb

verilator --binary -Wno-WIDTH --timing --trace -j 0 --timescale 1ns/1ps --top-module $TOP *.v
./obj_dir/V$TOP

VCD=$(ls -t *.vcd | head -1)                 # el .vcd mas reciente
if pgrep -x gtkwave > /dev/null; then
    echo "GTKWave ya esta abierto: recarga con Ctrl+Shift+R"
elif [ -f ondas.gtkw ]; then
    gtkwave "$VCD" ondas.gtkw > /dev/null 2>&1 &
else
    gtkwave "$VCD" > /dev/null 2>&1 &
fi