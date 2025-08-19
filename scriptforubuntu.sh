#!/bin/bash
set -e

NEXUS_VERSION="3.78.0-14"
NEXUS_URL="https://download.sonatype.com/nexus/3/nexus-unix-x86-64-${NEXUS_VERSION}.tar.gz"
INSTALL_DIR="/opt/nexus"
NEXUS_USER="nexus"

echo "=== Updating system ==="
sudo apt update -y && sudo apt upgrade -y

echo "=== Installing Java 17 and wget ==="
sudo apt install -y openjdk-17-jdk wget

JAVA_HOME=$(dirname $(dirname $(readlink -f $(which java))))
echo "✅ Java installed at $JAVA_HOME"

echo "=== Creating Nexus user ==="
sudo useradd -m -d /home/$NEXUS_USER -s /bin/bash $NEXUS_USER

echo "=== Preparing Nexus install directory ==="
sudo mkdir -p $INSTALL_DIR

echo "=== Downloading Nexus $NEXUS_VERSION ==="
cd /tmp
wget -q $NEXUS_URL -O nexus.tar.gz

echo "=== Extracting Nexus ==="
sudo tar xzf nexus.tar.gz -C $INSTALL_DIR
NEXUS_DIR=$(ls $INSTALL_DIR | grep nexus-${NEXUS_VERSION})

echo "=== Setting ownership ==="
sudo chown -R $NEXUS_USER:$NEXUS_USER $INSTALL_DIR
sudo chown -R $NEXUS_USER:$NEXUS_USER /home/$NEXUS_USER

echo "=== Configuring Nexus to run as $NEXUS_USER ==="
echo "run_as_user=\"$NEXUS_USER\"" | sudo tee $INSTALL_DIR/$NEXUS_DIR/bin/nexus.rc

echo "=== Creating systemd service ==="
sudo tee /etc/systemd/system/nexus.service > /dev/null <<EOL
[Unit]
Description=Nexus Repository Manager
After=network.target

[Service]
Type=forking
LimitNOFILE=65536
ExecStart=$INSTALL_DIR/$NEXUS_DIR/bin/nexus start
ExecStop=$INSTALL_DIR/$NEXUS_DIR/bin/nexus stop
User=$NEXUS_USER
Restart=on-abort

[Install]
WantedBy=multi-user.target
EOL

echo "=== Enabling and starting Nexus ==="
sudo systemctl daemon-reload
sudo systemctl enable nexus
sudo systemctl start nexus

echo "=== Nexus installation complete ==="
echo "Access Nexus at: http://<your-ec2-public-ip>:8081"
echo "Admin password (first login):"
sudo cat /opt/nexus/sonatype-work/nexus3/admin.password
