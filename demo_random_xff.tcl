# DEMO: add a random X-Forwarded-For header to each request
#
# Useful for demos and lab tests (for example, to show source-based logic in
# an analytics or security product). Not for production traffic.
#
# Events: CLIENT_ACCEPTED, HTTP_REQUEST

when CLIENT_ACCEPTED {
    # One random address per connection, range 1.1.1.1 to 254.254.254.254
    set xff [format "%d.%d.%d.%d" \
        [expr {int(rand() * 254) + 1}] \
        [expr {int(rand() * 254) + 1}] \
        [expr {int(rand() * 254) + 1}] \
        [expr {int(rand() * 254) + 1}]]
}

when HTTP_REQUEST {
    HTTP::header insert X-Forwarded-For $xff
}
