# Set a 60-second idle timeout for UDP (IP protocol 17) client connections
#
# Events: CLIENT_ACCEPTED

when CLIENT_ACCEPTED {
    if { [IP::protocol] == 17 } {
        IP::idle_timeout 60
        log local0.info "UDP idle timeout 60s, client [IP::client_addr]:[UDP::client_port]"
    }
}
