#! /usr/bin/env bash
set -euo pipefail

source /emmi/measure/common.sh
database="/emmi/database/positions.txt"

if [ $# -ne 3 ]; then
    echo " usage: $0 [sensor] [dx] [dy] "
    exit 1
fi
sensor=$1
dx=$2
dy=$3

case "$sensor" in
    A*) tsvsize=0.2 ;;
    B*) tsvsize=0.3 ;;
    *)  echo "Unknown sensor: $sensor"; exit 1 ;;
esac

read x y < <(awk -v s="$sensor" '$1==s {print $2, $3; found=1; exit} END {if (!found) exit 1}' ${database}) \
    || { echo "sensor ${sensor} not found"; exit 1; }

_moving on
_homexy
_movexy $x $y

_camera "exposure 50"
_camera "arm"
_camera "trigger"

_light on
_acquire 1 sensor_align

read xcen ycen < <(/emmi/tools/find_square_centre.py sensor_align.tif ${tsvsize} --save-overlay)
/emmi/telegram/picture /tmp/detected_square_overlay.png "detected TSV square"

echo $dx $dy

ddx=$(echo "$xcen + $dx" | bc -l) 
ddy=$(echo "$ycen + $dy" | bc -l) 

echo $dx $dy

_jogxy $ddx $ddy

_acquire 1 sensor_align
/emmi/tools/display-image.py --input sensor_align.tif --output sensor_align.png
/emmi/telegram/picture sensor_align.png "aligned sensor: dx=${dx} | dy=${dy}"

echo $dx $dy

_light off
_camera "disarm"
_moving off
