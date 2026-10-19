# Bandwidth limit per client, and fixed pool for one host
#
# - Clients in "bandwidth_limited_clients" (type: address) get the rate class
#   "exch_rate_1M" (1 MBit/s). Create that rate class first.
# - One specific client is always sent to pool "my_pool".
#
# Events: CLIENT_ACCEPTED

when CLIENT_ACCEPTED {
    if { [IP::addr [IP::client_addr] equals 192.0.2.10] } {
        pool my_pool
    }

    if { [class exists bandwidth_limited_clients] && [class match [IP::remote_addr] equals bandwidth_limited_clients] } {
        rate-class exch_rate_1M
    }
}
