# Multi-Tier Web Application Infrastructure

This project provides a production-ready, multi-tier web application infrastructure on AWS using Terraform. The architecture follows AWS best practices for security, scalability, and high availability.

## Architecture Overview

The infrastructure consists of:

- **VPC** with public and private subnets across two availability zones
- **Application Load Balancer** in public subnets for traffic distribution
- **Auto Scaling Group** with EC2 instances in private subnets for the application tier
- **RDS PostgreSQL database** in private subnets with no public access
- **Security Groups** implementing least-privilege access controls
- **IAM roles** with minimal required permissions
- **CloudWatch** logging and monitoring with dashboards and alarms

## Project Structure

```
.
├── main.tf                          # Main Terraform configuration
├── variables.tf                     # Input variables
├── outputs.tf                       # Output values
├── terraform.tfvars.example         # Example variables file
├── README.md                        # This file
└── modules/
    ├── vpc/                         # VPC and networking resources
    │   ├── main.tf
    │   ├── variables.tf
    │   └── outputs.tf
    ├── security-groups/             # Security group configurations
    │   ├── main.tf
    │   ├── variables.tf
    │   └── outputs.tf
    ├── alb/                         # Application Load Balancer
    │   ├── main.tf
    │   ├── variables.tf
    │   └── outputs.tf
    ├── asg/                         # Auto Scaling Group and EC2
    │   ├── main.tf
    │   ├── variables.tf
    │   ├── outputs.tf
    │   └── user_data.sh
    ├── rds/                         # RDS PostgreSQL database
    │   ├── main.tf
    │   ├── variables.tf
    │   └── outputs.tf
    ├── iam/                         # IAM roles and policies
    │   ├── main.tf
    │   ├── variables.tf
    │   └── outputs.tf
    └── cloudwatch/                  # CloudWatch monitoring
        ├── main.tf
        ├── variables.tf
        └── outputs.tf
```

## Prerequisites

1. **Terraform** (>= 1.0)
2. **AWS CLI** configured with appropriate credentials
3. **EC2 Key Pair** (optional, for SSH access to instances)

## Security Features

### Network Security
- VPC with isolated public and private subnets
- NAT Gateways for outbound internet access from private subnets
- Security groups with least-privilege access:
  - ALB: Only HTTP/HTTPS from internet
  - App servers: Only traffic from ALB
  - Database: Only PostgreSQL from app servers

### Identity and Access Management
- EC2 instances use IAM roles instead of access keys
- Minimal permissions for CloudWatch, Systems Manager, and metadata access
- RDS enhanced monitoring with dedicated IAM role

### Data Protection
- RDS encryption at rest enabled
- EBS volumes encrypted
- Database in private subnets with no public access
- SSL/TLS for data in transit

## Monitoring and Logging

### CloudWatch Features
- Custom dashboard with key metrics
- Log groups for application and system logs
- Predefined alarms for:
  - High CPU utilization
  - Unhealthy targets
  - High response times
  - Database connection limits

### Available Metrics
- Application Load Balancer performance
- Auto Scaling Group capacity
- EC2 instance utilization
- RDS database performance

## Quick Start

### 1. Clone and Configure

```bash
# Copy the example variables file
cp terraform.tfvars.example terraform.tfvars

# Edit the variables file with your specific values
vim terraform.tfvars
```

### 2. Required Variables

Update `terraform.tfvars` with your values:

```hcl
aws_region    = "us-east-1"
project_name  = "Multi Tier App"
environment   = "Dev"
vpc_cidr      = "10.0.0.0/16"

# EC2 Configuration
instance_type = "t3.micro"
key_pair_name = "your-ec2-key-pair"  # Create in AWS Console first

# Database Configuration
db_instance_class = "db.t3.micro"
db_name          = "appdb"
db_username      = "dbadmin"
db_password      = "your-secure-password"  # Use a strong password
```

### 3. Deploy Infrastructure

```bash
# Initialize Terraform
terraform init

# Review the deployment plan
terraform plan

# Deploy the infrastructure
terraform apply
```

### 4. Access Your Application

After deployment, get the load balancer DNS name:

```bash
terraform output alb_dns_name
```

Visit `http://<alb_dns_name>` in your browser to see the running application.

## Configuration Options

### Instance Types
- **Development**: `t3.micro` (default)
- **Production**: `t3.medium` or larger

### Database Classes
- **Development**: `db.t3.micro` (default)
- **Production**: `db.t3.medium` or larger

### Auto Scaling
- **Min instances**: 2 (high availability)
- **Max instances**: 6 (configurable in ASG module)
- **Desired capacity**: 2 (configurable)

## Security Best Practices

1. **Use AWS Secrets Manager** for database passwords in production
2. **Enable deletion protection** for RDS in production environments
3. **Configure SSL/TLS certificate** for HTTPS traffic
4. **Enable VPC Flow Logs** for network monitoring
5. **Use separate environments** (dev/staging/prod) with different configurations

## Customization

### Adding HTTPS Support

To enable HTTPS:

1. Request or import an SSL certificate in AWS Certificate Manager
2. Uncomment the HTTPS listener in `modules/alb/main.tf`
3. Add the certificate ARN to your variables

### Database Backup

The RDS instance is configured with:
- 7-day backup retention
- Automated backups during maintenance window
- Performance Insights enabled

### Monitoring Extensions

Additional monitoring can be added:
- Custom CloudWatch metrics
- AWS X-Ray for application tracing
- Third-party monitoring tools (Datadog, New Relic)

## Cost Optimization

### Development Environment
- Use `t3.micro` instances (AWS Free Tier eligible)
- Single AZ deployment (modify for dev environments)
- Reduced backup retention periods

### Production Environment
- Use reserved instances for predictable workloads
- Enable detailed monitoring selectively
- Implement lifecycle policies for log retention

## Troubleshooting

### Common Issues

1. **Key Pair Not Found**
   ```bash
   # Create a key pair in AWS Console or CLI
   aws ec2 create-key-pair --key-name your-key-pair-name --output text > your-key-pair.pem
   ```

2. **Database Connection Issues**
   - Check security group rules
   - Verify database is in private subnets
   - Confirm application instances can resolve DNS

3. **Load Balancer Health Checks**
   - Check if instances are passing health checks
   - Verify security group allows traffic on port 80
   - Review application logs in CloudWatch

### Debugging Commands

```bash
# Check resource status
terraform show

# View state information
terraform state list

# Get specific resource details
terraform state show aws_lb.main
```

## Cleanup

To destroy the infrastructure:

```bash
terraform destroy
```

**Warning**: This will delete all resources including the database. Ensure you have backups if needed.

## Support and Contributing

This infrastructure template is designed to be:
- **Production-ready** with security best practices
- **Modular** for easy customization
- **Well-documented** for team collaboration

For questions or improvements, please review the code and customize according to your specific requirements.

## License

This project is provided as-is for educational and production use. Please review AWS costs and security implications before deploying.