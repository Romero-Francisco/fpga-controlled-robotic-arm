# Recreates the Vivado project for the Basys 3 (XC7A35T-1CPG236C)
# and generates the bitstream.
# Usage, from the repository root:
#   vivado -mode batch -source vivado/create_project.tcl
# The project is created in vivado/build/ (ignored by git).

set root [file normalize [file join [file dirname [info script]] ..]]

create_project brazo [file join $root vivado build] -part xc7a35tcpg236-1 -force
add_files [file join $root rtl brazo.vhd]
add_files -fileset constrs_1 [file join $root constraints basys3.xdc]
set_property top brazo [current_fileset]

launch_runs impl_1 -to_step write_bitstream -jobs 2
wait_on_run impl_1

puts "Bitstream: [file join $root vivado build brazo.runs impl_1 brazo.bit]"
