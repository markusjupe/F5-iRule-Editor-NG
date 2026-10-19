# SNAT exemption for IPsec destinations
#
# Traffic to destinations listed in data group "nat_exempt_ipsec" keeps its
# source address (SNAT none), which IPsec tunnels need. All other traffic
# uses automap.
#
# Data group:  nat_exempt_ipsec  (type: address)
#
# Events:      CLIENT_ACCEPTED

when CLIENT_ACCEPTED {
    if { [class exists nat_exempt_ipsec] && [class match [IP::local_addr] equals nat_exempt_ipsec] } {
        snat none
    } else {
        snat automap
    }
    log local0.info "Connection accepted for destination [IP::local_addr]"
}
