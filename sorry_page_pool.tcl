# Fail over to a "sorry" pool when the primary pool has no active members
#
# Configure a pool named "my_sorry_pool" that serves a static notice page.
#
# Events: HTTP_REQUEST

when HTTP_REQUEST {
    set vs_pool [LB::server pool]

    if { [active_members $vs_pool] < 1 } {
        log local0.warning "No active members in $vs_pool for [IP::client_addr] requesting [HTTP::uri], using sorry pool"
        pool my_sorry_pool
    }
}
