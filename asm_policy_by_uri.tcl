# Choose the ASM policy from the request URI
#
# Requests containing "/bypass" use ASM-Policy1; all others use ASM-Policy2.
#
# Example of switch vs. if/elseif: a switch is easier to read and extend
# than a chain of if statements. The switch below uses glob patterns.
#
# Events: HTTP_REQUEST

when HTTP_REQUEST {
    switch -glob [HTTP::uri] {
        "*/bypass*" {
            ASM::enable /Common/ASM-Policy1
        }
        default {
            ASM::enable /Common/ASM-Policy2
        }
    }
    log local0.info "ASM enabled, current policy: [ASM::policy]"
}
