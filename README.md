# F5 BIG-IP iRules

A collection of commented, cleaned-up F5 BIG-IP iRules (Tcl) for LTM and APM,
covering HTTP routing, persistence, SSL/TLS checks, STREAM rewriting, logging,
SNAT, idle timeouts, a MySQL L7 proxy and several Exchange/APM examples.

Every rule is a standalone example. Adjust pool, virtual server, data group,
and host names before you use one on a production system. All IP addresses
and host names are placeholders from documentation ranges (RFC 5737 and
`example.*`).

## Index

| File | What it does | Events |
|------|--------------|--------|
| `afm_sap_idle_timeout.tcl` | 1-hour idle timeout for SAP connections (AFM) | CLIENT_ACCEPTED |
| `server_idle_timeout.tcl` | 1-hour idle timeout on the server side | SERVER_CONNECTED |
| `udp_idle_timeout.tcl` | 60-second idle timeout for UDP | CLIENT_ACCEPTED |
| `cve_2011_3192_range_filter.tcl` | Drop Range headers with 40+ ranges (Apache Killer) | HTTP_REQUEST |
| `client_cert_serial_check.tcl` | Allow only listed client certificate serials | CLIENTSSL_CLIENTCERT |
| `http_extension_filter.tcl` | Block `.exe`/`.txt`, route images and PHP to their own pools | HTTP_REQUEST |
| `credit_card_mask_stream.tcl` | Mask card numbers in text responses with STREAM | HTTP_RESPONSE, STREAM_MATCHED |
| `http_stream_hostname_rewrite.tcl` | Rewrite internal host names in responses, redirect a legacy URL | HTTP_REQUEST, HTTP_RESPONSE |
| `http_to_https_rewrite.tcl` | Change `http://` to `https://` in Location headers and text bodies | HTTP_REQUEST, HTTP_RESPONSE |
| `uri_query_param_removal.tcl` | Strip a query-string parameter before it reaches the server | HTTP_REQUEST |
| `uri_node_switch.tcl` | Route by URI to a specific node, pool, or redirect | HTTP_REQUEST |
| `shop_redirect_by_source.tcl` | Redirect or route admin paths depending on client source | HTTP_REQUEST |
| `relocation_redirect.tcl` | Redirect a moved site, with an allowlist exemption | HTTP_REQUEST |
| `host_routing_by_port.tcl` | Select a virtual server by local port for a host name | HTTP_REQUEST |
| `host_routing_acl.tcl` | Host-based routing with a client ACL and URI rewrite | HTTP_REQUEST |
| `host_redirect_https.tcl` | Redirect a host to HTTPS | HTTP_REQUEST |
| `jsessionid_persistence.tcl` | Persist on JSESSIONID (cookie or path parameter) | HTTP_REQUEST, HTTP_RESPONSE |
| `persist_hash_xff.tcl` | Hash persistence on X-Forwarded-For client IP | HTTP_REQUEST |
| `src_ip_pool_selection.tcl` | Choose the pool by source IP via a data group (with variants) | CLIENT_ACCEPTED |
| `client_port_range_select.tcl` | Accept only a client source-port range | CLIENT_ACCEPTED |
| `rate_class_by_source.tcl` | Rate-limit listed clients, fixed pool for one client | CLIENT_ACCEPTED |
| `snat_exempt_datagroup.tcl` | SNAT none for IPsec destinations, automap otherwise | CLIENT_ACCEPTED |
| `smtp_relay_snat.tcl` | Fixed SNAT address for allowed SMTP relay clients | CLIENT_ACCEPTED |
| `smtp_command_logging.tcl` | Inspect and optionally log SMTP commands | CLIENT_DATA |
| `session_logging.tcl` | Log client and server connection details | CLIENT_ACCEPTED, SERVER_CONNECTED |
| `remote_hsl_syslog.tcl` | Remote High-Speed Logging of connections (syslog format) | CLIENT_ACCEPTED |
| `remote_hsl_ip_protocol.tcl` | Remote HSL logging per IP protocol | CLIENT_ACCEPTED |
| `maintenance_page_inline.tcl` | Inline 503 maintenance page when no pool member is up | HTTP_REQUEST |
| `sorry_page_pool.tcl` | Fail over to a sorry pool when no pool member is up | HTTP_REQUEST |
| `lb_member_delay_test.tcl` | Lab helper: delay responses from one pool member | LB_SELECTED |
| `asm_policy_by_uri.tcl` | Choose the ASM policy from the URI (switch example) | HTTP_REQUEST |
| `tls_legacy_cipher_warning.tcl` | Warn clients using legacy TLS, serve the warning image | CLIENTSSL_HANDSHAKE, HTTP_REQUEST |
| `tftp_nat_listen.tcl` | TFTP through NAT using the `listen` command (with tmsh reference) | SERVER_CONNECTED |
| `http_proxy_chaining_examples.tcl` | Explicit-proxy examples: chaining, URI rewrite, URL category | HTTP_PROXY_REQUEST |
| `mysql_proxy_l7.tcl` | Layer 7 MySQL proxy: read queries to slaves, writes to master | Multiple |
| `apm_activesync_session_handling.tcl` | APM session handling for Exchange ActiveSync | Multiple |
| `apm_policy_result_handler.tcl` | APM policy result handler and LDAP/AD expression examples | ACCESS_POLICY_COMPLETED |
| `exchange_hybrid_access.tcl` | Exchange hybrid: allowlist clients, route EWS and Autodiscover | HTTP_REQUEST, HTTP_REQUEST_RELEASE |
| `demo_random_xff.tcl` | Demo: random X-Forwarded-For per connection | CLIENT_ACCEPTED, HTTP_REQUEST |
| `demo_random_snat_user_agent.tcl` | Demo: random SNAT and User-Agent | CLIENT_ACCEPTED, HTTP_REQUEST |

## Conventions

- Logs go to `local0.*`. Set the level you need, and avoid logging personal
  data (card numbers, passwords, session IDs, e-mail addresses).
- Data groups are named in lower case with underscores. Each file lists the
  data groups it expects in its header.
- Where it helps, `switch -glob` replaces `if` chains, and `class match` with
  a data group replaces hard-coded addresses.

## Usage notes

- Test rules on a lab BIG-IP first. Check the iRule syntax and the event
  model for your TMOS version (11.x and later).
- A few rules need extra configuration: a STREAM profile (for
  `credit_card_mask_stream.tcl` and the HTTP-response rewriters), an iFile
  (`tls_legacy_cipher_warning.tcl`), an APM access policy (APM examples), or
  a Log Publisher (HSL examples).
- `mysql_proxy_l7.tcl` stores database credentials in the rule itself. It is
  a proof of concept. Do not use it with production credentials.

## License

Add your license here before publishing (for example MIT or Apache-2.0).
The `mysql_proxy_l7.tcl` file was originally published by F5 Networks; check
its license terms before redistributing it.

## Not included

These files were in the source folder but are not iRules, or contain only data:

- Lists of IP addresses and subnets (data groups)
- A Python script used with iCall (O365 URL/IP updater)
- Zip archives of older F5 course material
- Duplicates of rules already included above
