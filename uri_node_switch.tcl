# Send requests to a specific node based on the URI
#
# - URIs containing "fast.jpg"  -> node 192.0.2.10
# - URIs containing "broken.gif" -> node 192.0.2.30
# - URIs containing "f5"        -> redirect to https://www.f5.com
# - everything else             -> test_pool
#
# Events: HTTP_REQUEST

when HTTP_REQUEST {
    switch -glob [HTTP::uri] {
        "*fast.jpg*" {
            node 192.0.2.10
        }
        "*broken.gif*" {
            node 192.0.2.30
        }
        "*f5*" {
            HTTP::redirect "https://www.f5.com/"
        }
        default {
            pool test_pool
        }
    }
}
