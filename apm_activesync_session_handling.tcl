# APM + Exchange ActiveSync: session handling for clients without a browser session
#
# ActiveSync clients (phones, mail apps) do not keep a browser session.
# This rule builds a stable key from the client certificate serial, the User-Agent
# and the source IP, and uses it to find an existing APM session. If a session
# exists, its MRHSession cookie is inserted. If not, the request is marked
# "clientless-mode" so the server knows no APM session is present.
#
# Requests without a client certificate on the ActiveSync path trigger a
# certificate request (SSL::renegotiate).
#
# Expects an APM access policy on the virtual server.
# Events: CLIENTSSL_CLIENTCERT, HTTP_REQUEST, ACCESS_SESSION_STARTED, ACCESS_POLICY_COMPLETED

when CLIENTSSL_CLIENTCERT {
    set the_cert [SSL::cert 0]
}

when HTTP_REQUEST {
    if { [HTTP::uri] starts_with "/Microsoft-Server-ActiveSync/" } {
        # ActiveSync endpoint: require a client certificate if none was presented
        if { [SSL::cert count] == 0 } {
            SSL::cert mode require
            SSL::renegotiate
        }
    } else {
        set the_cert [SSL::cert 0]
        set sn [X509::serial_number $the_cert]

        set user_agent [HTTP::header User-Agent]
        set src_ip     [IP::remote_addr]

        # Stable per-device key: MD5 of serial + User-Agent + source IP
        binary scan [md5 "$sn$user_agent$src_ip"] H* user_hash
        set user_key $user_hash

        set activesync_username [URI::query [HTTP::uri] User]
        set device_id           [URI::query [HTTP::uri] DeviceID]
        log local0.info "ActiveSync request: user=$activesync_username device=$device_id src=$src_ip key=$user_key"

        set apm_sid_list [ACCESS::user getsid $user_key]
        set insert_clientless 1

        if { [llength $apm_sid_list] != 0 } {
            set apm_cookie [ACCESS::user getkey [lindex $apm_sid_list 0]]
            if { $apm_cookie ne "" } {
                # Existing APM session: pass its cookie to the APM access policy
                if { [HTTP::cookie exists MRHSession] } {
                    HTTP::cookie remove MRHSession
                }
                HTTP::cookie insert name MRHSession value $apm_cookie
                set insert_clientless 0
            }
        }

        if { $insert_clientless } {
            HTTP::header insert "clientless-mode" 1
        }
    }
}

when ACCESS_SESSION_STARTED {
    if { [info exists user_key] } {
        ACCESS::session data set "session.user.uuid" $user_key
        ACCESS::session data set "session.user.activesync" 1
    }
}

when ACCESS_POLICY_COMPLETED {
    if { ![info exists user_key] } {
        return
    }

    switch [ACCESS::policy result] {
        "allow" {
            # Nothing to do
        }
        "deny" {
            ACCESS::respond 401 content "<html><title>Authentication Failure</title><body>Error: Authentication Failure</body></html>" Connection Close
            ACCESS::session remove
        }
        default {
            ACCESS::respond 503 content "<html><title>Service is not available</title><body>Error: Service is not available</body></html>" Connection Close
            ACCESS::session remove
        }
    }
    unset user_key
}
