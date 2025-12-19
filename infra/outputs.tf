output "vpn_server_public_ip" {
  description = "Public IP address of the VPN server"
  value       = aws_instance.vpn_server.public_ip
}

output "ssh_connect_command" {
  description = "Command to SSH into the server"
  value       = "ssh -i vpn_key.pem ubuntu@${aws_instance.vpn_server.public_ip}"
}
