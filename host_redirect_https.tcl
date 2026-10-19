# Redirect HTTP requests for the placeholder host to HTTPS
#
# Placeholder: host-name.example.com
#
# Events: HTTP_REQUEST

when HTTP_REQUEST {
    if { [HTTP::host] contains "host-name.example.com" } {
        log local0.info "Redirecting to HTTPS: [HTTP::host][HTTP::uri]"
        HTTP::redirect "https://[HTTP::host][HTTP::uri]"
    }
}
