# Set a 1-hour idle timeout on the server-side connection
#
# Events: SERVER_CONNECTED

when SERVER_CONNECTED {
    # Seconds (3600 = 1 hour)
    IP::idle_timeout 3600
}
