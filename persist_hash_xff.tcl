# Hash persistence on the original client IP, behind a proxy or load balancer
#
# If X-Forwarded-For is present, its first address (the original client) is
# used as the persistence key. Otherwise the TCP client address is used.
#
# Events: HTTP_REQUEST

when HTTP_REQUEST {
    set xff [HTTP::header value X-Forwarded-For]

    if { $xff ne "" } {
        set key [string trim [lindex [split $xff ","] 0]]
        persist hash $key
        log local0.debug "X-Forwarded-For found, persistence key: $key"
    } else {
        persist hash [IP::client_addr]
        log local0.debug "No X-Forwarded-For, persistence key: [IP::client_addr]"
    }
}
