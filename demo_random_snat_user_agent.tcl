# DEMO: random SNAT address per connection and random User-Agent per request
#
# - Each connection gets a random SNAT address and is sent to the virtual
#   server "avr_vs2" (for example, to generate varied traffic for AVR reports).
# - Each request gets a random User-Agent from the data group "random_agents".
#   The random index uses the size of that data group, so adding or removing
#   entries needs no code change.
#
# Data group:  random_agents  (type: string, value = User-Agent string)
#
# Events:      CLIENT_ACCEPTED, HTTP_REQUEST

when CLIENT_ACCEPTED {
    snat [format "%d.%d.%d.%d" \
        [expr {int(rand() * 255)}] \
        [expr {int(rand() * 255)}] \
        [expr {int(rand() * 255)}] \
        [expr {int(rand() * 254) + 1}]]

    virtual avr_vs2
}

when HTTP_REQUEST {
    set agent_count [class size random_agents]
    if { $agent_count > 0 } {
        set my_index [expr {int(rand() * $agent_count)}]
        HTTP::header replace User-Agent [class element -value $my_index random_agents]
    }
}
