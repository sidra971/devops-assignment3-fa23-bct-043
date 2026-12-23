#!/bin/bash
# EC2 (Amazon Linux 2023) - Jenkins setup for DevOps Assignment 03
set -euo pipefail
echo "== swap (1 GB RAM instance) =="
if ! sudo swapon --show | grep -q /swapfile; then
  sudo dd if=/dev/zero of=/swapfile bs=1M count=1536 status=none
  sudo chmod 600 /swapfile && sudo mkswap /swapfile >/dev/null && sudo swapon /swapfile
  grep -q /swapfile /etc/fstab || echo '/swapfile swap swap defaults 0 0' | sudo tee -a /etc/fstab >/dev/null
fi
free -m
echo "== Java 21 (Amazon Corretto) =="
sudo dnf install -y -q java-21-amazon-corretto-headless fontconfig
java -version 2>&1
echo "== Jenkins LTS (WAR) =="
sudo mkdir -p /opt/jenkins
[ -f /opt/jenkins/jenkins.war ] || sudo curl -fsSL -o /opt/jenkins/jenkins.war https://get.jenkins.io/war-stable/latest/jenkins.war
id jenkins >/dev/null 2>&1 || sudo useradd --system --home-dir /var/lib/jenkins --create-home --shell /bin/bash jenkins
sudo usermod -aG docker jenkins
sudo -u jenkins java -jar /opt/jenkins/jenkins.war --version
echo "== plugin installation manager =="
PIM=$(curl -fsSL https://api.github.com/repos/jenkinsci/plugin-installation-manager-tool/releases/latest | grep -o 'https://[^"]*jenkins-plugin-manager-[0-9.]*\.jar' | head -1)
[ -f /opt/jenkins/pim.jar ] || sudo curl -fsSL -o /opt/jenkins/pim.jar "$PIM"
sudo -u jenkins mkdir -p /var/lib/jenkins/plugins
sudo -u jenkins java -jar /opt/jenkins/pim.jar --war /opt/jenkins/jenkins.war -d /var/lib/jenkins/plugins \
  --plugins git github workflow-aggregator docker-workflow junit email-ext mailer credentials-binding \
            pipeline-stage-view configuration-as-code job-dsl 2>&1 | tail -5
ls /var/lib/jenkins/plugins | grep -c '\.jpi$'
echo "== Mailpit test SMTP server (localhost only) =="
sudo docker inspect a3-mailpit >/dev/null 2>&1 || sudo docker run -d --name a3-mailpit --restart unless-stopped \
  --memory 64m -p 127.0.0.1:1025:1025 -p 127.0.0.1:8025:8025 axllent/mailpit
df -h /
