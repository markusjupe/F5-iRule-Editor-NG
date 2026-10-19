# Persistence on JSESSIONID (cookie or URL path parameter), 1-hour timeout
#
# Clients are kept on the same server by the JSESSIONID value:
#   1. from the JSESSIONID cookie, if present
#   2. otherwise from a path parameter, e.g. /path/app.jsp;jsessionid=XYZ?a=1
#
# Session IDs are not logged.
#
# Events: HTTP_REQUEST, HTTP_RESPONSE

when HTTP_REQUEST {
    set session_id ""

    if { [HTTP::cookie exists "JSESSIONID"] } {
        set session_id [string tolower [HTTP::cookie "JSESSIONID"]]
    } else {
        # Path parameter: the value sits after "jsessionid=" (11 characters)
        set path_id [findstr [string tolower [HTTP::path]] "jsessionid=" 11]
        if { $path_id ne "" } {
            set session_id $path_id
        }
    }

    if { $session_id ne "" } {
        persist uie $session_id 3600
    }
}

when HTTP_RESPONSE {
    # Add a persistence record when the server sets a new JSESSIONID
    if { [HTTP::cookie exists "JSESSIONID"] } {
        persist add uie [string tolower [HTTP::cookie "JSESSIONID"]] 3600
    }
}
