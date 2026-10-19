# Accept clients only on a given client-side source port range
#
# Connections whose client port (on the client-side listener) is between
# 49000 and 60000 go to Pool_Web. All other connections are rejected.
#
# Events: CLIENT_ACCEPTED

when CLIENT_ACCEPTED {
    set client_remote "[IP::client_addr]:[TCP::client_port]"
    set client_local  "[IP::local_addr clientside]:[TCP::local_port clientside]"
    set local_port    [TCP::local_port clientside]

    if { $local_port >= 49000 && $local_port <= 60000 } {
        pool Pool_Web
        log local0.info "Connection accepted: client($client_remote) <-> ($client_local)"
    } else {
        log local0.info "Connection rejected: client($client_remote) <-> ($client_local)"
        reject
    }
}
