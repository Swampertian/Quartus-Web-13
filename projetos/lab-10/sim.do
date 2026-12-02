#-------------------------------------------------------------------------------
# sim.do -- Laboratorio 10 (processador m1ps)
# Compila os DUTs + testbenches e simula um design (variavel DESIGN),
# gravando um dump VCD -- 100% em modo batch.
#
# IMPORTANTE: usa memory_SIM.vhd (parser de .mif via std.textio) em vez de
# memory.vhd -- o ModelSim/GHDL nao processam o atributo "ram_init_file"
# (diretiva de sintese exclusiva do Quartus), entao a memoria de
# instrucoes nunca carregaria o .mif em simulacao pura sem isso. Para a
# SINTESE real, o compile.tcl usa o memory.vhd original, sem modificacoes.
# fibonacci.mif e dmemory.mif precisam estar na mesma pasta deste script.
#
# Uso em lote:
#   vsim -c -do "quietly set DESIGN processor; quietly set RUNTIME 2000ns; do sim.do"
#   vsim -c -do "quietly set DESIGN processor_addi; quietly set RUNTIME 10000ns; do sim.do"
#       (use fibonacci2.mif renomeado para fibonacci.mif -- ADDI, n=8)
#   vsim -c -do "quietly set DESIGN processor_halt; quietly set RUNTIME 500ns; do sim.do"
#       (precisa de um fibonacci.mif de teste proprio, com uma instrucao halt)
#
# Uso interativo (GUI, opcional):
#   vsim -do "quietly set BATCH 0; quietly set DESIGN processor; quietly set RUNTIME 2000ns; do sim.do"
#-------------------------------------------------------------------------------

if {![info exists DESIGN]} {
    quietly set DESIGN "processor"
}

if {![info exists RUNTIME]} {
    quietly set RUNTIME "2000ns"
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

# --- Compila tudo (ordem de dependencia) ---
vcom -93 pack.vhd
vcom -93 UC.vhd
vcom -93 PC.vhd
vcom -93 ALU.vhd
vcom -93 reg.vhd
vcom -93 bank.vhd
vcom -93 memory_SIM.vhd
vcom -93 UC_halt.vhd
vcom -93 UC_addi.vhd
vcom -93 imm_extend_mux.vhd
vcom -93 processor.vhd
vcom -93 processor_halt.vhd
vcom -93 processor_addi.vhd
vcom -93 tb_processor.vhd
vcom -93 tb_processor_halt.vhd
vcom -93 tb_processor_addi.vhd

set tb_name "tb_${DESIGN}"
set vcd_file "${DESIGN}.vcd"

vsim -voptargs=+acc $tb_name

vcd file $vcd_file
vcd add -r sim:/$tb_name/*

add wave -radix hexadecimal sim:/$tb_name/*

run $RUNTIME

vcd flush

puts "VCD gravado em: $vcd_file  (abra com: gtkwave $vcd_file)"

if {$BATCH} {
    quit -sim
    quit -f
}
