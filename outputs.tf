output "ip" {
  value       = aws_eip.port_forwarding.private_ip
  description = "IP address associated with the instance"
}
