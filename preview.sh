#!/bin/bash
set -u
umask 077

path="$1"
cache="${XDG_RUNTIME_DIR:-$HOME/.cache}/omarchy-launcher/previews"
[[ -f $path || -d $path ]] || exit 1

show() {
  printf '%s\n' "$1"
  stat -Lc $'%s\n%Y' -- "$path"
}

picture() {
  mkdir -p "$cache"
  export path image="$cache/$(stat -Lc '%n %s %Y' -- "$path" | sha256sum | cut -c1-32).png"
  [[ -s $image ]] || timeout 5 "$@" >/dev/null 2>&1
  [[ -s $image ]] && show image && printf '%s' "$image"
}

pdf() { pdftoppm -png -singlefile -scale-to 1600 "$path" "${image%.png}"; }
video() { ffmpegthumbnailer -i "$path" -o "$image" -s 1280; }
export -f pdf video

if [[ -d $path ]]; then
  show folder
  ls -Ap --group-directories-first -- "$path" 2>/dev/null | head -n 200
  exit
fi

case "$(file -Lb --mime-type -- "$path")" in
image/*) show image; printf '%s' "$path"; exit ;;
application/pdf) picture bash -c pdf && exit ;;
video/*) picture bash -c video && exit ;;
esac

if [[ $(file -Lb --mime-encoding -- "$path") == binary ]]; then
  show other
elif [[ ${path,,} =~ \.(md|markdown)$ ]]; then
  show markdown
  head -c 60000 -- "$path"
else
  show code
  head -c 60000 -- "$path" | timeout 5 bat --color=always --theme=ansi --style=plain --paging=never --tabs=4 --line-range=:400 --file-name="${path##*/}"
fi
