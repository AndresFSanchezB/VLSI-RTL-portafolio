#!/bin/bash
set -euo pipefail
TOP=apb_timer_tb
SIM=sim.vvp

# Compila: -s elige el top, la linea +timescale+ aplica a archivos sin `timescale
iverilog -g2012 -Wall -s "$TOP" -o "$SIM" -c <(echo "+timescale+1ns/1ps") *.v

# Corre la simulacion (-n: $stop termina en vez de abrir el prompt interactivo)
vvp -n "$SIM" || echo ">>> La simulacion termino con error (codigo $?)"

# El .vcd mas reciente, y solo si es mas nuevo que el ejecutable recien compilado
VCD=$(ls -t *.vcd 2>/dev/null | head -1 || true)
if [ -z "$VCD" ] || [ ! "$VCD" -nt "$SIM" ]; then
    echo ">>> No se genero un .vcd nuevo (falta \$dumpfile en el TB?)"; exit 1
fi

if pgrep -x gtkwave > /dev/null; then
    echo "GTKWave ya esta abierto: recarga con Ctrl+Shift+R"
elif [ -f ondas.gtkw ]; then
    gtkwave "$VCD" ondas.gtkw > /dev/null 2>&1 &
else
    gtkwave "$VCD" > /dev/null 2>&1 &
fi