#-------------------------------------------------------------------------------
# compile.tcl -- Laboratorio 10 (processador m1ps)
# Script de compilacao via linha de comando (quartus_sh -t) para o container
# CLI-only, placa DE1 (Cyclone II EP2C20F484C7).
#
# Uso:
#   quartus_sh -t compile.tcl bank              (Trabalho 1 -- so' relatorios)
#   quartus_sh -t compile.tcl memory            (Trabalho 2 -- so' relatorios)
#   quartus_sh -t compile.tcl processor         (Trabalho 3 -- compilar/simular)
#   quartus_sh -t compile.tcl processor_halt    (Trabalho 7)
#   quartus_sh -t compile.tcl processor_addi    (Trabalhos 8/9)
#   quartus_sh -t compile.tcl mM_toplevel       (Trabalho 6 -- 1a execucao, processador base)
#   quartus_sh -t compile.tcl mM_toplevel_halt  (Trabalho 6 reexecutado p/ Trabalho 7 -- HALT)
#   quartus_sh -t compile.tcl mM_toplevel_addi  (Trabalho 6 reexecutado p/ Trabalho 9 -- ADDI+HALT)
#
# Todos os arquivos .vhd, alem de fibonacci.mif/dmemory.mif e
# DE1_pin_assignments.csv, precisam estar na mesma pasta deste script.
#
# mM_toplevel e' o UNICO alvo com pin assignment (os demais nao tem
# interface pratica para switches/LEDs da placa, e o enunciado so pede
# teste real na placa para os Trabalhos 5/6). Os pinos de
# SW/HEX0-3/KEY/LEDR/LEDG/VGA_* sao lidos diretamente do
# DE1_pin_assignments.csv (nomes batem exatamente com as portas do
# mM_toplevel, sem necessidade de mapeamento manual).
#
# NOTA: o alvo "processor" (nome do projeto/comando) compila a entidade
# VHDL "m1ps_processor" (nome DIFERENTE) -- pack.vhd declara um
# "PACKAGE Processor", e VHDL e' case-insensitive, entao uma entidade
# chamada "processor" colidiria com esse pacote (erro real no Quartus:
# "primary unit already exists in library work"). Ver a nota no cabecalho
# de processor.vhd para mais detalhes.
#
# NOTA 2: todo o projeto usa so' a biblioteca "work" (a padrao do
# Quartus) -- nao ha nenhuma biblioteca "Packages" separada. As
# referencias internas entre arquivos (bindings, instanciacao direta de
# entidade) usam todas "work.X".
#-------------------------------------------------------------------------------

package require ::quartus::project
package require ::quartus::flow

if {$argc != 1} {
    puts "Uso: quartus_sh -t compile.tcl <design>"
    puts "Designs: bank memory processor processor_halt processor_addi mM_toplevel mM_toplevel_halt mM_toplevel_addi"
    exit 1
}
set design [lindex $argv 0]

set fontes_comuns {pack.vhd UC.vhd PC.vhd ALU.vhd reg.vhd bank.vhd memory.vhd}
set fontes_mm {mM_suporte.vhd}

array set design_sources [list \
    bank             $fontes_comuns \
    memory           $fontes_comuns \
    processor        [concat $fontes_comuns {processor.vhd}] \
    processor_halt   [concat $fontes_comuns {UC_halt.vhd processor_halt.vhd}] \
    processor_addi   [concat $fontes_comuns {UC_addi.vhd imm_extend_mux.vhd processor_addi.vhd}] \
    mM_toplevel      [concat $fontes_comuns $fontes_mm {processor.vhd mM_toplevel.vhd}] \
    mM_toplevel_halt [concat $fontes_comuns $fontes_mm {UC_halt.vhd processor_halt.vhd mM_toplevel_halt.vhd}] \
    mM_toplevel_addi [concat $fontes_comuns $fontes_mm {decoder_7seg_hex.vhd UC_addi.vhd imm_extend_mux.vhd processor_addi.vhd mM_toplevel_addi.vhd}] \
]

array set design_top {
    bank             bank
    memory           memory
    processor        m1ps_processor
    processor_halt   processor_halt
    processor_addi   processor_addi
    mM_toplevel      mM_toplevel
    mM_toplevel_halt mM_toplevel_halt
    mM_toplevel_addi mM_toplevel_addi
}

if {![info exists design_sources($design)]} {
    puts "Design desconhecido: $design"
    puts "Opcoes validas: [array names design_sources]"
    exit 1
}

# Le o DE1_pin_assignments.csv (formato oficial do curso) e retorna um
# dict nome->pino, so das linhas de assignment "Location".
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

proc assign_pins_mM_toplevel {} {
    set csv_pins [read_de1_csv [file normalize DE1_pin_assignments.csv]]

    set_location_assignment [dict get $csv_pins "CLOCK_50"] -to CLOCK_50

    foreach base {SW HEX0 HEX1 HEX2 HEX3 LEDR LEDG KEY} {
        set largura 10
        if {$base eq "HEX0" || $base eq "HEX1" || $base eq "HEX2" || $base eq "HEX3"} { set largura 7 }
        if {$base eq "LEDG"} { set largura 8 }
        if {$base eq "KEY"} { set largura 4 }
        for {set i 0} {$i < $largura} {incr i} {
            set key "${base}\[${i}\]"
            if {[dict exists $csv_pins $key]} {
                set_location_assignment [dict get $csv_pins $key] -to $key
            } else {
                puts "AVISO: $key nao encontrado no CSV -- confira o arquivo"
            }
        }
    }
    foreach s {VGA_HS VGA_VS} {
        if {[dict exists $csv_pins $s]} {
            set_location_assignment [dict get $csv_pins $s] -to $s
        } else {
            puts "AVISO: $s nao encontrado no CSV -- confira o arquivo"
        }
    }
    foreach base {VGA_R VGA_G VGA_B} {
        for {set i 0} {$i < 4} {incr i} {
            set key "${base}\[${i}\]"
            if {[dict exists $csv_pins $key]} {
                set_location_assignment [dict get $csv_pins $key] -to $key
            } else {
                puts "AVISO: $key nao encontrado no CSV -- confira o arquivo"
            }
        }
    }
}

set project_name $design
set top_level    $design_top($design)

# Limpeza forcada de qualquer estado residual de compilacoes anteriores
# deste MESMO alvo -- o "-overwrite" do project_new nao garante limpar
# assignments/arquivos de projeto residuais de rodadas anteriores (por
# exemplo, apos trocar quais fontes um alvo usa entre uma tentativa e
# outra). Isso evita misturar configuracao antiga com nova.
foreach arquivo_projeto [list "${project_name}.qpf" "${project_name}.qsf"] {
    if {[file exists $arquivo_projeto]} {
        file delete -force $arquivo_projeto
    }
}
foreach pasta_projeto [list "db" "incremental_db" "output_files" "greybox_tmp" ".qsys_edit"] {
    if {[file exists $pasta_projeto]} {
        file delete -force $pasta_projeto
    }
}

project_new $project_name -revision $project_name -overwrite

set_global_assignment -name FAMILY "Cyclone II"
set_global_assignment -name DEVICE EP2C20F484C7

set_global_assignment -name TOP_LEVEL_ENTITY $top_level
foreach src $design_sources($design) {
    # Tudo na biblioteca "work" (a padrao do Quartus) -- nenhuma
    # biblioteca "Packages" separada. Todos os arquivos VHDL (incluindo
    # os do pacote base do curso) usam so' referencias "work.X" entre si.
    set_global_assignment -name VHDL_FILE $src
}

if {$design eq "mM_toplevel" || $design eq "mM_toplevel_halt" || $design eq "mM_toplevel_addi"} {
    assign_pins_mM_toplevel
}

export_assignments

set ok [catch {execute_flow -compile} result]
if {$ok} {
    puts "ERRO na compilacao de $design: $result"
    project_close
    exit 1
}

puts "Compilacao de $design concluida com sucesso (${project_name}.sof pronto)."
project_close
