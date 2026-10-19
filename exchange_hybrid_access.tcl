# Exchange hybrid access: allow only listed client networks to reach the
# EWS and Autodiscover endpoints, and send their traffic to the right pool.
#
# Traffic from clients not in "hybrid_allowed_clients" is dropped.
# For allowed clients, the APM check is disabled for the two endpoints
# (ACCESS::disable). The path is temporarily renamed so the request matches
# the pool, then restored in HTTP_REQUEST_RELEASE.
#
# Data group:  hybrid_allowed_clients  (type: address)
# Pools:       /Common/EXCH.app/EXCH_ews_pool, /Common/EXCH.app/EXCH_ad_pool
#
# Events:      HTTP_REQUEST, HTTP_REQUEST_RELEASE

priority 1

when HTTP_REQUEST {
    set is_disabled 0

    if { [class exists hybrid_allowed_clients] && [class match [IP::client_addr] equals hybrid_allowed_clients] } {
        switch -glob [string tolower [HTTP::path]] {
            "/ews/mrsproxy.svc" -
            "/ews/exchange.asmx/wssecurity" {
                set is_disabled 1
                set path [HTTP::path]
                ACCESS::disable
                HTTP::path _disable-$path
                pool /Common/EXCH.app/EXCH_ews_pool
                log local0.info "EWS hybrid access allowed: client [IP::client_addr] host [HTTP::host]"
            }
            "/autodiscover/autodiscover.svc/wssecurity" -
            "/autodiscover/autodiscover.svc" {
                set is_disabled 1
                set path [HTTP::path]
                ACCESS::disable
                HTTP::path _disable-$path
                pool /Common/EXCH.app/EXCH_ad_pool
                log local0.info "Autodiscover hybrid access allowed: client [IP::client_addr] host [HTTP::host]"
            }
        }
    } else {
        drop
        log local0.warning "Hybrid access denied: client [IP::client_addr] host [HTTP::host] uri [HTTP::uri]"
    }
}

when HTTP_REQUEST_RELEASE {
    # Restore the original path after the request has been routed
    if { $is_disabled == 1 && [info exists path] } {
        HTTP::path $path
    }
    catch { unset is_disabled }
    catch { unset path }
}
