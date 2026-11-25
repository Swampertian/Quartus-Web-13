#-------------------------------------------------------------------------------
# compile.tcl -- Laboratorio 8
# Script de compilacao via linha de comando (quartus_sh -t) para o container
# CLI-only, placa DE1 (Cyclone II EP2C20F484C7).
#
# Uso:
#   quartus_sh -t compile.tcl fsm_tabela       (item 1)
#   quartus_sh -t compile.tcl fsm_diagrama     (item 2)
#   quartus_sh -t compile.tcl seq_detector_0101  (item 3)
#   quartus_sh -t compile.tcl ball_logic       (item 4 -- so a logica, sem VGA real)
#   quartus_sh -t compile.tcl ball_vgacon      (item 4 -- circuito completo, com o vgacon real)
#
# O alvo ball_vgacon usa o vgacon.vhd ORIGINAL (fornecido, sem nenhuma
# modificacao -- a versao com a megafuncao altpll de verdade, que so
# funciona dentro do Quartus/ModelSim-Altera, nao no GHDL). Os pinos de
# video (red/green/blue/hsync/vsync) sao lidos DIRETAMENTE do arquivo
# DE1_pin_assignments.csv (mesmo arquivo oficial do curso, evita erro de
# transcricao manual). clk27M e rstn_botao precisam de mapeamento manual
# (nomes de porta diferentes dos nomes no CSV) -- ver import_de1_csv_pin
# abaixo.
#-------------------------------------------------------------------------------

package require ::quartus::project
package require ::quartus::flow

if {$argc != 1} {
    puts "Uso: quartus_sh -t compile.tcl <design>"
    puts "Designs: fsm_tabela fsm_diagrama seq_detector_0101 ball_logic ball_vgacon"
    exit 1
}
set design [lindex $argv 0]

array set design_sources {
    fsm_tabela          {fsm_tabela.vhd}
    fsm_diagrama        {fsm_diagrama.vhd}
    seq_detector_0101   {seq_detector_0101.vhd}
    ball_logic          {ball_logic.vhd}
    ball_vgacon         {vgacon.vhd ball_logic.vhd ball_vgacon.vhd}
    ball_demo_visual    {vgacon.vhd ball_logic.vhd}
}

array set design_top {
    fsm_tabela          fsm_tabela
    fsm_diagrama        fsm_diagrama
    seq_detector_0101   seq_detector_0101
    ball_logic          ball_logic
    ball_vgacon         ball_vgacon
    ball_demo_visual    ball_logic
}

if {![info exists design_sources($design)]} {
    puts "Design desconhecido: $design"
    puts "Opcoes validas: [array names design_sources]"
    exit 1
}

proc assign_bus {prefix pins} {
    set i 0
    foreach pin $pins {
        set_location_assignment $pin -to "${prefix}\[$i\]"
        incr i
    }
}

# Le o DE1_pin_assignments.csv (formato oficial do curso: linhas
# ",<nome>,Location,<PIN_X>,Yes") e retorna um dict nome->pino, so das
# linhas de assignment "Location".
proc read_de1_csv {csv_path} {
    set result [dict create]
    set f [open $csv_path r]
    while {[gets $f line] >= 0} {
        set line [string trim $line "\r\n"]
        if {[string match "#*" $line] || $line eq ""} { continue }
        set fields [split $line ","]
        if {[llength $fields] < 4} { continue }
        set name [lindex $fields 1]
        set atype [lindex $fields 2]
        set value [lindex $fields 3]
        if {$atype eq "Location"} {
            dict set result $name $value
        }
    }
    close $f
    return $result
}

proc assign_pins {design} {
    switch -- $design {
        fsm_tabela -
        fsm_diagrama -
        seq_detector_0101 {
            # Reset e w em chaves; Clock em push button; z em LED
            set_location_assignment PIN_L22 -to Reset
            set_location_assignment PIN_L21 -to w
            set_location_assignment PIN_R22 -to Clock
            set_location_assignment PIN_R20 -to z
        }
        ball_logic {
            # sem pin assignment -- este alvo e' so para conferir sintese/
            # relatorios via CLI (o ball_logic sozinho nao tem porta de
            # video; o teste real na placa e' via ball_vgacon)
        }
        ball_vgacon {
            set csv_pins [read_de1_csv [file normalize DE1_pin_assignments.csv]]

            # red/green/blue/hsync/vsync tem o MESMO nome no CSV e na
            # entidade -- importa direto, sem risco de transcricao manual
            foreach base {red green blue} {
                for {set i 0} {$i < 4} {incr i} {
                    set key "${base}\[${i}\]"
                    if {[dict exists $csv_pins $key]} {
                        set_location_assignment [dict get $csv_pins $key] -to $key
                    } else {
                        puts "AVISO: $key nao encontrado no CSV -- confira o arquivo"
                    }
                }
            }
            foreach s {hsync vsync} {
                if {[dict exists $csv_pins $s]} {
                    set_location_assignment [dict get $csv_pins $s] -to $s
                } else {
                    puts "AVISO: $s nao encontrado no CSV -- confira o arquivo"
                }
            }

            # clk27M e rstn_botao: nomes de porta diferentes dos nomes no
            # CSV (que usa "CLOCK_27[1]" e "KEY[1]") -- mapeamento manual,
            # buscando o valor no mesmo CSV para nao arriscar transcricao.
            # NOTA: este CSV especifico nao tem CLOCK_27[0] nem KEY[0] --
            # se preferir usar KEY[0] (push button mais a esquerda na
            # placa) para o reset, ele e' PIN_R22 (confirmado em labs
            # anteriores deste curso).
            if {[dict exists $csv_pins "CLOCK_27\[1\]"]} {
                set_location_assignment [dict get $csv_pins "CLOCK_27\[1\]"] -to clk27M
            } else {
                puts "AVISO: CLOCK_27\[1\] nao encontrado no CSV -- confira o arquivo"
            }
            if {[dict exists $csv_pins "KEY\[1\]"]} {
                set_location_assignment [dict get $csv_pins "KEY\[1\]"] -to rstn_botao
            } else {
                puts "AVISO: KEY\[1\] nao encontrado no CSV -- confira o arquivo"
            }
        }
    }
}

set project_name $design
set top_level    $design_top($design)

# Sempre recria o projeto do zero (-overwrite) -- mesmo motivo dos labs
# anteriores: reabrir um projeto existente pularia as assignments abaixo.
project_new $project_name -revision $project_name -overwrite

set_global_assignment -name FAMILY "Cyclone II"
set_global_assignment -name DEVICE EP2C20F484C7

set_global_assignment -name TOP_LEVEL_ENTITY $top_level
foreach src $design_sources($design) {
    set_global_assignment -name VHDL_FILE $src
}

assign_pins $design

export_assignments

set ok [catch {execute_flow -compile} result]
if {$ok} {
    puts "ERRO na compilacao de $design: $result"
    project_close
    exit 1
}

puts "Compilacao de $design concluida com sucesso (${project_name}.sof pronto para quartus_pgm)."
project_close
