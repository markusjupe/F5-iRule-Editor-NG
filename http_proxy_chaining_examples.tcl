# HTTP explicit-proxy examples (proxy chaining and URI rewriting)
#
# These are three alternative examples. Each one defines its own
# HTTP_PROXY_REQUEST logic, so use ONE per virtual server and do not combine
# them. Hostnames and addresses are placeholders.
#
# Events: RULE_INIT, HTTP_PROXY_REQUEST, HTTP_REQUEST


##############################################################################
# Example 1: simple proxy chaining
# Requests for *.internal.example.com go to an internal proxy pool directly.
# Everything else is forwarded through the proxy chain.
##############################################################################
when HTTP_PROXY_REQUEST {
    if { [HTTP::method] ne "CONNECT" && [URI::host [HTTP::uri]] ends_with ".internal.example.com" } {
        HTTP::proxy disable
        pool internal_proxy_3128
    } else {
        HTTP::proxy enable
    }
}


##############################################################################
# Example 2: proxy chaining and URI rewriting
# - www.google.com          -> send to the default pool (proxy chaining)
# - www.abc.example         -> rewrite the request to another proxied URL
# - www.def.example         -> convert to a normal (non-proxy) request
##############################################################################
# when HTTP_PROXY_REQUEST {
#     log local0. "[HTTP::method] [HTTP::uri]"
#     switch [string tolower [URI::host [HTTP::uri]]] {
#         "www.google.com" {
#             HTTP::proxy disable
#         }
#         "www.abc.example" {
#             HTTP::uri http://www.google.com/
#         }
#         "www.def.example" {
#             HTTP::uri /def.html
#         }
#     }
# }
#
# when HTTP_REQUEST {
#     log local0. "[HTTP::method] [HTTP::uri]"
# }


##############################################################################
# Example 3: proxy chaining by URL category
# Requires a Secure Web Gateway or URL Filtering subscription.
# Matching categories or hosts bypass the default proxy chain and use the
# "squid" pool with a fixed SNAT address.
##############################################################################
# when RULE_INIT {
#     set static::proxy_chain_categories [list /Common/Restaurants_and_Dining]
#     set static::proxy_chain_debug 1
# }
#
# when HTTP_PROXY_REQUEST {
#     set proxy_chain 0
#
#     if { $static::proxy_chain_debug } { log local0. "URI: [HTTP::uri]" }
#
#     # Category lookup: the reply looks like "<url> <category>"
#     set category [getfield [CATEGORY::lookup [HTTP::uri]] " " 1]
#     if { [lsearch -exact $static::proxy_chain_categories $category] >= 0 } {
#         set proxy_chain 1
#     }
#
#     # Host-based bypass for HTTP
#     if { [URI::host [HTTP::uri]] eq "www.example.com" } {
#         set proxy_chain 1
#     }
#
#     if { $proxy_chain } {
#         if { $static::proxy_chain_debug } {
#             log local0. "Proxy chain bypass: [HTTP::method] [HTTP::uri]"
#         }
#         HTTP::proxy disable
#         snat 192.0.2.10
#         pool squid
#     }
# }
