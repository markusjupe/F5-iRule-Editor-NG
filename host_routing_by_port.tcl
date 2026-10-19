# Host-based routing to another virtual server, selected by local port
#
# For requests whose Host header contains the placeholder host name, the
# local listening port picks the target virtual server. Other ports return
# "URL Blocked".
#
# Placeholders: <host-name>, /Common/REPLACE_ME_VS
#
# Events: HTTP_REQUEST

when HTTP_REQUEST {
    if { [HTTP::host] contains "host-name.example.com" } {
        log local0.info "Host=[HTTP::host] port=[TCP::local_port] client=[IP::client_addr]"

        switch [TCP::local_port] {
            8401 -
            8402 -
            8403 -
            8404 -
            8405 -
            8406 {
                virtual /Common/REPLACE_ME_VS
            }
            default {
                HTTP::respond 200 content "URL Blocked"
            }
        }
    }
}
