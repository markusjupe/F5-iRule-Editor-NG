# Lab/test helper: add an artificial delay for one pool member
#
# Adds a delay after load balancing for requests sent to a given pool member.
# Use in test environments only.
#
# Note: the iRules `after` command takes MILLISECONDS. The original values
# (5 and 2) were most likely meant as seconds; they are written here as
# 5000 ms and 2000 ms. Change them as needed.
#
# Events:   LB_SELECTED

when LB_SELECTED {
    set delayed_member "192.0.2.13"

    if { [LB::server addr] eq $delayed_member } {
        if { [HTTP::uri] eq "/welcome.php" } {
            after 5000
        } else {
            after 2000
        }
    }
}
