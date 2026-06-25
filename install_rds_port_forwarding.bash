#!/bin/bash

# Create the port forwarding configuration file
cat <<"EOT" >> /usr/local/bin/rds_port_forwarding.bash
#!/bin/bash
PREVLOGFILE=/root/ip.txt # Note the below section of the code is important in the event of a server restart.
if test -f "$PREVLOGFILE"; then
 truncate -s 0 $PREVLOGFILE
 echo "State file $PREVLOGFILE has been emptied"
fi
python -m SimpleHTTPServer 801 & # NOTE: USE PORT 801 FOR <HEALTH_CHECKS> PARAMETER BELOW
echo 1 -> /proc/sys/net/ipv4/ip_forward
export RDS_ENDPOINT=${rds_instance_endpoint}
export RDS_PORT=${rds_port}
iptables -t nat -A POSTROUTING -j MASQUERADE
while true
do
LOGFILE=/root/ip.txt
Current_IP=$(dig +short ${rds_instance_endpoint} | tail -n1) #NOTE: THE "/ TAIL -n1" piece is critical to ensure only the IP address of the RDS instance is picked.
if [ $LOGFILE = "" ] ; then
 iptables -I INPUT -i eth1 -s $Current_IP -j ACCEPT
 echo $Current_IP > $LOGFILE
else
 Old_IP=$(cat $LOGFILE)
 if [ "$Current_IP" = "$Old_IP" ] ; then
   echo "IP address has not changed ($Old_IP -> $Current_IP)"
 else
   iptables -t nat -D PREROUTING -p tcp --dport 80 -j DNAT --to-destination $Old_IP:${rds_port}
   iptables -t nat -A PREROUTING -p tcp --dport 80 -j DNAT --to-destination $Current_IP:${rds_port}
   sysctl net.ipv4.ip_forward=1
   iptables-save
   echo $Current_IP > $LOGFILE
   echo "IP address has changed ($Old_IP -> $Current_IP)"
 fi
fi
sleep 5
done
EOT

chmod +x /usr/local/bin/rds_port_forwarding.bash

# Create the systemd service
cat <<"EOT" >> /etc/systemd/system/rds_port_forward.service
[Unit]
Description=RDS Port Forwarding Service
After=network.target

[Service]
Type=simple
Restart=always
RestartSec=1
User=root
ExecStart=/usr/bin/bash /usr/local/bin/rds_port_forwarding.bash

[Install]
WantedBy=multi-user.target
EOT

systemctl enable rds_port_forward
systemctl start rds_port_forward
