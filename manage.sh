#!/bin/bash
set -e

# Configuration
KEY_FILE="infra/vpn_key.pem"
USER="ubuntu"
TF_DIR="infra"

# Helper: Check dependencies
check_deps() {
    if ! command -v terraform &> /dev/null; then
        echo "Error: terraform is not installed."
        exit 1
    fi
}

# Command: Init/Apply
cmd_init() {
    check_deps
    echo "Initializing and applying Terraform..."
    terraform -chdir="$TF_DIR" init
    terraform -chdir="$TF_DIR" apply -auto-approve
    echo "Waiting for instance to be ready..."
    sleep 10
}

# Command: Destroy
cmd_destroy() {
    check_deps
    echo "Destroying infrastructure..."
    terraform -chdir="$TF_DIR" destroy -auto-approve
}

# Command: Add Client
cmd_add_client() {
    CLIENT_NAME=$1
    if [ -z "$CLIENT_NAME" ]; then
        echo "Usage: ./manage.sh add-client <client_name>"
        exit 1
    fi
    
    # Get Server Info from Terraform
    echo "Fetching server info..."
    SERVER_IP=$(terraform -chdir="$TF_DIR" output -raw vpn_server_public_ip)
    
    if [ -z "$SERVER_IP" ]; then
        echo "Error: Could not get Server IP. Is Terraform applied?"
        exit 1
    fi

    # Fix permissions on key just in case
    # Note: terraform generates it in infra/
    if [ -f "$KEY_FILE" ]; then
        chmod 400 "$KEY_FILE"
    else 
        echo "Warning: Key file not found at $KEY_FILE. Is infrastructure active?"
    fi

    echo "Generating keys for $CLIENT_NAME on server..."
    # Generate keys on server to avoid local dependency on wireguard-tools
    # We do everything in a single SSH block to capture variables
    
    # 1. Generate Client Keys on Server
    # 2. Add peer to server config
    # 3. Get Server Public Key
    # 4. Get Assigned IP
    
    OUTPUT=$(ssh -i "$KEY_FILE" -o StrictHostKeyChecking=no "$USER@$SERVER_IP" "bash -s" <<EOF
        # Generate Client Keys safely
        CLIENT_PRIV=\$(wg genkey)
        CLIENT_PUB=\$(echo "\$CLIENT_PRIV" | wg pubkey)
        
        # Add to server
        sudo /usr/local/bin/add-vpn-client "$CLIENT_NAME" "\$CLIENT_PUB" > /tmp/${CLIENT_NAME}_add.log
        
        # Extract IP from log (format: Added peer NAME with IP 10.100.0.X)
        CLIENT_IP=\$(grep "with IP" /tmp/${CLIENT_NAME}_add.log | awk '{print \$NF}')
        
        # Get Server Public Key
        SERVER_PUB=\$(sudo cat /etc/wireguard/server_public.key)
        
        # Return all needed info separated by |
        echo "\$CLIENT_PRIV|\$CLIENT_PUB|\$SERVER_PUB|\$CLIENT_IP"
EOF
    )
    
    # Parse Output
    IFS='|' read -r CLIENT_PRIV CLIENT_PUB SERVER_PUB CLIENT_IP <<< "$OUTPUT"
    
    if [ -z "$CLIENT_PRIV" ] || [ -z "$SERVER_PUB" ]; then
        echo "Error: Failed to configure client on server."
        echo "Debug Output: $OUTPUT"
        exit 1
    fi
    
    echo "Creating config file for $CLIENT_NAME..."
    
    cat <<EOF > "${CLIENT_NAME}.conf"
[Interface]
PrivateKey = $CLIENT_PRIV
Address = $CLIENT_IP/32
DNS = 8.8.8.8

[Peer]
PublicKey = $SERVER_PUB
Endpoint = $SERVER_IP:51820
AllowedIPs = 0.0.0.0/0
PersistentKeepalive = 25
EOF

    echo "-------------------------------------------------------"
    echo "Done! Configuration saved to ${CLIENT_NAME}.conf"
    echo "Import this file into your WireGuard client."
    echo "-------------------------------------------------------"
}

# Main Dispatch
case "$1" in
    init)
        cmd_init
        ;;
    destroy)
        cmd_destroy
        ;;
    add-client)
        shift
        cmd_add_client "$@"
        ;;
    *)
        echo "Usage: $0 {init|destroy|add-client <name>}"
        exit 1
        ;;
esac
