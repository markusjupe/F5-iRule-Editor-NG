# SMTP command inspection and logging
#
# Collects each client SMTP command line, logs MAIL FROM, RCPT TO and
# Subject lines when debug is on, and forwards every command unchanged.
#
# Debug is OFF by default. Logging addresses and subjects stores personal
# data, so enable it only when you need it.
#
# Events: RULE_INIT, CLIENT_ACCEPTED, CLIENT_DATA, CLIENT_CLOSED

when RULE_INIT {
    set static::debug 0
    set static::log_prefix "SMTP-VS-CONNECTION"
}

when CLIENT_ACCEPTED {
    set static::client_ip   [IP::client_addr]
    set static::client_port [TCP::client_port]
    set static::smtp_vs_ip   [IP::local_addr]
    set static::smtp_vs_port [TCP::local_port]

    if { $static::debug } {
        log local0.debug "$static::log_prefix: $static::client_ip:$static::client_port -> $static::smtp_vs_ip:$static::smtp_vs_port: connection established"
    }

    TCP::collect
}

when CLIENT_DATA {
    set cdata [TCP::payload]

    # Wait until a complete line has arrived
    if { [string length $cdata] <= 0 || [string first "\r\n" $cdata] < 0 } {
        return
    }

    if { $static::debug } {
        if { $cdata starts_with "MAIL FROM:" } {
            log local0.debug "$static::log_prefix: $static::client_ip:$static::client_port: sender $cdata"
        } elseif { $cdata starts_with "RCPT TO:" } {
            log local0.debug "$static::log_prefix: $static::client_ip:$static::client_port: recipient $cdata"
        } elseif { $cdata starts_with "Subject:" } {
            log local0.debug "$static::log_prefix: $static::client_ip:$static::client_port: subject $cdata"
        }
    }

    TCP::release
    TCP::collect
}

when CLIENT_CLOSED {
    if { $static::debug } {
        log local0.debug "$static::log_prefix: $static::client_ip:$static::client_port: connection closed"
    }
}
