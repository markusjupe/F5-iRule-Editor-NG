# Rewrite http:// links to https:// in text responses, and fix Location headers
#
# - Requests: no compression, so the response body can be rewritten
# - Responses:
#     * Location header: http:// is changed to https://
#     * Text bodies:     every http:// is changed to https:// with STREAM
#
# Events: HTTP_REQUEST, HTTP_RESPONSE

when HTTP_REQUEST {
    # Ask the server not to compress the response
    HTTP::header remove Accept-Encoding

    # Do not stream the request side
    STREAM::disable
}

when HTTP_RESPONSE {
    # Fix redirects that point back to plain HTTP
    if { [HTTP::header exists Location] } {
        HTTP::header replace Location [string map {"http://" "https://"} [HTTP::header Location]]
    }

    # Rewrite links in text content only
    if { [HTTP::header Content-Type] contains "text" } {
        STREAM::expression {@http://@https://@}
        STREAM::enable
    }
}
