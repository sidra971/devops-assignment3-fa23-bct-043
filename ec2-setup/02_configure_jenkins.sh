#!/bin/bash
# Configure and start Jenkins (JCasC), webhook relay - DevOps Assignment 03
set -euo pipefail
SMEE_URL="$1"
J=/var/lib/jenkins
# Generate secrets once (random, readable only by jenkins)
sudo -u jenkins mkdir -p $J/casc_secrets && sudo chmod 700 $J/casc_secrets
for s in admin_password mysql_app_password mysql_root_password; do
  sudo test -f $J/casc_secrets/$s || openssl rand -base64 18 | tr -d '/+=' | sudo -u jenkins tee $J/casc_secrets/$s >/dev/null
done
sudo sh -c "chmod 600 $J/casc_secrets/*"
sudo install -o jenkins -g jenkins -m 644 /tmp/jenkins.yaml $J/jenkins.yaml
sudo -u jenkins mkdir -p $J/tmp
sudo systemctl stop jenkins 2>/dev/null || true
# systemd service: Jenkins bound to 127.0.0.1 (reached via SSH tunnel / local webhook relay only)
sudo tee /etc/systemd/system/jenkins.service >/dev/null <<'UNIT'
[Unit]
Description=Jenkins CI (DevOps Assignment 03)
After=network.target docker.service
[Service]
User=jenkins
Group=jenkins
Environment=JENKINS_HOME=/var/lib/jenkins
Environment=CASC_JENKINS_CONFIG=/var/lib/jenkins/jenkins.yaml
Environment=SECRETS=/var/lib/jenkins/casc_secrets
ExecStart=/usr/bin/java -Xms128m -Xmx384m -Djava.awt.headless=true -Djava.io.tmpdir=/var/lib/jenkins/tmp -Djenkins.install.runSetupWizard=false -jar /opt/jenkins/jenkins.war --httpPort=8080 --httpListenAddress=127.0.0.1
Restart=on-failure
[Install]
WantedBy=multi-user.target
UNIT
sudo systemctl daemon-reload
sudo systemctl enable --now jenkins
for i in $(seq 1 90); do curl -s -o /dev/null -w '%{http_code}' http://127.0.0.1:8080/login | grep -q 200 && break; sleep 4; done
echo "Jenkins HTTP: $(curl -s -o /dev/null -w '%{http_code}' http://127.0.0.1:8080/login)"
systemctl is-active jenkins
# GitHub webhook relay: smee.io channel -> local Jenkins /github-webhook/
sudo docker rm -f a3-smee >/dev/null 2>&1 || true
sudo docker run -d --name a3-smee --restart unless-stopped --network host --memory 128m node:20-alpine \
  sh -c "npx --yes smee-client@2 --url $SMEE_URL --target http://127.0.0.1:8080/github-webhook/"
sudo ls -1 $J/plugins | grep -E '\.jpi$' | wc -l
