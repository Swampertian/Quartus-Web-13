#-------------------------------------------------------------------------------
# sim.do -- Laboratorio 8
# Compila os DUTs + testbenches e simula um design (variavel DESIGN),
# gravando um dump VCD -- 100% em modo batch.
#
# ATENCAO: use --stop-time (ou aqui, o vsim "run" com tempo explicito) --
# os testbenches deste laboratorio tem um clock livre que nunca para
# sozinho. Os defaults abaixo (RUNTIME) ja cobrem os testbenches de
# verificacao normalmente, mas ajuste se for rodar tb_ball_logic (que faz
# a varredura completa de limpeza, mais lento) ou tb_ball_vgacon (que
# precisa de ~1.300.052 ciclos de clk27M para o teste de integracao
# completo -- RUNTIME=13001us cobre com folga).
#
# O alvo ball_vgacon usa vga_pll_SIM/dual_clock_ram_SIM/vgacon_SIM (o
# mesmo conteudo do vgacon.vhd ORIGINAL fornecido, so separado em arquivos
# e com a megafuncao altpll trocada por um passa-direto -- ela so roda
# dentro do Quartus/ModelSim-Altera, nao no GHDL/ModelSim puro). Para a
# SINTESE real, o compile.tcl usa o vgacon.vhd original, sem modificacoes.
#
# Uso em lote:
#   vsim -c -do sim.do
#       -> compila tudo, simula fsm_tabela (default), gera .vcd, fecha
#   vsim -c -do "quietly set DESIGN fsm_diagrama; do sim.do"
#   vsim -c -do "quietly set DESIGN seq_detector_0101; do sim.do"
#   vsim -c -do "quietly set DESIGN ball_logic; quietly set RUNTIME 10ms; do sim.do"
#   vsim -c -do "quietly set DESIGN ball_vgacon; quietly set RUNTIME 13001us; do sim.do"
#   vsim -c -do "quietly set DESIGN ball_demo_visual; do sim.do"
#       -> SEM asserts -- so gera 800 ticks de movimento (varios quiques,
#       varias cores) para servir de exemplo visual com vcd_to_frames.py.
#       RUNTIME default (10us) ja e' suficiente (800 ticks levam ~8us).
#
# Para o preview visual (item 4), depois de gerar o VCD:
#   python3 vcd_to_frames.py ball_demo_visual.vcd --frames 20   (rastro rico, recomendado)
#   python3 vcd_to_frames.py ball_logic.vcd --frames 20         (so a verificacao, poucos quiques)
#
# Uso interativo (GUI, opcional):
#   vsim -do "quietly set BATCH 0; quietly set DESIGN ball_logic; quietly set RUNTIME 10ms; do sim.do"
#-------------------------------------------------------------------------------

if {![info exists DESIGN]} {
    quietly set DESIGN "ball_logic"
}

if {![info exists RUNTIME]} {
    quietly set RUNTIME "10us"
}

if {![info exists BATCH]} {
    quietly set BATCH 1
}

# --- Biblioteca de trabalho ---
if {[file exists work]} {
    vdel -lib work -all
}
vlib work
vmap work work

# --- Compila tudo (ordem de dependencia: PLL/RAM antes de vgacon) ---
# (so' compila os arquivos presentes nesta pasta -- os FSMs das questoes
#  1 e 2 ficam em ../01 e ../02)
foreach f {fsm_tabela.vhd fsm_diagrama.vhd seq_detector_0101.vhd ball_logic.vhd vga_pll_SIM.vhd dual_clock_ram_SIM.vhd vgacon_SIM.vhd ball_vgacon.vhd tb_fsm_tabela.vhd tb_fsm_diagrama.vhd tb_seq_detector_0101.vhd tb_ball_logic.vhd tb_ball_vgacon.vhd tb_ball_demo_visual.vhd} {
    if {[file exists $f]} { vcom -93 $f }
}

set tb_name "tb_${DESIGN}"
set vcd_file "${DESIGN}.vcd"

vsim -voptargs=+acc $tb_name

# --- Dump VCD (funciona em modo batch, sem GUI) ---
vcd file $vcd_file
vcd add -r sim:/$tb_name/*

add wave -radix binary sim:/$tb_name/*

run $RUNTIME

vcd flush

puts "VCD gravado em: $vcd_file  (abra com: gtkwave $vcd_file)"
if {$DESIGN eq "ball_logic" || $DESIGN eq "ball_demo_visual"} {
    puts "Preview visual: python3 vcd_to_frames.py $vcd_file --frames 20"
}

if {$BATCH} {
    quit -sim
    quit -f
}
