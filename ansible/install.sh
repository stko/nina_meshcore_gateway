#!/bin/bash
# if [ $# -eq 0 ]; then
#     echo "You must provide the IP or hostname of the Raspberry Pi to configure."
#     exit 1
# fi
ansible-playbook --ask-become-pass -vv -i nmg_hosts.yaml nmg_playbook.yml

