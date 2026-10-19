# Remote High-Speed Logging (HSL) per IP protocol
#
# Logs a connection for these IP protocols:
#     1 ICMP   6 TCP   17 UDP   47 GRE   50 ESP
# Other protocols are ignored.
#
# Configuration: Log Publisher /Common/Log-Publisher_Remote_HSL
# Reference:     https://en.wikipedia.org/wiki/List_of_IP_protocol_numbers
#
# Note: CLIENT_ACCEPTED only fires for TCP flows, so this rule only sees
# TCP connections on a standard virtual server. For other protocols, use an
# IP-protocol virtual server with a flow-based event.
#
# Events: RULE_INIT, CLIENT_ACCEPTED, CLIENT_CLOSED

when RULE_INIT {
    array set static::proto_names {
        1  ICMP
        6  TCP
        17 UDP
        47 GRE
        50 ESP
    }
}

when CLIENT_ACCEPTED {
    set protocol [IP::protocol]
    if { ![info exists static::proto_names($protocol)] } {
        return
    }

    set my_hsl [HSL::open -publisher /Common/Log-Publisher_Remote_HSL]
    set req_start_time [clock format [clock seconds] -format "%Y/%m/%d %H:%M:%S"]
    set source_ip      [IP::client_addr]
    set dest_ip        [IP::local_addr]
    set proto_name     $static::proto_names($protocol)

    set msg "HSL: IP-PROTOCOL=$protocol ($proto_name) Request-Time=$req_start_time SOURCE_IP=$source_ip DEST_IP=$dest_ip"
    HSL::send $my_hsl $msg
    log local0.info $msg
}

when CLIENT_CLOSED {
    catch { unset my_hsl }
}
