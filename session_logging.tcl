# Log client and server connection details
#
# Events: CLIENT_ACCEPTED, SERVER_CONNECTED

when CLIENT_ACCEPTED {
    set client "[IP::client_addr]:[TCP::client_port]"
    log local0.info "Client connection accepted from $client"
}

when SERVER_CONNECTED {
    set server "[IP::server_addr]:[TCP::server_port]"
    log local0.info "Server connection to $server established for client $client"
}
