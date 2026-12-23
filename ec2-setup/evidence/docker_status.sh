#!/bin/bash
echo "\$ docker images (assignment 3 images + base images)"; sudo docker images --format 'table {{.Repository}}\t{{.Tag}}\t{{.ID}}\t{{.Size}}' | grep -E 'REPOSITORY|a3-|mysql|python|mailpit|node'
echo; echo "\$ docker ps --filter name=a3-"; sudo docker ps --filter name=a3- --format 'table {{.Names}}\t{{.Image}}\t{{.Status}}\t{{.Ports}}'
echo; echo "\$ docker network inspect a3-net (containers)"; sudo docker network inspect a3-net -f '{{range .Containers}}{{.Name}}  {{.IPv4Address}}{{"\n"}}{{end}}'
echo "\$ docker volume ls --filter name=a3-"; sudo docker volume ls --filter name=a3-
echo; echo "\$ curl -s http://127.0.0.1:5000/health"; curl -s http://127.0.0.1:5000/health; echo
