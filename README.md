# Simple AWS WireGuard VPN

A "DevOps-friendly", automated VPN server setup using Terraform and WireGuard. Get your own VPN running in minutes on AWS.

## Prerequisites

1.  **Terraform**: [Install Terraform](https://developer.hashicorp.com/terraform/downloads)
2.  **AWS CLI**: [Install AWS CLI](https://docs.aws.amazon.com/cli/latest/userguide/getting-started-install.html) and configure it (`aws configure`).
3.  **WireGuard Client**: Install on your device ([Download](https://www.wireguard.com/install/)).

## Quick Start

### 1. Initialize Server
Run the management script to provision the EC2 instance and configure WireGuard:

```bash
./manage.sh init
```
*This will run `terraform init` and `apply`. Type `yes` when prompted by Terraform.*

### 2. Add a Client
Create a new VPN user/device (e.g., "phone", "laptop"):

```bash
./manage.sh add-client mylaptop
```

This will:
- Generate keys.
- Add the peer to the server.
- Output a file named `mylaptop.conf`.

### 3. Connect
Import `mylaptop.conf` into your WireGuard client and activate the tunnel.

### 4. Destroy
To remove all resources and stop paying for the EC2 instance:

```bash
./manage.sh destroy
```

## Structure

- **`manage.sh`**: Main entry point script.
- **`infra/`**: Terraform infrastructure code (`main.tf`, `variables.tf`, etc.) and `user_data.sh`.
- **`README.md`**: This documentation.

## Verification
You can check traffic by connecting and visiting [ifconfig.me](https://ifconfig.me) to see your IP address match the AWS EC2 IP.
