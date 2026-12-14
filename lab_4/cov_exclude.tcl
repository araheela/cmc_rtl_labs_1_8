# Excludes from the code coverage of the traffic light the items that no test
# can cover, with the reason of each exclusion, and saves the exclusions in
# traffic_light.vRefine. cov_code.tcl applies them to the next reports.
#   imc -nocopyright -exec cov_exclude.tcl
load -run cov_work/scope/test

# timer[3] never toggles: TIMER_WIDTH = 4 allows durations up to 16 cycles,
# but no state waits longer than MAX_GREEN = 8 cycles, so the timer stops at 7
# (3'b111) and its bit 3 stays 0. It would toggle with MAX_GREEN > 8.
exclude -inst traffic_light -toggle timer\[3\] \
        -comment "Unreachable with MAX_GREEN = 8: the timer stops at 7"

save -refinement traffic_light.vRefine
exit
