#!/bin/bash
echo "\$ systemctl status jenkins"; systemctl status jenkins --no-pager | head -12 | cut -c1-160
echo; echo "\$ curl -sI http://127.0.0.1:8080/login | head -3"; curl -sI http://127.0.0.1:8080/login | head -3
echo; echo "\$ ls /var/lib/jenkins/plugins/*.jpi | wc -l"; sudo sh -c 'ls /var/lib/jenkins/plugins/*.jpi | wc -l'
echo; echo "\$ sudo docker ps --filter name=a3-"; sudo docker ps --filter name=a3- --format 'table {{.Names}}\t{{.Image}}\t{{.Status}}\t{{.Ports}}'
