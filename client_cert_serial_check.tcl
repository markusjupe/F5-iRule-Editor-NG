# Client certificate serial number allowlist
#
# Requires a client SSL profile that requests/requires a client certificate.
# Only clients whose certificate serial number is in the data group below
# are allowed through; everything else is reset.
#
# Data group:  allowed_cert_serials  (type: string)
#              Values are serial numbers in the format returned by
#              X509::serial_number (lower-case hex, colon separated).
#
# Events:      CLIENTSSL_CLIENTCERT

when CLIENTSSL_CLIENTCERT {
    # No certificate presented: reset the connection
    if { [SSL::cert count] == 0 } {
        reject
        return
    }

    set serial [X509::serial_number [SSL::cert 0]]
    log local0.info "Client certificate received, serial: $serial"

    if { [class exists allowed_cert_serials] && [class match $serial equals allowed_cert_serials] } {
        log local0.info "Client certificate accepted, serial: $serial"
    } else {
        log local0.warning "Client certificate rejected, serial not in allowlist: $serial"
        reject
    }
}
