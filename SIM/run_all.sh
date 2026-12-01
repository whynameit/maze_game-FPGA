#!/bin/bash
# Run all testbenches with Icarus Verilog.
# Usage (from the Sim folder):   ./run_all.sh -> unit tests
#                                ./run_all.sh full -> unit tests + whole-game test (a few minutes)
# Waveforms: gtkwave <name>.vcd
cd "$(dirname "$0")"
RTL=../RTL/*.v
TESTS="key_filter_tb game_fsm_tb player_ctrl_tb vga_ctrl_tb"
[ "$1" == "full" ] && TESTS="$TESTS maze_game_tb"

for tb in $TESTS; do
    echo "================ $tb ================"
    iverilog -g2005 -Wall -o $tb.out $tb.v $RTL || { echo "COMPILE ERROR in $tb"; exit 1; }
    vvp -n $tb.out | grep -v "VCD info"
done
