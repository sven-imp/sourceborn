#!/bin/sh
printf '\033c\033]0;%s\a' Sourceborn
base_path="$(dirname "$(realpath "$0")")"
"$base_path/Sourceborn.x86_64" "$@"
