vlib work
vcom a.vhd
vcom b.vhd
vsim -c work.tb_state_machine
vcd file state_machine.vcd
vcd add -r /*
run 160 ns
quit -f
