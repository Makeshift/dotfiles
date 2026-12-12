#!/bin/sh
# Prints the three processes using the most memory, named from their command line rather than the kernel's
# 15-character comm, which shows thread names and version strings. One per line, for fastfetch's Command module.
ps -eo rss=,args= --sort=-rss 2>/dev/null |
  gawk -v limit=3 '
    function base(path) { sub(/\/+$/, "", path); sub(/.*\//, "", path); return path }
    function name(    exe, i, arg, n) {
      exe = $2
      n = base(exe)
      if (n ~ /^(node|nodejs|bun|deno|python[0-9.]*|ruby|perl|bash|sh|zsh)$/) {
        for (i = 3; i <= NF; i++) if ($i !~ /^-/) { arg = $i; break }
        if (arg ~ /node_modules\//) {
          sub(/.*node_modules\//, "", arg)
          return arg ~ /^@/ ? gensub(/^(@[^\/]+\/[^\/]+).*/, "\\1", 1, arg) : gensub(/\/.*/, "", 1, arg)
        }
        if (arg != "") { arg = base(arg); sub(/\.[^.]+$/, "", arg); return arg }
      }
      # Versioned binaries such as ~/.local/share/claude/versions/2.1.346 are named after their directory.
      while (n ~ /^([0-9]|versions$)/) { exe = substr(exe, 1, length(exe) - length(n) - 1); n = base(exe) }
      return n == "ccd-cli" ? "claude" : n
    }
    function size(kib) { return kib >= 1048576 ? sprintf("%.1f GiB", kib / 1048576) : sprintf("%d MiB", kib / 1024) }
    $1 > 0 { print name() " " size($1); if (++count == limit) exit }'
