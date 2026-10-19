# Remote High-Speed Logging (HSL) of every new connection in syslog format
#
# Sends one RFC 5424-style line per accepted connection to a remote syslog
# server through a Log Publisher. Also writes the line to /var/log/ltm (local0.info)
# for debugging; remove that line in production if it is not needed.
#
# Setup:
#   - Log Publisher: /Common/Log-Publisher_Remote_HSL
#     (remote syslog destination, reachable via the management or a data VLAN)
#   - See F5 article K50040950 for management-interface HSL
#
# Events: RULE_INIT, CLIENT_ACCEPTED, CLIENT_CLOSED

when RULE_INIT {
    set static::hostname [info hostname]
}

when CLIENT_ACCEPTED {
    set remote_hsl [HSL::open -publisher /Common/Log-Publisher_Remote_HSL]

    set timestamp [clock clicks -milliseconds]
    set vs_name   [virtual name]
    set cs_protocol_ip [IP::protocol]
    set cs_client_ip   [clientside {IP::remote_addr}]
    set cs_client_port [clientside {TCP::remote_port}]
    set cs_server_ip   [clientside {IP::local_addr}]
    set cs_server_port [clientside {TCP::local_port}]

    # <134> = facility local0, severity info
    set output "<134>1 [clock format [expr {$timestamp / 1000}] -format "%Y-%m-%dT%H:%M:%S" -gmt true].[format {%03u} [expr {$timestamp % 1000}]] ${static::hostname} Virtual-Server-Name:$vs_name IP-PROTOCOL:$cs_protocol_ip CLIENT-IP:$cs_client_ip CLIENT-PORT:$cs_client_port SERVER-IP:$cs_server_ip SERVER-PORT:$cs_server_port"

    HSL::send $remote_hsl $output
    log local0.info $output
}

when CLIENT_CLOSED {
    catch { unset remote_hsl }
}
