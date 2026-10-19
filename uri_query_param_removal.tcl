# Strip a query-string parameter from the request URI before it reaches the server
#
# Example parameter: X-EXAMPLE-CONTEXT=<value>
#
# The name=value pair is removed, and any separator characters it leaves
# behind ("&&", a leading "?&" or a trailing "&") are cleaned up.
# The parameter value is not logged, since it may be session data.
#
# Events:   HTTP_REQUEST

when HTTP_REQUEST {
    set param_name "X-EXAMPLE-CONTEXT"

    if { [HTTP::query] contains "${param_name}=" } {
        set uri         [HTTP::uri]
        set param_value [URI::query $uri $param_name]

        # Remove the pair, then tidy up the separators it leaves behind
        set new_uri [string map [list "${param_name}=${param_value}" ""] $uri]
        set new_uri [string map {"&&" "&" "?&" "?"} $new_uri]
        set new_uri [string trimright $new_uri "&"]

        HTTP::uri $new_uri
        log local0.info "Removed $param_name from URI: [HTTP::path]"
    }
}
