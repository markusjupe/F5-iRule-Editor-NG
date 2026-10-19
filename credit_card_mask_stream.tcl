# Mask credit card numbers in HTTP responses (STREAM profile)
#
# Only responses for requests whose path ends in one of the configured
# suffixes are inspected. Card numbers matching the regex are replaced with
# asterisks while the response streams through the BIG-IP.
#
# Requirements:
#  - A Stream profile must be assigned to the virtual server.
#  - Card numbers are NOT logged. Logging the match would store the very
#    data this rule is meant to hide.
#
# Events:   RULE_INIT, HTTP_REQUEST, HTTP_RESPONSE, STREAM_MATCHED

when RULE_INIT {
    # Regex for common card number formats (Amex, Visa, MasterCard, Discover).
    # Keep it in braces so Tcl does not substitute inside it.
    set static::cc_regex {(?:3[47]\d{2})(?:[ ,-]?\d{5}\d?){2}|(?:4\d{3})(?:[ ,-]?\d{4}){3}|(?:5[1-5]\d{2})(?:[ ,-]?\d{4}){3}|(?:6011)(?:[ ,-]?\d{4}){3}}

    # Replacement text (may be empty to remove the number altogether)
    set static::replacement_text "****************"

    # Only inspect responses for requests ending in these suffixes
    set static::uri_suffixes [list .aspx .asp .html]

    # Set to 1 to log masking activity (never logs the card number itself)
    set static::debug 0
}

when HTTP_REQUEST {
    set check_response 0
    set path [string tolower [HTTP::path]]

    foreach suffix $static::uri_suffixes {
        if { [string match "*$suffix" $path] } {
            set check_response 1
            break
        }
    }

    if { $check_response } {
        # Streaming needs an unchunked response, so ask for HTTP/1.0
        if { [HTTP::version] eq "1.1" } {
            if { [HTTP::header is_keepalive] } {
                HTTP::header replace "Connection" "Keep-Alive"
            }
            HTTP::version "1.0"
        }
        if { $static::debug } {
            log local0.debug "[IP::client_addr]:[TCP::client_port]: inspecting response for [HTTP::path]"
        }
    }
}

when HTTP_RESPONSE {
    # Only text responses can carry card numbers in a readable form
    if { $check_response && [HTTP::header value Content-Type] contains "text" } {
        STREAM::expression "@$static::cc_regex@$static::replacement_text@"
        STREAM::enable
    }
}

when STREAM_MATCHED {
    if { $static::debug } {
        log local0.debug "[IP::client_addr]:[TCP::client_port]: masked a card-number match"
    }
}
