# APM policy result handler, with LDAP/AD check examples
#
# Part 1 is an iRule for ACCESS_POLICY_COMPLETED. Part 2 lists the APM
# expression examples used in the access policy (paste them into the
# expression fields of the Visual Policy Editor, not into the iRule).
#
# Events: ACCESS_POLICY_COMPLETED

# --- Part 1: iRule ----------------------------------------------------------

when ACCESS_POLICY_COMPLETED {
    switch [ACCESS::policy result] {
        "allow" {
            # Nothing to do
        }
        "redirect" {
            ACCESS::respond 403
        }
        "deny" {
            ACCESS::respond 401 content "<html><body>Error: Authentication failed</body></html>" Connection Close
        }
    }
}

# --- Part 2: APM expression examples (not iRule syntax) ---------------------
#
# Allow login only while the bad-password counter is below 3:
#   expr { [mcget {session.ldap.last.attr.badPwdCount}] < "3" }
#
# Require membership of an LDAP group (memberOf):
#   expr { [mcget {session.ldap.last.attr.memberOf}] contains "OU=<group>,OU=<unit>,DC=example,DC=com" }
#
# Require membership via AD primary group and memberOf:
#   expr { [mcget {session.ad.last.attr.primaryGroupID}] == 100 && [mcget {session.ad.last.attr.memberOf}] contains "CN=<group>,OU=<unit>,DC=example,DC=com" }
#
# Combining two checks:
#   expr { [mcget {session.ldap.last.attr.badPwdCount}] < "3" } AND expr { [mcget {session.ldap.last.attr.memberOf}] contains "OU=<group>,DC=example,DC=com" }
