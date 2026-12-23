#! /usr/bin/env bash
set -euo pipefail

VSLEEP="15s"
TSLEEP="15m"
LSLEEP="15s"

EXPOSURE="5000" ### [ms]
#NFRAMES_DARK="20"
#NFRAMES_DARK="10"
NFRAMES_DARK="10"

### take all from EMMI variables
BOARD=${EMMI_BOARD}
SENSOR=${EMMI_SENSOR}
DXPOS=${EMMI_DXPOS}
DYPOS=${EMMI_DYPOS}
DZPOS=${EMMI_DZPOS}
TEMPS=${EMMI_TEMPS}
VOVERS=${EMMI_VOVERS}
CLEAN=${EMMI_CLEAN}
LIGHTONLY=${EMMI_LIGHTONLY}

case "${SENSOR}" in
    A*) declare -A NFRAMES_VOVER=( [1]="300"
				   [2]="80"
				   [3]="40"
				   [4]="30"
				   [5]="20"
				   [7]="10" ) ;;
    B*) declare -A NFRAMES_VOVER=( [0.75]="300"
				   [1.5]="80"
				   [2]="40"
				   [2.5]="30"
				   [3]="20"
				   [4]="10"
				   [5]="10" ) ;;
    *)  echo "Unknown sensor: $sensor"; exit 1 ;;
esac

NFRAMES="10"
NREPEAT="25"

dxpos=""
for dx in $(seq -0.5 0.5); do
    val="$(echo "$dx * (2.42 - 1.)" | bc -l)"
    dxpos="$dxpos $(printf "%.3f" "$val")"
done

dypos=""
for dy in $(seq -1.5 1.5); do
    val="$(echo "$dy * (1.36 - 0.55)" | bc -l)"
    dypos="$dypos $(printf "%.3f" "$val")"
done

dzpos="0"

case "${SENSOR}" in
    A*) vbreak_const="51.3" ;;
    B*) vbreak_const="50.9" ;;
    *)  echo "Unknown sensor: $sensor"; exit 1 ;;
esac
vbreak_coeff="0.055"

VBRK_AT20C=${vbreak_const}
VBRK_COEFF=${vbreak_coeff}

splash() {

    date
    echo
    echo " --------------------- "
    echo " EMMI MEASURE_2 SCRIPT "
    echo " --------------------- "
    echo
    echo " EXPOSURE: ${EXPOSURE} "
    echo " NFRAMES_DARK: ${NFRAMES_DARK} "
    echo
    echo " BOARD: ${BOARD} "
    echo " SENSOR: ${SENSOR} "
    echo
    echo " VBRK_AT20C: ${VBRK_AT20C} "
    echo " VBRK_COEFF: ${VBRK_COEFF} "
    echo
    echo " DXPOS: ${DXPOS} "
    echo " DYPOS: ${DYPOS} "
    echo " DZPOS: ${DZPOS} "
    echo
    echo " TEMPS: ${TEMPS} "
    echo " VOVERS: ${VOVERS} "
    echo
    echo " NREPEAT: ${NREPEAT} "
    echo
    echo " LIGHTONLY: ${LIGHTONLY} "
    echo " CLEAN: ${CLEAN} "
    echo 
    echo
    
}

main() {

    ### dummy mode
    if [ "${EMMI_MODE}" = "dummy" ]; then
	sleep 10
	echotelegram " --- this was a dummy test, so long "
	return
    fi
    
    ### ensure everything is off
    echotelegram " --- ensure everything is off " | tee -a init.log
    /emmi/system/gude/switch light off &>> init.log
    /emmi/system/keithley/switch off &>> init.log
    /emmi/system/keithley/vset 0 &>> init.log
    
    ### initialise and find focus
    echotelegram " --- autofocus sensor: ${SENSOR} " | tee -a autofocus.log
    start=$(date +%s)
    /emmi/system/peltier/standby &>> autofocus.log
    /emmi/measure/sensor_focus.sh ${SENSOR} &>> autofocus.log
    elapsed=$(( $(date +%s) - start ))
    hours=$((elapsed / 3600)); minutes=$(((elapsed % 3600) / 60)); seconds=$((elapsed % 60))
    echotelegram " --- done autofocus sensor: ${hours}h ${minutes}m ${seconds}s " | tee -a autofocus.log

    ### sleep a bit to cool down after autofocus
    SLEEP="30m"
    [ ${LIGHTONLY} = true ] && SLEEP="1m"
    echotelegram " --- sleeping to cool down: ${SLEEP} "
    sleep ${SLEEP}
    echotelegram " --- there you go, ready to rock "

    ### loop over X positions
    for dx in ${DXPOS}; do
	
	### loop over Y positions
	for dy in ${DYPOS}; do
	    
	    ### loop over Z positions
	    for dz in ${DZPOS}; do
		
		### align to desired sensor position and take picture with light
		echotelegram " --- sensor align: sensor=${SENSOR} dx=${dx} dy=${dy} " | tee -a align.log
		start=$(date +%s)
		/emmi/system/peltier/standby &>> align.log
		/emmi/measure/sensor_align.sh ${SENSOR} $dx $dy &>> align.log
		/emmi/system/peltier/resume &>> align.log
		elapsed=$(( $(date +%s) - start ))
		hours=$((elapsed / 3600)); minutes=$(((elapsed % 3600) / 60)); seconds=$((elapsed % 60))
		echotelegram " --- done sensor align: ${hours}h ${minutes}m ${seconds}s " | tee -a align.log

		### light data
		LIGHT="run=${RUNNAME}_x=${dx}_y=${dy}_z=${dz}_data=light"
		mv sensor_align.tif ${LIGHT}.tif

		### skip the rest if light-only mode
		[ ${LIGHTONLY} = true ] && continue
		
		### loop over temperatures
		echotelegram " --- loop over temperatures: ${TEMPS} "
		for temp in ${TEMPS}; do
		    vbreak=$(echo "scale=2; (${vbreak_const} + (${temp} - 20.) * ${vbreak_coeff})/1." | bc -l)

		    ### go to desired temperature and wait to stabilise
		    echotelegram " --- next temperature: temp=${temp} vbreak=${vbreak} " | tee -a peltier.log
		    start=$(date +%s)
		    hold=300
		    /emmi/system/peltier/goto ${temp} &>> peltier.log
		    /emmi/system/peltier/wait ${hold} &>> peltier.log
		    elapsed=$(( $(date +%s) - start ))
		    hours=$((elapsed / 3600)); minutes=$(((elapsed % 3600) / 60)); seconds=$((elapsed % 60))
		    echotelegram " --- reached temperature: ${hours}h ${minutes}m ${seconds}s " | tee -a peltier.log
		    
		    ### loop over overvoltages
		    echotelegram " --- loop over overvoltages: ${VOVERS} "
		    for vover in ${VOVERS}; do
			vbias=$(echo "${vbreak} + ${vover}" | bc -l)
			echotelegram " --- next overvoltage: vover=${vover} vbias=${vbias} "

			### set number of frames depending on overvoltage
			NFRAMES=${NFRAMES_VOVER[${vover}]:-10}
			
			### turn vbias off and set voltage
			/emmi/system/keithley/switch off
			/emmi/system/keithley/vset -${vbias}

			### measure
			PREFIX="run=${RUNNAME}_x=${dx}_y=${dy}_z=${dz}_T=${temp}_v=${vbias}"
			echotelegram " --- acquiring picture: exposure=${EXPOSURE}ms nframes=${NFRAMES} nrepeat=${NREPEAT} " | tee -a measure.log
			echotelegram " --- prefix=${PREFIX} " | tee -a measure.log
			start=$(date +%s)
			measure "${PREFIX}" &>> measure.log
			elapsed=$(( $(date +%s) - start ))
			hours=$((elapsed / 3600)); minutes=$(((elapsed % 3600) / 60)); seconds=$((elapsed % 60))
			echotelegram " --- done acquiring picture: ${hours}h ${minutes}m ${seconds}s " | tee -a measure.log
			
		    done ### loop over overvoltages
		    
		done ### loop over temperatures
		
	    done ### loop over Z positions
	    
	done ### loop over Y positions
	
    done ### loop over X positions

    ### ensure everything is off
    echotelegram " --- ensure everything is off " | tee -a init.log
    /emmi/system/gude/switch light off &>> init.log
    /emmi/system/keithley/switch off &>> init.log
    /emmi/system/keithley/vset 0 &>> init.log

    ### completed
    echotelegram " --- all done, so long "

}

measure() {
    local PREFIX=$1

    ### loop over repetitions
    REPEAT=$(seq -f "%03.0f" 0 $((NREPEAT - 1)))
    for I in ${REPEAT}; do

	local DARK="${PREFIX}_data=dark.${I}"
	local HOT="${PREFIX}_data=hot.${I}"
	local DIFF="${PREFIX}_data=diff.${I}"
    
	### dark picture
	echo " --- acquire dark "
	/emmi/system/keithley/switch off && sleep ${VSLEEP}
	acquire ${DARK} ${NFRAMES_DARK}
    
	### hot picture
	echo " --- acquire hot "
	/emmi/system/keithley/switch on && sleep ${VSLEEP}
	dump_keithley > ${HOT}.keithley & KYPID=$!
	acquire ${HOT} ${NFRAMES}
	kill ${KYPID}
	/emmi/system/keithley/switch off

	### subtract                                                                                                
	echo " --- subtract "
	/emmi/system/camera/subtract.py --input1 ${HOT}.tif --input2 ${DARK}.tif --output ${DIFF}.tif

	### clean
	[ $CLEAN = true ] && rm ${DARK}.tif ${HOT}.tif

    done ### loop over repetitions
    
    ### average repetitions                                                                                         
    local DIFF="${PREFIX}_data=diff"
    local DIFFE="${PREFIX}_data=diffe"
    tiffcp ${DIFF}.???.tif ${DIFF}.stack.tif
    /emmi/system/camera/average.py --input ${DIFF}.stack.tif --output ${DIFF}.tif --output_error ${DIFFE}.tif --filter

    ### concatenate keithley                                                                                        
    cat ${PREFIX}_data=hot.???.keithley > ${PREFIX}_data=hot.keithley
    
    ### clean 
    [ ${CLEAN} = true ] && rm ${DIFF}.???.tif ${DIFF}.stack.tif ${PREFIX}_data=hot.???.keithley

    ### telegram
    /emmi/tools/display-image.py --input ${DIFF}.tif --output ${DIFF}.png
    /emmi/telegram/picture ${DIFF}.png "${PREFIX}"
    rm ${DIFF}.png
	
}

dump_keithley() {
    data_file="/run/emmi/keithley/read"
    initial_time=0
    while true; do
        ### check file was updated                                                                                                     
        current_time=$(stat -c %Y ${data_file})
        if [ "${current_time}" -eq "${initial_time}" ]; then
	    sleep 0.1
            continue
        fi
        initial_time=${current_time}
	echo "${current_time} $(cat ${data_file})"
    done
}

acquire() {
    local PREFIX="$1"
    local NFRAMES="$2"
    /emmi/system/camera/cmd --cmd "exposure ${EXPOSURE}"
    /emmi/system/camera/cmd --cmd "arm"
    /emmi/system/camera/cmd --cmd "trigger"    
    /emmi/system/camera/cmd --cmd "acquire ${NFRAMES}"
    /emmi/system/camera/cmd --cmd "disarm"

    /emmi/system/camera/average.py --input /run/emmi/camera/stack.tif --output ${PREFIX}.tif --filter
}

echotelegram() {
    local msg="$*"
    printf '%s\n' "$msg"
    /emmi/telegram/message "$msg"
}

### prepare to run main

DATADIR="${HOME}/DATA/EMMI/actual"
RUNNAME=$(date +%Y%m%d-%H%M%S)
mkdir -p ${DATADIR}/${RUNNAME}
cd ${DATADIR}/${RUNNAME}

if [ ! -f ".started" ]; then
    echotelegram " --- starting new EMMI run: ${RUNNAME} "
    echotelegram " --- board=${EMMI_BOARD} sensor=${EMMI_SENSOR} mode=${EMMI_MODE}"
    echotelegram " --- running from ${PWD} "
    [ ${LIGHTONLY} = true ] && echotelegram " --- light-only mode "
    splash | tee splash.log
    touch /tmp/EMMI.running
    { time -p main; } &>> main.log
    rm /tmp/EMMI.running
else
    echo " --- run was already started here "
fi

cd -
