#!/bin/bash
set -e

# --- Install WireGuard ---
apt-get update
apt-get install -y wireguard

# --- Enable IPv4 Forwarding ---
sed -i 's/#net.ipv4.ip_forward=1/net.ipv4.ip_forward=1/' /etc/sysctl.conf
sysctl -p

# --- Generate Server Keys ---
APP_DIR="/etc/wireguard"
umask 077
wg genkey | tee "$APP_DIR/server_private.key" | wg pubkey > "$APP_DIR/server_public.key"

SERVER_PRIVATE_KEY=$(cat "$APP_DIR/server_private.key")

# --- Configure wg0 Interface ---
cat <<EOF > "$APP_DIR/wg0.conf"
[Interface]
Address = 10.100.0.1/24
SaveConfig = true
PostUp = iptables -A FORWARD -i wg0 -j ACCEPT; iptables -t nat -A POSTROUTING -o enX0 -j MASQUERADE
PostDown = iptables -D FORWARD -i wg0 -j ACCEPT; iptables -t nat -D POSTROUTING -o enX0 -j MASQUERADE
ListenPort = 51820
PrivateKey = $SERVER_PRIVATE_KEY
EOF

# Use correct network interface name (likely enX0 or ens5 or eth0)
# We detect the default route interface
DEFAULT_IFACE=$(ip route | grep default | awk '{print $5}')
sed -i "s/enX0/$DEFAULT_IFACE/g" "$APP_DIR/wg0.conf"

# --- Start WireGuard ---
systemctl enable wg-quick@wg0
systemctl start wg-quick@wg0

# --- Helper Script for Adding Clients ---
# We'll rely on SSH-based remote management, but having a local helper is good too.
cat <<'EOF' > /usr/local/bin/add-vpn-client
#!/bin/bash
if [ "$#" -ne 2 ]; then
    echo "Usage: $0 <client_name> <client_public_key>"
    exit 1
fi

CLIENT_NAME=$1
CLIENT_PUB_KEY=$2
CLIENT_IP="10.100.0.$(($(grep -c 'AllowedIPs' /etc/wireguard/wg0.conf) + 2))"

wg set wg0 peer "$CLIENT_PUB_KEY" allowed-ips "$CLIENT_IP/32"
wg-quick save wg0

echo "Added peer $CLIENT_NAME with IP $CLIENT_IP"
EOF

chmod +x /usr/local/bin/add-vpn-client
