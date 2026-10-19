##############################################################################
#
# Name:        mysql_proxy_l7.tcl
# Author:      Ryan Corder (F5 Networks), original version
# Description: Layer 7 full proxy for MySQL servers. It lets an application
#              use a single database handle when a standalone MySQL server
#              becomes a Master/Slave cluster. Read-only queries (SELECT,
#              SHOW, SET) go to the slave pool; all other queries go to the
#              master pool.
#
# Useful references:
#     http://forge.mysql.com/wiki/MySQL_Internals_ClientServer_Protocol
#
# Setup:
#     1. Create two pools: one with the master MySQL server, one with all
#        slave servers. Adjust the arrays "mysql_pools" and
#        "mysql_pools_reverse" in CLIENT_ACCEPTED to match the pool names.
#     2. Create a custom OneConnect profile based on "oneconnect":
#        A) Source Mask: 255.255.255.255
#        B) Idle Timeout Override: a low value, e.g. 15 seconds
#     3. Create a Standard virtual server on port 3306 with that OneConnect
#        profile, SNAT Automap, this iRule under Resources, the slave pool as
#        the default pool, and no persistence profile.
#     4. List the allowed user names and passwords in the "mysql_users" array
#        in CLIENT_ACCEPTED. Credentials are stored in the iRule, so treat
#        this iRule as sensitive.
#
# Behavior modification:
#     1. Persistence/OneConnect is per client IP and per authentication
#        session. This is the most secure option but gives no connection
#        pooling. To change it, edit ALL instances of "persist uie" (client
#        side) and "ONECONNECT::label" (server side) to use another label.
#     2. The "Source Mask" in the OneConnect profile controls pooling across
#        multiple client hosts.
#
# Known limitations:
#     1. Supported command packets:
#         - 0x00 COM_QUIT     (mysql_close)
#         - 0x01 COM_INIT_DB  (mysql_select_db)
#         - 0x02 COM_QUERY    (mysql_real_query)
#         - 0x0e COM_PING     (mysql_ping)
#        Other commands are logged at WARN level and not handled.
#     2. A client usually sends a SET query after authenticating. It is
#        saved and replayed the first time the proxy switches pools. A SET
#        sent later only applies to the node currently connected.
#     3. OneConnect leaves a dangling connection to the previous node after
#        a pool switch. This is handled with a low OneConnect idle timeout
#        and by resetting the authenticated flag in SERVER_CLOSED. Ideally a
#        client disconnect should be forwarded to all connected servers.
#     4. If client and server disagree about the authentication state, the
#        proxy closes both connections instead of recovering.
#     5. Credentials are kept in "mysql_users" so the client's hash can be
#        verified. A better design would pass the server's salt through to
#        the client.
#
# Not supported yet:
#     1. SSL connections
#     2. Compressed protocol
#     3. MySQL persistent connections (untested)
#     4. Transactions: a transaction must stay on one server regardless of
#        query type. This is planned for a future version.
#
##############################################################################

# Uncomment for performance testing:
# timing on

when CLIENT_ACCEPTED {
    # Keep these two arrays in sync
    array set mysql_pools {
        "read"  "foss_mysql_slave_pool"
        "write" "foss_mysql_master_pool"
    }
    array set mysql_pools_reverse {
        "foss_mysql_slave_pool"  "read"
        "foss_mysql_master_pool" "write"
    }

    # User name -> password (see Setup step 4)
    array set mysql_users {
        "root" "default"
    }

    array set authenticated_state {
        "client" 0
        "read"   0
        "write"  0
    }

    # Random salt for the client-side handshake
    set salt [b64encode [md5 [expr { int(100000000 * rand()) }]]]
    set client_scramble_buff1 [string range $salt 0 7]
    set client_scramble_buff2 [string range $salt 8 19]
    set clientside_proxied_payload ""
    set clientside_proxied_payload_replayed 0
    set clientside_set_command_payload ""
    set serverside_current_pool "read"

    # Send the server WELCOME packet to the client
    set server_welcome_formatting "c1A19x1i1a8x1B16c1B16x13a12x1"
    set server_welcome_args [list]
    lappend server_welcome_args 10 "BIG-IP MySQL Proxy" 1 $client_scramble_buff1 0000110010100010 48 0000001000000000 $client_scramble_buff2
    set server_welcome_length [string length [eval "binary format $server_welcome_formatting $server_welcome_args"]]
    set server_welcome_packet "binary format s1x1c1$server_welcome_formatting $server_welcome_length 0 $server_welcome_args"

    TCP::respond [eval $server_welcome_packet]
    TCP::collect
}

when CLIENT_DATA {
    if { $authenticated_state(client) != 1 } {
        # Client has not authenticated yet: only the login packet is allowed
        set clientside_payload [TCP::payload]
        binary scan $clientside_payload c3cH2a* clientside_mysql_len clientside_mysql_num clientside_mysql_cmd clientside_mysql_arg

        if { $clientside_mysql_num == 1 && $clientside_mysql_cmd eq "8f" } {
            binary scan $clientside_mysql_arg @31A* from_client_user_payload
            set from_client_user [substr $from_client_user_payload 0 "\000"]
            binary scan [findstr $from_client_user_payload "\000" 3] A20A* from_client_password from_client_database

            # Expected scramble: SHA1(password) XOR SHA1(salt + SHA1(SHA1(password)))
            set from_client_hash_stage $client_scramble_buff1
            append from_client_hash_stage $client_scramble_buff2 [sha1 [sha1 $mysql_users($from_client_user)]]
            binary scan [sha1 $mysql_users($from_client_user)] c* from_client_xor_lhs
            binary scan [sha1 $from_client_hash_stage] c* from_client_xor_rhs
            set from_client_xor_buffer [list]
            foreach l $from_client_xor_lhs r $from_client_xor_rhs {
                lappend from_client_xor_buffer [expr { $l ^ $r }]
            }
            set from_client_xor_result [binary format c* $from_client_xor_buffer]

            if { $from_client_xor_result eq $from_client_password } {
                set authenticated_state(client) 1

                # Send AUTH OK
                set server_ok_formatting "c1c1c1B16s1"
                set server_ok_args [list]
                lappend server_ok_args 0 0 0 0000000000000000 0
                set server_ok_length [string length [eval "binary format $server_ok_formatting $server_ok_args"]]
                set server_ok_packet "binary format s1x1c1$server_ok_formatting $server_ok_length 2 $server_ok_args"

                TCP::respond [eval $server_ok_packet]
                TCP::payload replace 0 [TCP::payload length] ""
                TCP::collect
            }
            else {
                set authenticated_state(client) 0

                # Send AUTH ERROR
                set server_error_formatting "c1s1a1a5A*x1"
                set server_error_args [list]
                lappend server_error_args 255 1045 "#" "28000" "Access denied for user '$from_client_user'@'BIG-IP' (using password: YES)"
                set server_error_length [string length [eval "binary format $server_error_formatting $server_error_args"]]
                set server_error_packet "binary format s1x1c1$server_error_formatting $server_error_length 2 $server_error_args"

                TCP::respond [eval $server_error_packet]
                TCP::payload replace 0 [TCP::payload length] ""
                TCP::close
            }
        }
        else {
            log local0.err "BIG-IP MySQL Proxy: client sent a command before authenticating"
            TCP::close
        }
    }
    else {
        # Client is authenticated: route each command to the right pool
        set clientside_payload [TCP::payload]
        binary scan $clientside_payload c3cH2a* clientside_mysql_len clientside_mysql_num clientside_mysql_cmd clientside_mysql_arg

        if { $authenticated_state($serverside_current_pool) == 1 } {
            serverside { ONECONNECT::label update "$serverside_current_pool-$client_scramble_buff1" }
        }

        switch $clientside_mysql_cmd {
            "01" {
                # COM_QUIT: nothing extra to do
            }
            "02" {
                # COM_INIT_DB: nothing extra to do
            }
            "03" {
                # COM_QUERY: choose the pool from the statement type
                switch -glob [string tolower $clientside_mysql_arg] {
                    "set*" {
                        # Save the SET so it can be replayed on the first pool switch
                        set clientside_set_command_payload [TCP::payload]
                        if { $authenticated_state($serverside_current_pool) == 1 } {
                            persist uie "$serverside_current_pool-$client_scramble_buff1"
                            ONECONNECT::select persist
                        }
                        else {
                            set authenticated_state($serverside_current_pool) 0
                            pool $mysql_pools($serverside_current_pool)
                        }
                    }
                    "show*" {
                        if { $authenticated_state($serverside_current_pool) == 1 } {
                            persist uie "$serverside_current_pool-$client_scramble_buff1"
                            ONECONNECT::select persist
                        }
                        else {
                            set authenticated_state($serverside_current_pool) 0
                            pool $mysql_pools($serverside_current_pool)
                        }
                    }
                    "select*" {
                        # Read-only: use the slave pool
                        if { $serverside_current_pool ne "read" } {
                            set serverside_current_pool "read"
                            if { [LB::server addr] ne "" } {
                                LB::detach
                            }
                        }
                        if { $authenticated_state($serverside_current_pool) == 1 } {
                            persist uie "$serverside_current_pool-$client_scramble_buff1"
                            ONECONNECT::select persist
                        }
                        else {
                            set authenticated_state($serverside_current_pool) 0
                            pool $mysql_pools($serverside_current_pool)
                        }
                    }
                    default {
                        # Anything else (writes, DDL, ...): use the master pool
                        if { $serverside_current_pool ne "write" } {
                            set serverside_current_pool "write"
                            if { [LB::server addr] ne "" } {
                                LB::detach
                            }
                        }
                        if { $authenticated_state($serverside_current_pool) == 1 } {
                            persist uie "$serverside_current_pool-$client_scramble_buff1"
                            ONECONNECT::select persist
                        }
                        else {
                            set authenticated_state($serverside_current_pool) 0
                            pool $mysql_pools($serverside_current_pool)
                        }
                    }
                }
            }
            "0e" {
                # COM_PING: nothing extra to do
            }
            default {
                log local0.warn "BIG-IP MySQL Proxy: client sent unhandled command: $clientside_mysql_cmd"
            }
        }

        if { $authenticated_state($serverside_current_pool) != 1 } {
            # Server side not authenticated yet: hold the payload until it is
            set clientside_proxied_payload [TCP::payload]
            set clientside_proxied_payload_replayed 0
            TCP::payload replace 0 [TCP::payload length] "X"
            TCP::release 1
            TCP::collect
        }
        else {
            TCP::release
            serverside { TCP::collect }
        }
    }
}

when CLIENT_CLOSED {
    set authenticated_state(client) 0
}

when LB_SELECTED {
    # Replace the placeholder byte with an empty payload until the server is authenticated
    if { $authenticated_state($serverside_current_pool) != 1 } {
        TCP::payload replace 0 [TCP::payload length] ""
    }
}

when SERVER_CONNECTED {
    if { $authenticated_state($serverside_current_pool) != 1 } {
        TCP::collect
    }
}

when SERVER_DATA {
    if { $authenticated_state($serverside_current_pool) != 1 } {
        # Server side handshake: WELCOME, AUTH OK, or AUTH ERROR
        set serverside_payload [TCP::payload]
        binary scan $serverside_payload c3cH2a* serverside_mysql_len serverside_mysql_num serverside_mysql_cmd serverside_mysql_arg

        if { $serverside_mysql_num == 0 && $serverside_mysql_cmd eq "0a" } {
            # WELCOME: answer with the client AUTH packet
            binary scan [findstr $serverside_mysql_arg "\000" 2] i1a8x1B16c1B16x13a12x1 welcome_thread_id welcome_scramble_buff1 welcome_capabilities welcome_language welcome_status welcome_scramble_buff2

            set welcome_hash_stage $welcome_scramble_buff1
            append welcome_hash_stage $welcome_scramble_buff2 [sha1 [sha1 $mysql_users($from_client_user)]]
            binary scan [sha1 $mysql_users($from_client_user)] c* welcome_xor_lhs
            binary scan [sha1 $welcome_hash_stage] c* welcome_xor_rhs
            set welcome_xor_buffer [list]
            foreach l $welcome_xor_lhs r $welcome_xor_rhs {
                lappend welcome_xor_buffer [expr { $l ^ $r }]
            }

            set client_auth_formatting "B16B16i1c1x23A*x1c1c*A*x1"
            set client_auth_args [list]
            lappend client_auth_args 1000111110100010 0000001000000000 1073741824 48 $from_client_user 20 $welcome_xor_buffer $from_client_database
            set client_auth_length [string length [eval "binary format $client_auth_formatting $client_auth_args"]]
            set client_auth_packet "binary format s1x1c1$client_auth_formatting $client_auth_length 1 $client_auth_args"

            TCP::respond [eval $client_auth_packet]
            TCP::payload replace 0 [TCP::payload length] ""
            TCP::collect
        }
        elseif { $serverside_mysql_num == 2 && $serverside_mysql_cmd eq "00" } {
            # AUTH OK: enable connection reuse and replay the saved SET
            set authenticated_state($serverside_current_pool) 1
            ONECONNECT::reuse enable
            ONECONNECT::detach enable

            TCP::respond $clientside_set_command_payload
            TCP::payload replace 0 [TCP::payload length] ""
            TCP::collect
        }
        elseif { $serverside_mysql_num == 2 && $serverside_mysql_cmd eq "ff" } {
            # AUTH ERROR
            log local0.err "BIG-IP MySQL Proxy: MySQL server returned AUTH ERROR"
            set authenticated_state($serverside_current_pool) 0
            ONECONNECT::reuse disable
            ONECONNECT::detach disable
            TCP::close
        }
        else {
            log local0.err "BIG-IP MySQL Proxy: MySQL server sent unhandled packet: $serverside_mysql_len $serverside_mysql_num $serverside_mysql_cmd"
            ONECONNECT::reuse disable
            ONECONNECT::detach disable
            TCP::close
        }
    }
    else {
        # Authenticated: pass responses through to the client
        set serverside_payload [TCP::payload]
        binary scan $serverside_payload c3cH2a* serverside_mysql_len serverside_mysql_num serverside_mysql_cmd serverside_mysql_arg

        if { $serverside_mysql_num == 0 && $serverside_mysql_cmd eq "0a" } {
            # Server restarted the handshake: the connection is no longer valid
            log local0.err "BIG-IP MySQL Proxy: server [LB::server addr] requested re-authentication"
            ONECONNECT::reuse disable
            ONECONNECT::detach disable
            TCP::close
        }
        elseif { $serverside_mysql_num == 1 && $serverside_mysql_cmd eq "00" } {
            # OK packet after a pool switch: replay the held client payload once
            if { $clientside_proxied_payload ne $clientside_set_command_payload } {
                if { $clientside_proxied_payload_replayed != 1 } {
                    set clientside_proxied_payload_replayed 1
                    TCP::respond $clientside_proxied_payload
                    TCP::payload replace 0 [TCP::payload length] ""
                    TCP::collect
                }
                else {
                    TCP::release
                    clientside { TCP::collect }
                }
            }
            else {
                TCP::release
                clientside { TCP::collect }
            }
        }
        elseif { $serverside_mysql_num == 1 && $serverside_mysql_cmd eq "ff" } {
            log local0.err "BIG-IP MySQL Proxy: MySQL server returned ERROR packet: $serverside_mysql_len $serverside_mysql_num $serverside_mysql_cmd"
            ONECONNECT::reuse disable
            ONECONNECT::detach disable
            TCP::close
        }
        else {
            TCP::release
            clientside { TCP::collect }
        }
    }
}

when SERVER_CLOSED {
    # The server side closed: mark that pool as not authenticated
    set authenticated_state($mysql_pools_reverse([LB::server pool])) 0
}
