# Rewrite an internal backend host name in text responses, and redirect a
# legacy URL to the backend host
#
# - Requests: no compression (so STREAM can read the body), no streaming
# - Legacy proxy URL is redirected to the backend host name
# - Responses: text content only; internal host name replaced with the
#   public host name via STREAM
#
# All host names are placeholders (RFC 2606 / example.*).
#
# Events:   HTTP_REQUEST, HTTP_RESPONSE

when HTTP_REQUEST {
    # Do not stream the request side
    STREAM::disable

    # Ask the server not to compress, otherwise STREAM cannot match the body
    HTTP::header remove "Accept-Encoding"

    # Example: redirect a legacy proxy URL to the backend host name
    if { [HTTP::uri] contains "/legacy/proxy.ibr?url=http%3A%2F%2Fapp.example.com%2Fservice" } {
        HTTP::redirect [string map {"app.example.com" "backend-01.example.internal"} [HTTP::uri]]
    }
}

when HTTP_RESPONSE {
    # Only text content (HTML, JS, CSS, ...) can contain host names
    if { [HTTP::header value Content-Type] contains "text" } {
        # Replace "backend-01.example.internal:80" and "backend-01" with the public host name
        STREAM::expression {@backend-01.example.internal:80@app.example.com@ @backend-01@app.example.com@}
        STREAM::enable
    }
}
