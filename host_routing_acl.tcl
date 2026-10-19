# Host-based routing with a client ACL
#
# For the placeholder host name:
#   - "/download/" is removed from the URI (the target server has no such path)
#   - clients in the data group "internal_networks" are sent to the virtual
#     server /Common/REPLACE_ME_VS
#   - all other clients get "URL Blocked"
#
# Note: the original file had an unconditional virtual-server switch as the
# first step, which made the ACL check unreachable. This version applies the
# ACL. Restore the old behavior by removing the class check if needed.
#
# Placeholders: <host-name>, /Common/REPLACE_ME_VS
# Data group:   internal_networks (type: address)
#
# Events: HTTP_REQUEST

when HTTP_REQUEST {
    if { [HTTP::host] contains "host-name.example.com" } {
        log local0.info "Host=[HTTP::host] client=[IP::client_addr] uri=[HTTP::uri]"

        if { [HTTP::uri] contains "/download/" } {
            HTTP::uri [string map {"/download/" "/"} [HTTP::uri]]
        }

        if { [class exists internal_networks] && [class match [IP::client_addr] equals internal_networks] } {
            virtual /Common/REPLACE_ME_VS
        } else {
            HTTP::respond 200 content "URL Blocked"
        }
    }
}
