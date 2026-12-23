#! /usr/bin/env bash

DATABASE_NAME="EMMI"
AUTH_TOKEN=${INFLUXDB3_AUTH_TOKEN}

if [ "$#" -ne 1 ]; then
    echo "usage: $0 [data]"
    exit 1
fi
DATA="$@"

influxdb3 write --database ${DATABASE_NAME} --token ${AUTH_TOKEN} "${DATA}" &> /dev/null
exit $?
