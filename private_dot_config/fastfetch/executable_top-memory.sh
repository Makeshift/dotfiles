#!/bin/sh
# Prints the three processes using the most memory, one per line, for fastfetch's Command module. Each is named
# from its command line rather than the kernel's 15-character comm, which shows thread names and version strings,
# with its version, PID and the process that started it. Kept short enough to fit beside the small logo at 88 columns.
ps -eo pid=,ppid=,rss=,args= --sort=-rss 2>/dev/null |
  gawk -v limit=3 '
    function base(path) { sub(/\/+$/, "", path); sub(/.*\//, "", path); return path }
    # Sets the globals name and version from a command line.
    function describe(args,    f, nf, exe, i, arg, n) {
      nf = split(args, f, " ")
      exe = f[1]
      n = base(exe)
      version = ""
      if (n ~ /^(node|nodejs|bun|deno|python[0-9.]*|ruby|perl|bash|sh|zsh)$/) {
        for (i = 2; i <= nf; i++) if (f[i] !~ /^-/) { arg = f[i]; break }
        if (match(arg, /@([0-9][0-9.]*)\//, m)) version = m[1]
        if (arg ~ /node_modules\//) {
          sub(/.*node_modules\//, "", arg)
          name = arg ~ /^@/ ? gensub(/^(@[^\/]+\/[^\/]+).*/, "\\1", 1, arg) : gensub(/\/.*/, "", 1, arg)
          return
        }
        if (arg != "") { arg = base(arg); sub(/\.[^.]+$/, "", arg); name = arg; return }
      }
      # Versioned binaries such as ~/.local/share/claude/versions/2.1.346 are named after their directory.
      while (n ~ /^([0-9]|versions$)/) {
        if (n ~ /^[0-9]/) version = gensub(/-.*/, "", 1, n)
        exe = substr(exe, 1, length(exe) - length(n) - 1)
        n = base(exe)
      }
      if (n == "ccd-cli") n = "claude desktop"
      else if (n == "claude" && args ~ / --sdk-url /) n = "claude remote"
      name = n
    }
    function size(kib) { return kib >= 1048576 ? sprintf("%.1f GiB", kib / 1048576) : sprintf("%d MiB", kib / 1024) }
    {
      pid = $1; ppid[pid] = $2; rss[pid] = $3
      sub(/^ *[0-9]+ +[0-9]+ +[0-9]+ +/, ""); cmd[pid] = $0
      if (rss[pid] > 0 && count < limit) top[++count] = pid
    }
    END {
      for (i = 1; i <= count; i++) {
        pid = top[i]
        describe(cmd[pid]); line = name (version != "" ? " " version : "") " [" pid "]"
        parent = ppid[pid]
        if (parent in cmd) {
          describe(cmd[parent])
          # Supervisors and shells say nothing about why the process is there.
          if (name !~ /^(server|init|systemd|sshd.*|tmux.*|-?(ba|z)?sh)$/) line = line " via " name
        }
        printf "%8s  %s\n", size(rss[pid]), line
      }
    }'
