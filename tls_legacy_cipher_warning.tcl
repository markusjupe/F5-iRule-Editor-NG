# Warn clients that negotiate a legacy TLS version (anything but TLS 1.1/1.2/1.3)
#
# - The handshake records whether the negotiated version is acceptable.
# - For legacy clients, the first HTML request gets a warning page. The page
#   sets a cookie, so the warning is shown only once per browser.
# - The warning page's background image is served from an iFile
#   ("login_background") at the URI "/login_background".
#
# Requirements:
#   - iFile "login_background" (an image file uploaded to the BIG-IP)
#
# Events: RULE_INIT, CLIENTSSL_HANDSHAKE, HTTP_REQUEST

when RULE_INIT {
    set static::image_uri "/login_background"

    set static::warning_page {<!DOCTYPE html>
<html>
<head>
<meta http-equiv="CACHE-CONTROL" content="NO-CACHE">
<meta http-equiv="PRAGMA" content="NO-CACHE">
<style type="text/css">
    body { margin: 0; font-family: Verdana, Arial, Helvetica, sans-serif; color: #EAFFFE; background: #00a2d0; }
    #page { position: relative; width: 940px; height: 100%; margin: 0 auto; top: 10px; background: #00a2d0 url(/login_background) no-repeat; }
    .title { padding-top: 300px; margin: 0 130px; font-size: 12pt; font-weight: bold; line-height: 1em; }
    .text  { margin: 10px 130px; font-size: 10pt; line-height: 1em; }
</style>
</head>
<body>
<div id="page">
    <div class="title">Your browser uses an outdated security protocol</div>
    <div class="text">Please update your browser or device to use a current TLS version.</div>
</div>
</body>
</html>}
}

when CLIENTSSL_HANDSHAKE {
    # TLS 1.1 is included for compatibility; remove it when no longer needed
    set invalid_ssl 1
    if { [SSL::cipher version] eq "TLSv1.2" || [SSL::cipher version] eq "TLSv1.1" || [SSL::cipher version] eq "TLSv1.3" } {
        set invalid_ssl 0
    }
    log local0.debug "TLS version [SSL::cipher version], legacy: $invalid_ssl"
}

when HTTP_REQUEST {
    # Serve the background image to the warning page
    if { [HTTP::uri] ends_with $static::image_uri } {
        HTTP::respond 200 content [ifile get login_background] "Content-Type" "image/gif" "Cache-Control" "max-age=86400"
        return
    }

    # Show the warning once per browser (cookie NotificationDone)
    if { $invalid_ssl == 1 && ![HTTP::cookie exists NotificationDone] } {
        HTTP::respond 200 content $static::warning_page "Content-Type" "text/html" "Set-Cookie" "NotificationDone=1; Path=/; Secure; HttpOnly"
    }
}
