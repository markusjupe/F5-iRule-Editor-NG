# SMTP relay: use a fixed SNAT address for allowed relay clients
#
# Clients in the data group "smtp_relay_allowed" are SNATed to a fixed IP
# that the mail server accepts for relaying. All other clients use automap.
#
# Data group:  smtp_relay_allowed  (type: address)
#
# Events:      CLIENT_ACCEPTED

when CLIENT_ACCEPTED {
    # Fixed relay source address that the mail server allows
    set relay_snat_ip "192.0.2.31"

    if { [class exists smtp_relay_allowed] && [class match [IP::client_addr] equals smtp_relay_allowed] } {
        snat $relay_snat_ip
    } else {
        snat automap
    }
}
