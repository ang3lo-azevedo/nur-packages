#!/usr/bin/env bash
# Reads `vol-rs -h` on stdin and prints the full name of every plugin it has.
exec awk '/^    [^ ]/ && $1 ~ /^[a-z]+(\.[A-Za-z0-9_]+)+$/ { print $1 }'
