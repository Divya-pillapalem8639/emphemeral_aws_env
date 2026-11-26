output "instance_id" {
  description = "EC2 instance ID of the temporary preview server"
  value       = aws_instance.preview_server.id
}

output "public_ip" {
  description = "Public IP address used to test the preview server"
  value       = aws_instance.preview_server.public_ip
}

output "preview_url" {
  description = "Browser URL for the preview application"
  value       = "http://${aws_instance.preview_server.public_ip}:8080"
}

output "health_url" {
  description = "Health check endpoint URL"
  value       = "http://${aws_instance.preview_server.public_ip}:8080/health"
}
