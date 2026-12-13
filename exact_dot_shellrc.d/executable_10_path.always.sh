# Highest priority first; entries already in PATH move up to their position here.
_path_dirs=(
  "$HOME/.local/share/mise/shims"
  "$HOME/.dotnet"
  "/opt/OpenLens"
  "${KREW_ROOT:-$HOME/.krew}/bin"
  "/usr/local/texlive/2023/bin/x86_64-linux"
  "$HOME/.pulumi/bin"
  "$HOME/.bun/bin"
  "$HOME/bin"
  "$HOME/work_bin"
  "$HOME/.local/bin"
  "$HOME/go/bin"
  "$HOME/.cargo/bin"
  "/usr/local/go/bin"
  "$HOME/.yarn/bin"
  "$HOME/.config/yarn/global/node_modules/.bin"
  "/usr/bin"
  "/usr/local/bin"
  "/mnt/c/bin"
)

_path_new=""
_path_add() {
  case ":$_path_new:" in
    *":$1:"*) ;;
    *) _path_new="${_path_new:+$_path_new:}$1" ;;
  esac
}
_path_add_list() {
  _path_rest="$1"
  while [ -n "$_path_rest" ]; do
    _path_dir="${_path_rest%%:*}"
    [ -n "$_path_dir" ] && _path_add "$_path_dir"
    [ "$_path_rest" = "$_path_dir" ] && break
    _path_rest="${_path_rest#*:}"
  done
}
for _path_dir in "${_path_dirs[@]}"; do
  _path_add "$_path_dir"
done
_path_add_list "$PATH"

# WSL's appendWindowsPath only reaches processes WSL launches, not sshd sessions.
if [ -n "$SSH_CONNECTION" ] && [ -f /proc/sys/fs/binfmt_misc/WSLInterop ]; then
  case ":$_path_new:" in
    *":/mnt/c/windows/system32:"*) ;;
    *)
      _path_win="$(cd /mnt/c && timeout 3 /mnt/c/Windows/System32/cmd.exe /d /c 'echo %PATH%' 2>/dev/null | tr -d '\r')"
      [ -n "$_path_win" ] && _path_add_list "$(printf '%s' "$_path_win" | sed -E 's#\\#/#g; s#(^|;)([A-Za-z]):#\1/mnt/\L\2#g; s#/+(;|$)#\1#g; s#;#:#g')"
      ;;
  esac
fi

export PATH="$_path_new"
unset -f _path_add _path_add_list
unset _path_dirs _path_new _path_rest _path_dir _path_win
