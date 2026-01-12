#!/bin/bash
# User Data Script for ${project_name} ${environment} Environment

# Update the system
yum update -y

# Install necessary packages
yum install -y httpd
yum install -y amazon-cloudwatch-agent

# Start and enable Apache
systemctl start httpd
systemctl enable httpd

# Create a simple index page
cat > /var/www/html/index.html << 'EOF'
<!DOCTYPE html>
<html>
<head>
    <title>${project_name} - ${environment}</title>
    <style>
        body { font-family: Arial, sans-serif; margin: 40px; }
        .container { max-width: 800px; margin: 0 auto; }
        .header { background-color: #232f3e; color: white; padding: 20px; border-radius: 5px; }
        .content { background-color: #f8f9fa; padding: 20px; border-radius: 5px; margin-top: 20px; }
        .status { color: #28a745; font-weight: bold; }
    </style>
</head>
<body>
    <div class="container">
        <div class="header">
            <h1>${project_name}</h1>
            <p>Environment: <span class="status">${environment}</span></p>
        </div>
        <div class="content">
            <h2>Welcome to the Multi-Tier Web Application</h2>
            <p><strong>Status:</strong> <span class="status">Application Running</span></p>
            <p><strong>Server:</strong> <span id="hostname"></span></p>
            <p><strong>Timestamp:</strong> <span id="timestamp"></span></p>

            <h3>Architecture Components:</h3>
            <ul>
                <li>✅ Application Load Balancer</li>
                <li>✅ Auto Scaling Group</li>
                <li>✅ EC2 Instances in Private Subnets</li>
                <li>✅ RDS PostgreSQL Database</li>
                <li>✅ VPC with Public/Private Subnets</li>
                <li>✅ Security Groups with Least Privilege</li>
                <li>✅ CloudWatch Monitoring</li>
            </ul>
        </div>
    </div>

    <script>
        document.getElementById('hostname').textContent = window.location.hostname;
        document.getElementById('timestamp').textContent = new Date().toLocaleString();
    </script>
</body>
</html>
EOF

# Create a health check endpoint
cat > /var/www/html/health << 'EOF'
OK
EOF

# Configure CloudWatch agent (basic configuration)
cat > /opt/aws/amazon-cloudwatch-agent/etc/amazon-cloudwatch-agent.json << 'EOF'
{
    "metrics": {
        "namespace": "${project_name}/${environment}",
        "metrics_collected": {
            "cpu": {
                "measurement": [
                    "cpu_usage_idle",
                    "cpu_usage_iowait",
                    "cpu_usage_user",
                    "cpu_usage_system"
                ],
                "metrics_collection_interval": 60
            },
            "disk": {
                "measurement": [
                    "used_percent"
                ],
                "metrics_collection_interval": 60,
                "resources": [
                    "*"
                ]
            },
            "diskio": {
                "measurement": [
                    "io_time"
                ],
                "metrics_collection_interval": 60,
                "resources": [
                    "*"
                ]
            },
            "mem": {
                "measurement": [
                    "mem_used_percent"
                ],
                "metrics_collection_interval": 60
            },
            "netstat": {
                "measurement": [
                    "tcp_established",
                    "tcp_time_wait"
                ],
                "metrics_collection_interval": 60
            },
            "swap": {
                "measurement": [
                    "swap_used_percent"
                ],
                "metrics_collection_interval": 60
            }
        }
    },
    "logs": {
        "logs_collected": {
            "files": {
                "collect_list": [
                    {
                        "file_path": "/var/log/httpd/access_log",
                        "log_group_name": "/aws/ec2/${project_name}-${environment}/httpd-access",
                        "log_stream_name": "{instance_id}",
                        "timezone": "UTC"
                    },
                    {
                        "file_path": "/var/log/httpd/error_log",
                        "log_group_name": "/aws/ec2/${project_name}-${environment}/httpd-error",
                        "log_stream_name": "{instance_id}",
                        "timezone": "UTC"
                    }
                ]
            }
        }
    }
}
EOF

# Start CloudWatch agent
/opt/aws/amazon-cloudwatch-agent/bin/amazon-cloudwatch-agent-ctl -a fetch-config -m ec2 -c file:/opt/aws/amazon-cloudwatch-agent/etc/amazon-cloudwatch-agent.json -s

# Set up log rotation for Apache logs
cat > /etc/logrotate.d/httpd << 'EOF'
/var/log/httpd/*log {
    daily
    missingok
    rotate 52
    compress
    delaycompress
    notifempty
    create 640 apache apache
    sharedscripts
    postrotate
        /bin/systemctl reload httpd.service > /dev/null 2>/dev/null || true
    endscript
}
EOF

# Ensure Apache starts on boot
systemctl enable httpd

# Log completion
echo "User data script completed at $(date)" >> /var/log/user-data.log