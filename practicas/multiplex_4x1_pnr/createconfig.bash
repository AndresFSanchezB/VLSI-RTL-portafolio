MOD=$(yosys -p "read_verilog mux4_1.v; hierarchy -auto-top" | grep -oP 'Top module:\s+\\\K\w+' | head -1)
echo "Top: $MOD"
cat > config.yaml <<EOF
DESIGN_NAME: $MOD
VERILOG_FILES: dir::mux4_1.v
CLOCK_PORT: null
CLOCK_PERIOD: 10
FP_SIZING: absolute
DIE_AREA: [0, 0, 60, 60]
EOF
cat config.yaml
librelane config.yaml