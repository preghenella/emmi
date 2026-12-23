#! /usr/bin/env bash
set -euo pipefail

if [ $# -ne 3 ]; then
    echo " usage: $0 [board] [sensor] [mode]"
    echo
    echo "  mode=[iv,vover,temp,map,light,center] "
    exit 1
fi
BOARD=$1
SENSOR=$2
MODE=$3

export EMMI_MODE=${MODE}
export EMMI_BOARD=${BOARD}
export EMMI_SENSOR=${SENSOR}

### defaults
export EMMI_DXPOS="0"
export EMMI_DYPOS="0"
export EMMI_DZPOS="0"
case "${SENSOR}" in
#    A*) export EMMI_VOVERS="5" ;;
    A*) export EMMI_VOVERS="9" ;;
#    B*) export EMMI_VOVERS="3" ;;
    B*) export EMMI_VOVERS="7" ;;
    *)  echo "Unknown sensor: $sensor"; exit 1 ;;
esac
export EMMI_TEMPS="20"
export EMMI_LIGHTONLY="false"
export EMMI_CLEAN="true"

while [ -e /tmp/EMMI.pause ]; do
    sleep 1
done

case "${EMMI_MODE}" in

    iv)
#	export EMMI_TEMPS="17 19 21 23"
	export EMMI_TEMPS="20"
	rnohup /emmi/measure/ivscan/run-ivscan ${EMMI_BOARD} ${EMMI_SENSOR} "${EMMI_TEMPS}"
	;;
    
    vover)
	case "${SENSOR}" in
#	    A*) export EMMI_VOVERS="7 5 4 3 2 1" ;;
#	    A*) export EMMI_VOVERS="9.00 9.25 9.50 9.75 10.00 10.25 10.50 10.75 11.00 11.25 11.50 11.75 12.00" ;;
	    A*) export EMMI_VOVERS="9.50 9.55 9.60 9.65 9.70 9.75 9.80 9.85 9.90 9.95 10.00 10.05 10.10 10.15 10.20 10.25 10.30 10.35 10.40 10.45 10.50" ;;
	    B*) export EMMI_VOVERS="5 3 2.5 2 1.5 0.75" ;;
	    *)  echo "Unknown sensor: $sensor"; exit 1 ;;
	esac
	rnohup /emmi/measure/measure_2/main.sh ${SENSOR}
	;;
    
    temp)
	export EMMI_TEMPS="17 19 21 23"
	rnohup /emmi/measure/measure_2/main.sh ${SENSOR}
	;;
    
    map)
	export EMMI_DXPOS="-0.710 0.710"
	export EMMI_DYPOS="-1.215 -0.405 0.405 1.215"
	export EMMI_DZPOS="0"
	rnohup /emmi/measure/measure_2/main.sh ${SENSOR}
	;;
    
    light)
	export EMMI_DXPOS="-0.710 0.710"
	export EMMI_DYPOS="-1.215 -0.405 0.405 1.215"
	export EMMI_DZPOS="0"
	export EMMI_LIGHTONLY="true"
	rnohup /emmi/measure/measure_2/main.sh ${SENSOR}
	;;
    
    center)
	rnohup /emmi/measure/measure_2/main.sh ${SENSOR}
	;;

    dummy)
	rnohup /emmi/measure/measure_2/main.sh ${SENSOR}
	;;
    
    *)
	echo " unknown mode: $MODE"
	exit 1
	;;
esac

