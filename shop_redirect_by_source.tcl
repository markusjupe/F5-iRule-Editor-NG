# Shop host routing: admin/backend paths are redirected or sent to a secure pool
# depending on the client's source address
#
# Host:   shop.example.com
# Data group "internal_clients" (type: address) lists clients that may reach
# the admin paths directly.
#
# - Internal clients on port 80:
#     * admin paths -> redirected to HTTPS
#     * /tcc*       -> pool shop_secure_pool
# - All other clients:
#     * admin paths and /tcc* -> redirected back to http://shop.example.com
#
# Events: HTTP_REQUEST

when HTTP_REQUEST {
    if { [HTTP::host] ne "shop.example.com" } {
        return
    }

    # Paths that must be served over HTTPS for internal clients
    set admin_paths [list \
        "/shop/SLDSystem" "/shop/WFS/SLDSystem" "/shop/CCS/SLDSystem" \
        "/shop/SMC" "/shop/WFS/SMC" "/shop/CCS/SMC" \
        "/shop/PrcSystem" "/shop/WFS/PrcSystem" "/shop/CCS/PrcSystem" \
        "/shop/statistics" \
    ]

    set uri [HTTP::uri]
    set is_admin 0
    foreach p $admin_paths {
        if { [string match "$p*" $uri] } {
            set is_admin 1
            break
        }
    }
    set is_tcc [string match "/tcc*" $uri]

    if { [class exists internal_clients] && [class match [IP::client_addr] equals internal_clients] } {
        if { $is_admin && [TCP::local_port] == 80 } {
            HTTP::redirect "https://[HTTP::host][HTTP::uri]"
        } elseif { $is_tcc } {
            pool shop_secure_pool
        }
    } else {
        if { $is_admin || $is_tcc } {
            HTTP::redirect "http://[HTTP::host]"
        }
    }
}
