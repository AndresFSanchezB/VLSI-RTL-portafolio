#!/usr/bin/env bash
# analisis.sh - junta todos los analisis de la ultima corrida de LibreLane (sky130)
#
# Correr FUERA del nix-shell, en la carpeta del diseno (donde estan config.yaml y runs/):
#   ./analisis.sh                 sign-off + timing + potencia + IR + SPICE post-layout (si hay RCX)
#   ./analisis.sh tb.v            ademas: simulacion a nivel de compuertas (GLS) con tu testbench
#   CORNER=ss ./analisis.sh       esquina para ruta critica y SPICE: tt | ss | ff
#   VDD=1.7 TEMPC=85 ./analisis.sh  voltaje/temperatura propios para SPICE
#
# Para que existan EQY y la extraccion RC, antes (dentro del nix-shell):
#   librelane config.yaml extra.yaml --last-run
#
# Salida: pantalla + analisis_out/reporte.txt

set -uo pipefail

TB=${1:-}
CORNER=${CORNER:-tt}
case "$CORNER" in
  tt) VDD_DEF=1.80; TEMP_DEF=25 ;;
  ss) VDD_DEF=1.60; TEMP_DEF=100 ;;
  ff) VDD_DEF=1.95; TEMP_DEF=-40 ;;
  *) echo "CORNER debe ser tt, ss o ff"; exit 1 ;;
esac
VDD=${VDD:-$VDD_DEF}
TEMPC=${TEMPC:-$TEMP_DEF}

# ---------- ultima corrida terminada ----------
R=""
for d in $(ls -td runs/*/ 2>/dev/null); do
  if [ -f "${d}final/metrics.csv" ]; then R=${d%/}; break; fi
done
if [ -z "$R" ]; then
  echo "No encontre ninguna corrida terminada en ./runs (falta final/metrics.csv)."
  exit 1
fi

OUT=$PWD/analisis_out
mkdir -p "$OUT"
exec > >(tee "$OUT/reporte.txt") 2>&1

M="$R/final/metrics.csv"
cfg()    { python3 -c "import json;d=json.load(open('$R/resolved.json'));v=d.get('$1');print('' if v is None else v)"; }
metric() { awk -F, -v k="$1" '$1==k{v=$2} END{print (v==""?"n/a":v)}' "$M"; }
step()   { ls -d "$R"/*-"$1" 2>/dev/null | sort -V | tail -1; }
sec()    { printf "\n==================== %s ====================\n" "$1"; }
chk() {
  local v s; v=$(metric "$2")
  if [ "$v" = "n/a" ]; then s="--"
  elif awk -v x="$v" 'BEGIN{exit !(x+0==0)}'; then s="OK"
  else s="REVISAR"; fi
  printf "  %-40s %10s   %s\n" "$1" "$v" "$s"
}
info() { printf "  %-40s %10s\n" "$1" "$(metric "$2")"; }

DESIGN=$(cfg DESIGN_NAME)
PDKDIR="$(cfg PDK_ROOT)/$(cfg PDK)"
SCL=$(cfg STD_CELL_LIBRARY)
T=$(cfg CLOCK_PERIOD); IOD=$(cfg IO_DELAY_CONSTRAINT)
UNC=$(cfg CLOCK_UNCERTAINTY_CONSTRAINT); DER=$(cfg TIME_DERATING_CONSTRAINT)
CLOAD=$(cfg OUTPUT_CAP_LOAD); DRV=$(cfg SYNTH_DRIVING_CELL)

echo "Diseno : $DESIGN"
echo "Corrida: $R"
echo "PDK    : $PDKDIR ($SCL)"
echo "Esquina: $CORNER  (VDD=$VDD V, T=$TEMPC C)"

# ---------- 1. verificacion ----------
sec "1. Verificacion fisica y de conectividad (0 = limpio)"
chk "DRC Magic"                          magic__drc_error__count
chk "DRC KLayout"                        klayout__drc_error__count
chk "LVS (layout vs netlist)"            design__lvs_error__count
chk "XOR GDS Magic vs KLayout"           design__xor_difference__count
chk "Antena: redes"                      antenna__violating__nets
chk "Antena: pines"                      antenna__violating__pins
chk "DRC del ruteador"                   route__drc_errors
chk "Pines desconectados"                design__disconnected_pin__count
chk "Traslapes ilegales"                 magic__illegal_overlap__count
chk "Max slew"                           design__max_slew_violation__count
chk "Max capacitancia"                   design__max_cap_violation__count
chk "Max fanout"                         design__max_fanout_violation__count
chk "Errores de lint"                    design__lint_error__count
chk "Latches inferidos"                  design__inferred_latch__count
chk "Violaciones de setup (todas esq.)"  timing__setup_vio__count
chk "Violaciones de hold (todas esq.)"   timing__hold_vio__count
S=$(step netgen-lvs)
if [ -n "$S" ] && [ -f "$S/reports/lvs.netgen.rpt" ]; then
  echo "  Netgen dice:"; grep -iE "match|differ" "$S/reports/lvs.netgen.rpt" | tail -2 | sed 's/^/    /'
fi

# ---------- 2. area ----------
sec "2. Area, celdas y ruteo"
info "Area del die (um2)"            design__die__area
info "Area del core (um2)"           design__core__area
info "Area de celdas (um2)"          design__instance__area
info "Utilizacion del core"          design__instance__utilization
info "Instancias (incluye relleno)"  design__instance__count
info "Cable ruteado (um)"            route__wirelength
S=$(step odb-cellfrequencytables)
[ -n "$S" ] && [ -f "$S/cell.rpt" ] && cat "$S/cell.rpt"

# ---------- 3. timing ----------
sec "3. Timing estatico multi-esquina (post-layout, con parasitos SPEF)"
STA=$(step openroad-stapostpnr)
[ -n "$STA" ] && [ -f "$STA/summary.rpt" ] && cat "$STA/summary.rpt"
CD=$(ls -d "$STA"/nom_"${CORNER}"_* 2>/dev/null | head -1)
if [ -n "$CD" ]; then
  echo
  echo "Restricciones: T=$T ns, entrada/salida=${IOD}% de T, incertidumbre=$UNC ns, derate +-$DER%"
  python3 - "$T" "$IOD" "$UNC" <<'PY'
import sys
T, iod, u = map(float, sys.argv[1:4]); d = T*iod/100
print(f"  presupuesto de setup para la ruta interna = T - d_out - u - d_in = {T:g} - {d:g} - {u:g} - {d:g} = {T-2*d-u:g} ns")
PY
  echo
  echo "Ruta critica de setup en $(basename "$CD"):"
  awk '/Startpoint/{p=1} p{print} p&&/slack/{exit}' "$CD/max.rpt"
  echo
  echo "Ruta critica de hold en $(basename "$CD"):"
  awk '/Startpoint/{p=1} p{print} p&&/slack/{exit}' "$CD/min.rpt"
fi

# ---------- 4. potencia e IR ----------
sec "4. Potencia ($CORNER) y caida IR"
[ -n "$CD" ] && [ -f "$CD/power.rpt" ] && cat "$CD/power.rpt"
info "Caida IR peor (V)"   ir__drop__worst
info "Caida IR media (V)"  ir__drop__avg
S=$(step openroad-irdropreport)
[ -n "$S" ] && [ -f "$S/irdrop.rpt" ] && cat "$S/irdrop.rpt"

# ---------- 5. manufacturabilidad ----------
sec "5. Reporte de manufacturabilidad"
S=$(step misc-reportmanufacturability)
[ -n "$S" ] && [ -f "$S/manufacturability.rpt" ] && cat "$S/manufacturability.rpt"

# ---------- 6. EQY ----------
sec "6. Equivalencia formal RTL vs netlist final (EQY)"
S=$(step yosys-eqy)
if [ -z "$S" ]; then
  echo "  No corrido. Dentro del nix-shell: librelane config.yaml extra.yaml --last-run"
elif [ -f "$S/state_out.json" ]; then
  echo "  PASS: EQY demostro que el netlist final implementa la misma funcion que tu RTL."
else
  echo "  FALLO o no termino. Revisa $S/scratch"
fi

# ---------- 7. GLS ----------
sec "7. Simulacion a nivel de compuertas (GLS)"
if [ -z "$TB" ]; then
  echo "  Omitida. Pasale tu testbench:  ./analisis.sh ruta/al/tb.v"
elif ! command -v iverilog >/dev/null; then
  echo "  Falta iverilog."
else
  NL=$(ls "$R"/final/nl/*.nl.v 2>/dev/null | head -1)
  VDIR="$PDKDIR/libs.ref/$SCL/verilog"
  MODELS="$VDIR/primitives.v $VDIR/$SCL.v"
  grep -qs 'include.*primitives' "$VDIR/$SCL.v" && MODELS="$VDIR/$SCL.v"
  for f in $MODELS; do [ -f "$f" ] || { MODELS=$(ls "$VDIR"/*.v | grep -v blackbox); break; }; done
  TBTOP=$(grep -oP '^\s*module\s+\K\w+' "$TB" | head -1)
  grep -q '`include' "$TB" && echo "  Ojo: tu testbench tiene \`include; si incluye el RTL, quitalo para que use el netlist."
  mkdir -p "$OUT/gls"
  # las celdas fisicas (fill/decap/tap) no tienen logica: se quitan para simular
  sed -E '/^\s*sky130_(fd|ef)_sc_hd__(fill|decap|tapvpwrvgnd)[A-Za-z0-9_]*\s+\S+\s*\(\s*\)\s*;/d' "$NL" > "$OUT/gls/netlist_logico.v"
  TBABS=$(readlink -f "$TB")
  if iverilog -g2012 -DFUNCTIONAL -DUNIT_DELAY=#1 -I "$VDIR" -s "$TBTOP" -o "$OUT/gls/gls.vvp" \
       $MODELS "$OUT/gls/netlist_logico.v" "$TBABS" 2> "$OUT/gls/compile.log"; then
    (cd "$OUT/gls" && vvp -n gls.vvp | tail -40)
    echo "  Ondas (si tu tb usa \$dumpfile) en: $OUT/gls/"
  else
    echo "  No compilo:"; tail -20 "$OUT/gls/compile.log"
  fi
fi

# ---------- 8. SPICE post-layout ----------
sec "8. SPICE post-layout del layout completo (transistores + RC extraidos)"
RCX=$(find "$R" -name "*.rcx.spice" 2>/dev/null | sort | tail -1)
if [ -z "$RCX" ]; then
  echo "  No hay extraccion RC. Dentro del nix-shell: librelane config.yaml extra.yaml --last-run"
elif ! command -v ngspice >/dev/null; then
  echo "  Falta ngspice."
else
  SIM="$OUT/spice_$CORNER"; mkdir -p "$SIM"
  RCX="$RCX" NLV=$(ls "$R"/final/nl/*.nl.v | head -1) PDKDIR="$PDKDIR" SCL="$SCL" DESIGN="$DESIGN" \
  VDD="$VDD" TEMP="$TEMPC" CORNER="$CORNER" CLOAD="$CLOAD" DRV="$DRV" SIM="$SIM" \
  STARPT="${CD:+$CD/max.rpt}" DER="$DER" python3 - <<'PY'
import os, re, sys, subprocess
E = os.environ
vdd, sim = float(E["VDD"]), E["SIM"]
design = E["DESIGN"]

# puertos del netlist final
ins, outs = [], []
for m in re.finditer(r"^\s*(input|output)\s+(?:wire\s+)?(\[[^\]]*\]\s*)?([^;]+);", open(E["NLV"]).read(), re.M):
    if m.group(2):
        sys.exit(f"  Puerto de bus ({m.group(3).strip()}): este script solo maneja puertos de 1 bit.")
    (ins if m.group(1) == "input" else outs).extend(n.strip() for n in m.group(3).split(",") if n.strip())
if not 1 <= len(ins) <= 4:
    sys.exit(f"  {len(ins)} entradas: el banco automatico es para 1 a 4 entradas.")
lo = lambda s: s.lower()
io = {lo(n) for n in ins + outs}

# netlist RC: subcircuito o plano
raw = open(E["RCX"]).read().splitlines()
joined = []
for l in raw:
    if l.startswith("+") and joined: joined[-1] += " " + l[1:]
    else: joined.append(l)
sub = None
for l in joined:
    t = l.split()
    if t and lo(t[0]) == ".subckt" and (sub is None or lo(t[1]) == lo(design)):
        sub = t
with open(f"{sim}/dut.spice", "w") as f:
    f.write("\n".join(l for l in raw if lo(l.strip()) != ".end") + "\n")

PWR = re.compile(r"^(vpwr|vccd\d*|vdd\w*|vcc\w*|vpb)$", re.I)
GND = re.compile(r"^(vgnd|vssd\d*|vss\w*|gnd\w*|vnb)$", re.I)
deck = []
if sub:
    ports = [p for p in sub[2:] if "=" not in p]
    missing = io - {lo(p) for p in ports}
    if missing:
        sys.exit(f"  El subcircuito no expone {sorted(missing)}. Puertos: {ports}")
    def node(p):
        if lo(p) in io: return lo(p)
        if PWR.match(p): return "vdd_dut"
        if GND.match(p): return "0"
        return "nc_" + re.sub(r"\W", "_", p)
    deck.append(f"Xdut {' '.join(node(p) for p in ports)} {sub[1]}")
else:
    toks = {t for l in joined if l and l[0] not in "*.+" for t in l.split()[1:]}
    for i, t in enumerate(sorted(toks)):
        if PWR.match(t): deck.append(f"Vtie{i} {t} vdd_dut 0")
        elif GND.match(t): deck.append(f"Vtie{i} {t} 0 0")
deck.append(f"Vdut vdd_dut 0 {vdd}")

# celda que maneja las entradas (la misma que usa STA)
drv_cell, drv_out = (E["DRV"].split("/") + ["Y"])[:2]
lib = f"{E['PDKDIR']}/libs.ref/{E['SCL']}/spice/{E['SCL']}.spice"
drv_ports = None
if os.path.isfile(lib):
    for l in open(lib):
        t = l.split()
        if len(t) > 2 and lo(t[0]) == ".subckt" and t[1] == drv_cell:
            drv_ports = [p for p in t[2:] if "=" not in p]; break
invert = "inv" in drv_cell

# estimulo: tabla de verdad + 1 pulso por entrada con las demas en 1
TS, TR = 2e-9, 50e-12
n = len(ins)
slots = [[(k >> i) & 1 for i in range(n)] for k in range(2 ** n)]
tt_end = len(slots) * TS
pulses = []
for i in range(n):
    t0 = len(slots) * TS
    for b in (0, 1, 0):
        slots.append([b if j == i else 1 for j in range(n)])
    pulses.append((ins[i], t0 + TS, t0 + 2 * TS))
tend = len(slots) * TS
deck.append(f"Vdrv vdrv 0 {vdd}")
for i, name in enumerate(ins):
    bits = [s[i] for s in slots]
    lvl = lambda b: vdd * ((1 - b) if (invert and drv_ports) else b)
    pts = [(0.0, lvl(bits[0]))]
    for k in range(1, len(bits)):
        if bits[k] != bits[k - 1]:
            pts += [(k * TS, lvl(bits[k - 1])), (k * TS + TR, lvl(bits[k]))]
    pwl = " ".join(f"{t:.4e} {v:.3f}" for t, v in pts)
    if drv_ports:
        m = {lo(drv_out): lo(name)}
        conn = []
        for p in drv_ports:
            if lo(p) in m: conn.append(m[lo(p)])
            elif PWR.match(p): conn.append("vdrv")
            elif GND.match(p): conn.append("0")
            else: conn.append(f"src_{lo(name)}")
        deck.append(f"Vsrc_{lo(name)} src_{lo(name)} 0 PWL({pwl})")
        deck.append(f"Xdrv_{lo(name)} {' '.join(conn)} {drv_cell}")
    else:
        deck.append(f"Vsrc_{lo(name)} {lo(name)} 0 PWL({pwl})")
cl = float(E["CLOAD"] or 0)
for o in outs:
    deck.append(f"Cload_{lo(o)} {lo(o)} 0 {cl}f")

h, o0 = vdd / 2, lo(outs[0])
meas = []
for k in range(2 ** n):
    for o in outs:
        meas.append(f".meas tran tv_{k}_{lo(o)} FIND v({lo(o)}) AT={(k + 1) * TS - 0.1e-9:.4e}")
for name, t1, t2 in pulses:
    a, td1, td2 = lo(name), t1 - 0.2e-9, t2 - 0.2e-9
    meas += [
        f".meas tran tpr_{a} TRIG v({a}) VAL={h} RISE=1 TD={td1:.4e} TARG v({o0}) VAL={h} CROSS=1 TD={td1:.4e}",
        f".meas tran tpf_{a} TRIG v({a}) VAL={h} FALL=1 TD={td2:.4e} TARG v({o0}) VAL={h} CROSS=1 TD={td2:.4e}",
        f".meas tran slin_{a} TRIG v({a}) VAL={0.2*vdd} RISE=1 TD={td1:.4e} TARG v({a}) VAL={0.8*vdd} RISE=1 TD={td1:.4e}",
    ]
na, nt1, nt2 = pulses[0]
meas += [
    f".meas tran slout_r TRIG v({o0}) VAL={0.2*vdd} RISE=1 TD={nt1-0.2e-9:.4e} TARG v({o0}) VAL={0.8*vdd} RISE=1 TD={nt1-0.2e-9:.4e}",
    f".meas tran slout_f TRIG v({o0}) VAL={0.8*vdd} FALL=1 TD={nt2-0.2e-9:.4e} TARG v({o0}) VAL={0.2*vdd} FALL=1 TD={nt2-0.2e-9:.4e}",
    f".meas tran qcyc INTEG i(vdut) FROM={nt1-0.1e-9:.4e} TO={nt2+TS-0.1e-9:.4e}",
    f".meas tran ist0 AVG i(vdut) FROM={nt1-0.6e-9:.4e} TO={nt1-0.1e-9:.4e}",
    f".meas tran ist1 AVG i(vdut) FROM={nt2-0.6e-9:.4e} TO={nt2-0.1e-9:.4e}",
]
inc = [f'.lib "{E["PDKDIR"]}/libs.tech/ngspice/sky130.lib.spice" {E["CORNER"]}']
if drv_ports: inc.append(f'.include "{lib}"')
inc.append('.include "dut.spice"')
tb = [f"* banco post-layout de {design} - {E['CORNER']} {vdd} V {E['TEMP']} C", *inc,
      f".temp {E['TEMP']}", *deck, f".tran 2p {tend:.4e}", *meas, ".end"]
open(f"{sim}/tb.spice", "w").write("\n".join(tb) + "\n")
open(f"{sim}/.spiceinit", "w").write("set ngbehavior=hsa\nset ng_nomodcheck\nset num_threads=4\n")

print(f"  Simulando {os.path.basename(E['RCX'])} ({sum(1 for l in raw if l[:1] in 'xXmM')} dispositivos), "
      f"entradas manejadas por {drv_cell if drv_ports else 'fuentes ideales'}, carga {cl:g} fF ...")
r = subprocess.run(["ngspice", "-b", "tb.spice"], cwd=sim, capture_output=True, text=True)
log = r.stdout + r.stderr
open(f"{sim}/sim.log", "w").write(log)
res = {m.group(1).lower(): float(m.group(2))
       for m in re.finditer(r"^\s*(\w+)\s*=\s*([-+]?\d[\d.]*(?:[eE][-+]?\d+)?)", log, re.M)}
if not any(k.startswith("tv_") for k in res):
    print("  ngspice no produjo resultados. Ultimas lineas de sim.log:")
    print("\n".join("    " + l for l in log.strip().splitlines()[-15:]))
    sys.exit(0)

print("\n  Tabla de verdad medida en el layout (V al final de cada intervalo):")
print("    " + "  ".join(ins) + "  |  " + "  ".join(f"{o} (V)" for o in outs))
for k in range(2 ** n):
    bits = "  ".join(str((k >> i) & 1).rjust(len(ins[i])) for i in range(n))
    vals = "  ".join(f"{res.get(f'tv_{k}_{lo(o)}', float('nan')):.3f} -> {int(res.get(f'tv_{k}_{lo(o)}', 0) > h)}" for o in outs)
    print(f"    {bits}  |  {vals}")

ps = lambda x: f"{x*1e12:7.1f} ps" if x is not None else "  sin transicion"
print(f"\n  Retardos de propagacion (50%-50%), demas entradas en 1:")
spice_tp = {}
for name, _, _ in pulses:
    a = lo(name); r_, f_ = res.get(f"tpr_{a}"), res.get(f"tpf_{a}")
    spice_tp[a] = max(x for x in (r_, f_, 0) if x is not None)
    print(f"    {name}: sube -> {ps(r_)}   baja -> {ps(f_)}   (slew de entrada 20-80%: {ps(res.get(f'slin_{a}'))})")
print(f"    slew de salida 20-80%: sube {ps(res.get('slout_r'))}, baja {ps(res.get('slout_f'))}")
if "qcyc" in res:
    e = -vdd * res["qcyc"]
    print(f"\n  Energia de un ciclo completo de {na} (0->1->0): {e*1e15:.1f} fJ")
for k, lab in (("ist0", "salida en 0"), ("ist1", "salida en 1")):
    if k in res:
        print(f"  Corriente estatica ({lab}): {-res[k]*1e9:.2f} nA  ->  P_fuga = {-vdd*res[k]*1e9:.2f} nW")

# correlacion contra STA
rpt = E.get("STARPT") or ""
if os.path.isfile(rpt):
    txt = open(rpt).read()
    blk = txt[txt.find("Startpoint"):]
    blk = blk[:blk.find("slack")]
    st = re.search(r"Startpoint:\s*(\S+)", blk)
    t_in = arr = None
    for l in blk.splitlines():
        tk = l.split()
        if st and len(tk) >= 3 and tk[-1] == "(in)" and tk[-2] == st.group(1):
            t_in = float(tk[-4])
        if "data arrival time" in l:
            arr = float(tk[0]); break
    if st and t_in is not None and arr is not None and lo(st.group(1)) in spice_tp:
        der = 1 + float(E["DER"] or 0) / 100
        t_sta = (arr - t_in) / der * 1e-9
        t_sp = spice_tp[lo(st.group(1))]
        print(f"\n  Correlacion con STA (ruta critica {st.group(1)} -> salida, sin el derate de {E['DER']}%):")
        print(f"    STA   : {t_sta*1e12:7.1f} ps")
        print(f"    SPICE : {t_sp*1e12:7.1f} ps   (diferencia {100*(t_sp-t_sta)/t_sta:+.1f}%)")
print(f"\n  Archivos: {sim}/tb.spice, {sim}/sim.log")
PY
fi

echo
echo "Reporte guardado en $OUT/reporte.txt"
