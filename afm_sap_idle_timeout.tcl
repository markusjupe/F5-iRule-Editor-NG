# AFM: extend idle timeout for SAP connections
#
# Purpose:  Keep long-lived SAP sessions from being dropped by the default
#           idle timeout. Applies to the virtual server carrying SAP traffic.
# Events:   CLIENT_ACCEPTED

when CLIENT_ACCEPTED {
    # Idle timeout in seconds (3600 = 1 hour)
    IP::idle_timeout 3600

    set destination [IP::local_addr]
    log local0.info "AFM iRule: SAP connection accepted for destination $destination"
}
