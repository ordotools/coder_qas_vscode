#!/bin/bash
# Allow localhost and docker internal communication
iptables -A OUTPUT -o lo -j ACCEPT
iptables -A OUTPUT -d 127.0.0.0/8 -j ACCEPT
iptables -A OUTPUT -d 10.0.0.0/8 -j ACCEPT
iptables -A OUTPUT -d 172.16.0.0/12 -j ACCEPT
iptables -A OUTPUT -d 192.168.0.0/16 -j ACCEPT
# Allow established connections (for coder agent)
iptables -A OUTPUT -m state --state ESTABLISHED,RELATED -j ACCEPT
# Allow DNS (needed for initial setup)
iptables -A OUTPUT -p udp --dport 53 -j ACCEPT
# Allow git (for assignments clone) - remove this line for stricter lockdown
iptables -A OUTPUT -p tcp --dport 443 -d github.com -j ACCEPT
# Drop everything else for student user
iptables -A OUTPUT -m owner --uid-owner 1000 -j DROP
