#!/bin/bash
set -u
umask 077

kind="$1"
shift
unset FZF_DEFAULT_OPTS FZF_DEFAULT_OPTS_FILE
cache="${XDG_RUNTIME_DIR:-$HOME/.cache}/omarchy-launcher"
mkdir -p "$cache"
cd "$HOME" || exit 1

list_files() {
  fd "$@" --no-ignore --strip-cwd-prefix -E .git -E node_modules -E __pycache__ . 2>/dev/null
}

list_hidden() {
  list_files --hidden
}

list_pages() {
  local config="${XDG_CONFIG_HOME:-$HOME/.config}" database
  for database in "$config"/{google-chrome,chromium,BraveSoftware/Brave-Browser}/*/History; do
    [[ -f $database ]] || continue
    sqlite3 -readonly -cmd '.timeout 5000' -separator $'\t' "$database" \
      "select last_visit_time, replace(replace(title, char(9), ' '), char(10), ' '), url from urls
       where hidden = 0 and url like 'http%' order by last_visit_time desc limit 20000" 2>/dev/null
  done | sort -rn | cut -f2- | awk -F '\t' '!seen[$2]++'
}

save() {
  local new
  new="$(mktemp "$cache/$1.XXXXXX")"
  "list_$1" >"$new"
  mv -f "$new" "$cache/$1"
}

files() {
  local list=files
  [[ $1 =~ (^|[[:space:]/])\. ]] && list=hidden
  [[ -f $cache/$list ]] || save "$list"
  fzf --filter "$1" --scheme=path <"$cache/$list" | head -n 40 | sed 's/^/file\t/'
}

pages() {
  [[ -f $cache/pages ]] || save pages
  { fzf --exact --no-sort --filter "$1" <"$cache/pages"; fzf --filter "$1" --scheme=history <"$cache/pages"; } |
    awk '!seen[$0]++' | head -n 40 | sed 's/^/page\t/'
}

case "$kind" in
all) files "$1"; pages "$1" ;;
pages) pages "$1" ;;
refresh)
  rm -rf "$cache/previews"
  save files &
  save hidden &
  save pages &
  wait
  for path in "$@"; do [[ -e $path ]] || printf '%s\n' "$path"; done
  ;;
*) exit 2 ;;
esac
