# Serve a maintenance page when the pool has no active members
#
# If the default pool has no active members, the client receives an inline
# maintenance page (HTTP 503) instead of a connection error.
#
# Events: HTTP_REQUEST

when HTTP_REQUEST {
    set vs_pool [LB::server pool]

    if { [active_members $vs_pool] < 1 } {
        log local0.warning "No active members in $vs_pool, serving maintenance page to [IP::client_addr] for [HTTP::uri]"

        HTTP::respond 503 content {<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <title>Maintenance</title>
    <style>
        body { margin: 0; font-family: Verdana, Helvetica, Arial, sans-serif; font-size: 14px; color: #625746; background: #ffffff; }
        #MainContent { max-width: 900px; margin: 330px auto 0; padding: 0 20px; }
        #MainContent p { width: 450px; }
        a { color: #60A2B9; }
        a:hover { text-decoration: none; }
    </style>
</head>
<body>
    <div id="MainContent">
        <p><strong>Maintenance Mode</strong></p>
        <p>We are making some changes to the site and expect to be back in a couple of minutes.</p>
        <p>We apologize for the inconvenience.</p>
    </div>
</body>
</html>} "Content-Type" "text/html; charset=UTF-8" "Retry-After" "120" "Cache-Control" "no-store"
    }
}
