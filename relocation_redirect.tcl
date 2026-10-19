# Relocation redirect for a moved website, with an exemption for internal clients
#
# - Requests under /move are never redirected (the relocation notice itself)
# - Clients in the data group "allowed_clients" stay on the default pool
#   while it has active members
# - All other clients are redirected to the new domain
#
# Data group:  allowed_clients  (type: address)
#
# Events:      HTTP_REQUEST

when HTTP_REQUEST {
    if { [HTTP::uri] contains "/move" } {
        return
    }

    set default_pool [LB::server pool]

    if { [class exists allowed_clients] && [class match [IP::client_addr] equals allowed_clients] } {
        if { [active_members $default_pool] >= 1 } {
            pool $default_pool
        }
        return
    }

    switch -- [HTTP::host] {
        "www.old-domain.example" -
        "old-domain.example"     {
            HTTP::redirect "https://www.new-domain.example/move.html"
        }
        "www.old-shop.example"   {
            HTTP::redirect "https://www.new-shop.example/move.html"
        }
    }
}
