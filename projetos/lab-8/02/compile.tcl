package require ::quartus::project
package require ::quartus::flow

set project_name "lab8_02"

project_new $project_name -overwrite

set_global_assignment -name FAMILY "Cyclone II"
set_global_assignment -name DEVICE EP2C20F484C7
set_global_assignment -name VHDL_FILE a.vhd
set_global_assignment -name VHDL_FILE c.vhd
set_global_assignment -name TOP_LEVEL_ENTITY lab8_02

set_location_assignment PIN_L22 -to SW[0]
set_location_assignment PIN_L21 -to SW[1]

set_location_assignment PIN_R22 -to KEY[0]

set_location_assignment PIN_R20 -to LEDR[0]

export_assignments
execute_flow -compile

project_close
