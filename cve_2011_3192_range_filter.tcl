# Mitigation for CVE-2011-3192 ("Apache Killer" Range header DoS)
#
# Drops requests whose Range header contains 40 or more comma-separated ranges.
# Events:   HTTP_REQUEST

when HTTP_REQUEST {
    if { [HTTP::header exists "Range"] } {
        set range_header [HTTP::header "Range"]

        # 40 or more commas means 41+ ranges requested
        if { [regexp {(,.*?){40,}} $range_header] } {
            log local0.warning "CVE-2011-3192 Range attack detected from [IP::client_addr]: [llength [split $range_header ","]] ranges requested"
            drop
            return
        }
    }
}
