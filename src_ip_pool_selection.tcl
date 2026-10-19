# Select the pool by client source IP
#
# The original rules used long nested if/else chains, one branch per source
# range. This version uses one data group that maps client networks to pool
# names, which is easier to maintain.
#
# Data group:  src_pool_map  (type: address, value = pool name)
#     Example entries:
#         192.0.2.0/24    -> pool_region_01
#         198.51.100.0/24 -> pool_region_02
#
# Clients that match no entry use the default pool "pool_default".
#
# Variants at the bottom show two other patterns (health check, and
# "stay on pool_a if it has members"). Use one at a time.
#
# Events: CLIENT_ACCEPTED

when CLIENT_ACCEPTED {
    if { [class exists src_pool_map] } {
        set target_pool [class match -value [IP::client_addr] equals src_pool_map]
        if { $target_pool ne "" } {
            pool $target_pool
            return
        }
    }
    pool pool_default
}

# --- Variant A: single network to pool_a, else pool_b ----------------------
# when CLIENT_ACCEPTED {
#     if { [class match [IP::client_addr] equals src_net_a] } {
#         pool pool_a
#     } else {
#         pool pool_b
#     }
# }

# --- Variant B: pool_a only if it has active members, else pool_b ----------
# when CLIENT_ACCEPTED {
#     if { [class match [IP::client_addr] equals src_net_a] && [active_members pool_a] >= 1 } {
#         pool pool_a
#     } else {
#         pool pool_b
#     }
# }

# --- Variant C: use the pool only while a given member is up ----------------
# when CLIENT_ACCEPTED {
#     if { [class match [IP::client_addr] equals src_net_a] \
#          && [LB::status pool pool_region_01 member 192.0.2.21 22] eq "up" } {
#         pool pool_region_01
#     } else {
#         pool pool_region_02
#     }
# }
