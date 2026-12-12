#!/bin/sh
# Prints the next three systemd user timers to fire, as "name in N minutes/hours/days", for fastfetch's Command module.
systemctl --user list-timers --output=json --no-pager 2>/dev/null |
  gawk -v now="$(date +%s)" -v limit=3 '
    function unit(n, word) { return n " " word (n == 1 ? "" : "s") }
    BEGIN { RS = "},?\\{" }
    match($0, /"next":([0-9]+)/, nx) && match($0, /"unit":"([^"]+)\.timer"/, u) {
      mins = int((nx[1] / 1e6 - now) / 60 + 0.5)
      hours = int(mins / 60 + 0.5)
      if (mins < 1) when = "now"
      else if (mins < 60) when = "in " unit(mins, "minute")
      else if (hours < 24) when = "in " unit(hours, "hour")
      else when = "in " unit(int(hours / 24 + 0.5), "day")
      out = out sep u[1] " " when
      sep = ", "
      if (++n == limit) exit
    }
    END { print out }'
