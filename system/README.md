### EMMI target

emmi.target



### EMMI services

EMMI services are installed system-wide in the directory
/etc/systemd/system

They are

emmi-lm73-read.service
emmi-lm73-influxdb.service

To list all services

systemctl list-units --type=service --all

To list EMMI services

systemctl list-units --type=service --all | grep -i emmi

To check the status of a service

systemctl status [service]

For instance

systemctl status emmi-lm73-read.service

To list dependencies

systemctl list-dependencies --reverse [service]

### systemd useful commands
