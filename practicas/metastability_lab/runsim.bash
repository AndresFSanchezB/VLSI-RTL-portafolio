#!/bin/bash
set -euo pipefail
TOP=metastability_tb

# Compila y construye (--binary ya incluye --timing y el make)
verilator --binary -j 0 -Wall -Wno-fatal --trace --timescale 1ns/1ps \
          --top-module "$TOP" *.v

# Corre la simulacion; si falla, avisa pero igual abre las ondas
./obj_dir/V$TOP || echo ">>> La simulacion termino con error (codigo $?)"

# El .vcd mas reciente, y solo si es mas nuevo que el binario recien construido
VCD=$(ls -t *.vcd 2>/dev/null | head -1 || true)
if [ -z "$VCD" ] || [ ! "$VCD" -nt "obj_dir/V$TOP" ]; then
    echo ">>> No se genero un .vcd nuevo (falta \$dumpfile en el TB?)"; exit 1
fi

if pgrep -x gtkwave > /dev/null; then
    echo "GTKWave ya esta abierto: recarga con Ctrl+Shift+R"
elif [ -f ondas.gtkw ]; then
    gtkwave "$VCD" ondas.gtkw > /dev/null 2>&1 &
else
    gtkwave "$VCD" > /dev/null 2>&1 &
fi