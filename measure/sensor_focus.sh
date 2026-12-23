#! /usr/bin/env bash
set -euo pipefail

source /emmi/measure/common.sh
database="/emmi/database/positions.txt"

if [ $# -ne 1 ]; then
    echo " usage: $0 [sensor] "
    exit 1
fi
sensor=$1

read x y < <(awk -v s="$sensor" '$1==s {print $2, $3; found=1; exit} END {if (!found) exit 1}' ${database}) \
    || { echo "sensor ${sensor} not found"; exit 1; }

_moving on
_home
_movexy $x $y
_autofocus
_moving off
