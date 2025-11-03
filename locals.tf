locals {
  # Common resource tags
  common_tags = {
    Name        = "web-server"
    Environment = "dev"
    Terraform   = "true"
    Project     = "ec2-web-server"
    ManagedBy   = "terraform"
  }

  # EC2 user data script for Nginx installation
  user_data = <<-EOF
    #!/bin/bash
    # Update system packages
    dnf update -y

    # Install Nginx
    dnf install -y nginx

    # Create simple index page
    cat > /usr/share/nginx/html/index.html << 'HTML'
    <!DOCTYPE html>
    <html>
    <head>
        <title>Web Server - web4.simon-lynch.sbx.hashidemos.io</title>
    </head>
    <body>
        <h1>Welcome to the Web Server</h1>
        <p>Server is running successfully on AWS EC2 behind Application Load Balancer.</p>
        <p>HTTPS termination at ALB, HTTP traffic to EC2 instance.</p>
    </body>
    </html>
    HTML

    # Start and enable Nginx
    systemctl start nginx
    systemctl enable nginx
  EOF
}
