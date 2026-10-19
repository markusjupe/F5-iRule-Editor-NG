# HTTP request filter: block selected file types and route by file type
#
# - *.exe and *.txt   -> answered locally with a notice, never forwarded
# - images            -> image_pool
# - *.php             -> php_pool
# - everything else   -> http_pool
#
# Notes:
#  - switch -glob is evaluated top-down; the first match wins.
#  - The path is lower-cased so ".EXE" and ".exe" are both caught.
#  - Pool names are placeholders; create them on the BIG-IP first.
#
# Events:   HTTP_REQUEST

when HTTP_REQUEST {
    switch -glob [string tolower [HTTP::path]] {
        "*.exe" {
            HTTP::respond 200 content "<html>This web server does not support requests for .exe files.</html>"
            log local0.info "Blocked request for .exe file: [HTTP::path]"
        }
        "*.txt" {
            HTTP::respond 200 content "<html>This web server does not support requests for .txt files.</html>"
            log local0.info "Blocked request for .txt file: [HTTP::path]"
        }
        "*.jpg" -
        "*.gif" -
        "*.png" {
            pool image_pool
        }
        "*.php" {
            pool php_pool
        }
        default {
            pool http_pool
        }
    }
}
