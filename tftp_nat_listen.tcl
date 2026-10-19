# TFTP through a NAT virtual server, using the iRule "listen" command
#
# The client sends the request to the virtual server on UDP/69. The rule
# opens a return path for the TFTP data connection, which uses a new
# ephemeral port chosen by the server, and sends it back to the client.
#
# Reference configuration (tmsh, not iRule syntax, kept here for reference):
#
#   virtual V_TFTP_NAT_VS {
#      destination 192.0.2.10:tftp
#      snatpool V_TFTP_SNAT
#      ip protocol udp
#      pool V_TFTP_NAT_POOL
#      rules { irule_TFTP_Server }
#   }
#   monitor V_TFTP_MONITOR {
#      defaults from udp
#   }
#   pool V_TFTP_NAT_POOL {
#      monitor all V_TFTP_MONITOR
#      members 192.0.2.20:tftp 192.0.2.21:tftp
#   }
#
# Events: SERVER_CONNECTED

when SERVER_CONNECTED {
    listen {
        proto 17
        timeout 60
        bind [LINK::vlan_id] [IP::local_addr] [peer {UDP::client_port}]
        server [peer {client_addr}] [peer {UDP::client_port}]
        allow [IP::server_addr]
    }
}
