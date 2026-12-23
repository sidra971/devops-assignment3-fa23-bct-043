#!/bin/bash
# EC2 instance details from the instance metadata service + installed tools
T=$(curl -s -X PUT http://169.254.169.254/latest/api/token -H "X-aws-ec2-metadata-token-ttl-seconds: 60")
md() { curl -s -H "X-aws-ec2-metadata-token: $T" "http://169.254.169.254/latest/meta-data/$1" | tr '\n' ' '; }
for k in instance-id instance-type placement/region placement/availability-zone public-ipv4 local-hostname ami-id security-groups; do
  printf '%-28s %s\n' "$k:" "$(md $k)"; done
echo; grep PRETTY_NAME /etc/os-release; uptime; free -m; df -h / | tail -1
echo; java -version 2>&1 | head -1; git --version; docker --version
echo "jenkins service: $(systemctl is-active jenkins)  version: $(java -jar /opt/jenkins/jenkins.war --version 2>/dev/null)"
echo; echo "Listening TCP sockets (Jenkins, app, Mailpit bound to 127.0.0.1 only):"
sudo ss -tlnp | awk 'NR==1 || /:(22|8080|5000|1025|8025) /' | awk '{print $1, $4, $6}' | column -t | cut -c1-110
