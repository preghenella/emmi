_camera() {
    local cmd=$1
    /emmi/system/camera/cmd --cmd "${cmd}"
}

_light() {
    local status=$1
    /emmi/system/gude/switch light ${status}
    [[ "${status}" == "on" ]] && sleep 10
    return 0
}

_moving() {
    local status=$1
    [[ "${status}" == "off" ]] && _saveencoder
    /emmi/system/gude/switch moving ${status} || return 1
    if [[ "${status}" == "on" ]]; then
	while [[ ! -e /dev/THORLABS_MCM301 ]]; do
	    sleep 1
	done
	_recallencoder
    fi
}

_vset() {
    local volt=$1
    /emmi/system/keithley/vset ${volt}
    sleep 15
}

_vbias() {
    local status=$1
    /emmi/system/keithley/switch ${status}
    sleep 15
}

_acquire() {
    if [ $# -ne 2 ]; then
	echo " usage $0 [nframes] [prefix] "
	return 1
    fi
    local nframes=$1
    local prefix=$2
    _camera "acquire ${nframes}"
    /emmi/system/camera/average.py --input /run/emmi/camera/stack.tif --output ${prefix}.tif --filter
}

_oldacquire() {
    if [ $# -ne 3 ]; then
	echo " usage $0 [nframes] [exposure] [prefix] "
	return 1
    fi
    local nframes=$1
    local exposure=$2
    local prefix=$3
    echo " --- acquiring image: ${nframes} frames | ${exposure} ms exposure | ${prefix} "
    /emmi/system/camera/cernia.py --nframes ${nframes} --exposure ${exposure} --prefix ${prefix}
    /emmi/system/camera/average.py --input ${prefix}.stack.tif --output ${prefix}.tif --filter
    rm -rf ${prefix}.stack.tif
}

_wait() {
    for axis in x y z; do /emmi/system/moving/wait ${axis}; done
}

_gpos() {
    for axis in x y z; do /emmi/system/moving/gpos ${axis}; done
}

_home() {
    echo " --- homing "
    for axis in x y z; do /emmi/system/moving/home ${axis}; done
    _wait
#    _setencoder 0 0 0
#    _saveencoder
}

_homexy() {
    echo " --- homing xy "
    for axis in x y; do /emmi/system/moving/home ${axis}; done
    _wait
}

_saveencoder() {
    local x
    local y
    local z
    read -r x y z <<< $(_gpos | tr "\n" " ")
    echo " --- saveencoder: ${x} ${y} ${z} "
    echo "$x $y $z" > /tmp/encoder.save
}

_recallencoder() {
    local x
    local y
    local z
    [[ -e "/tmp/encoder.save" ]] || return 0
    read -r x y z <<< $(cat /tmp/encoder.save)
    echo " --- recallencoder: ${x} ${y} ${z} "
    _setencoder ${x} ${y} ${z}
}

_setencoder() {
    local x=$1
    local y=$2
    local z=$3
    /emmi/system/moving/setencoder x ${x}
    /emmi/system/moving/setencoder y ${y}
    /emmi/system/moving/setencoder z ${z} 
}

_movexy() {
    if [ $# -ne 2 ]; then
	echo " usage: ${FUNCNAME[0]} [x mm] [y mm] "
	return 1
    fi
    local x=$1
    local y=$2
    echo " --- moving: x=$x y=$y mm "
    /emmi/system/moving/movemm x $x
    /emmi/system/moving/movemm y $y
    _wait    
}

_jogxy() {
    if [ $# -ne 2 ]; then
	echo " usage: ${FUNCNAME[0]} [x mm] [y mm] "
	return 1
    fi
    local dx=$1
    local dy=$2
    echo " --- jogging: dx=${dx} dy=${dy} mm "
    local x=$(/emmi/system/moving/gposmm x)
    local y=$(/emmi/system/moving/gposmm y)
    x=$(echo "$x + $dx" | bc -l )
    y=$(echo "$y + $dy" | bc -l )
    _movexy $x $y
}

_movez() {
    if [ $# -ne 1 ]; then
	echo " usage: ${FUNCNAME[0]} [z mm] "
	return 1
    fi
    local z=$1
    echo " --- moving: z=$1 mm "
    /emmi/system/moving/movemm z $z
    _wait    
}

_move() {
    echo " --- moving: x=$1 y=$2 z=$3 mm "
    /emmi/system/moving/movemm x $1
    /emmi/system/moving/movemm y $2
    /emmi/system/moving/movemm z $3
    _wait
}

_autofocus() {
    echo " --- autofocusing "
    /emmi/system/camera/autofocus
}
