# Deployment Guide

This guide provides step-by-step instructions for deploying the multi-tier web application infrastructure.

## Pre-Deployment Checklist

### AWS Account Setup
- [ ] AWS Account with appropriate permissions
- [ ] AWS CLI configured (`aws configure`)
- [ ] Terraform installed (>= 1.0)
- [ ] Sufficient service limits (EC2, RDS, VPC)

### Required Permissions
Your AWS credentials need the following permissions:
```json
{
    "Version": "2012-10-17",
    "Statement": [
        {
            "Effect": "Allow",
            "Action": [
                "ec2:*",
                "rds:*",
                "iam:*",
                "elasticloadbalancing:*",
                "autoscaling:*",
                "cloudwatch:*",
                "logs:*"
            ],
            "Resource": "*"
        }
    ]
}
```

## Step-by-Step Deployment

### 1. Environment Preparation

```bash
# Clone or create the project directory
mkdir multi-tier-app && cd multi-tier-app

# Verify AWS credentials
aws sts get-caller-identity

# Check Terraform version
terraform version
```

### 2. Configuration

```bash
# Copy the example variables file
cp terraform.tfvars.example terraform.tfvars
```

Edit `terraform.tfvars`:
```hcl
# Region Configuration
aws_region   = "us-east-1"
project_name = "Multi Tier App"
environment  = "Dev"

# Network Configuration
vpc_cidr = "10.0.0.0/16"

# Compute Configuration
instance_type = "t3.micro"
key_pair_name = "my-key-pair"  # Optional: for SSH access

# Database Configuration
db_instance_class = "db.t3.micro"
db_name          = "appdb"
db_username      = "dbadmin"
db_password      = "SecurePassword123!"  # Use AWS Secrets Manager in production
```

### 3. EC2 Key Pair (Optional)

If you want SSH access to instances:

```bash
# Create a new key pair
aws ec2 create-key-pair \
    --key-name my-key-pair \
    --query 'KeyMaterial' \
    --output text > my-key-pair.pem

# Set proper permissions
chmod 400 my-key-pair.pem

# Update terraform.tfvars with the key pair name
```

### 4. Terraform Initialization

```bash
# Initialize Terraform (downloads providers and modules)
terraform init

# Validate configuration
terraform validate

# Format code (optional)
terraform fmt -recursive
```

### 5. Plan Review

```bash
# Generate and review the execution plan
terraform plan

# Save plan to file for review
terraform plan -out=deployment.plan
```

**Review the plan carefully:**
- Verify resource counts match expectations
- Check that sensitive data (passwords) are marked as sensitive
- Ensure resources are created in the correct region/AZs

### 6. Deployment

```bash
# Apply the configuration
terraform apply

# Or apply the saved plan
terraform apply deployment.plan
```

**Expected deployment time**: 10-15 minutes

### 7. Verification

```bash
# Get important outputs
terraform output

# Test the application
ALB_DNS=$(terraform output -raw alb_dns_name)
curl -I http://$ALB_DNS

# Check in browser
echo "Visit: http://$ALB_DNS"
```

## Post-Deployment Tasks

### 1. Verify Application Health

```bash
# Check ALB target health
aws elbv2 describe-target-health \
    --target-group-arn $(terraform output -raw alb_target_group_arn)

# Check Auto Scaling Group
aws autoscaling describe-auto-scaling-groups \
    --auto-scaling-group-names $(terraform output -raw asg_name)
```

### 2. Test Database Connectivity

From an EC2 instance:
```bash
# Connect via Systems Manager Session Manager (no SSH required)
INSTANCE_ID=$(aws ec2 describe-instances \
    --filters "Name=tag:Name,Values=Multi Tier App-Dev-app-server" \
    --query 'Reservations[0].Instances[0].InstanceId' \
    --output text)

aws ssm start-session --target $INSTANCE_ID

# Once connected to the instance:
sudo yum install postgresql -y
psql -h $(terraform output -raw db_instance_endpoint) -U dbadmin -d appdb
```

### 3. Configure Monitoring

```bash
# View CloudWatch Dashboard
echo "Dashboard: https://console.aws.amazon.com/cloudwatch/home?region=us-east-1#dashboards:name=$(terraform output -raw dashboard_name)"

# Check CloudWatch Logs
aws logs describe-log-groups \
    --log-group-name-prefix "/aws/ec2/Multi Tier App-Dev"
```

## Environment-Specific Deployments

### Development Environment
```hcl
# terraform.tfvars for dev
environment       = "Dev"
instance_type     = "t3.micro"
db_instance_class = "db.t3.micro"
```

### Staging Environment
```hcl
# terraform.tfvars for staging
environment       = "Staging"
instance_type     = "t3.small"
db_instance_class = "db.t3.small"
```

### Production Environment
```hcl
# terraform.tfvars for production
environment       = "Prod"
instance_type     = "t3.medium"
db_instance_class = "db.t3.medium"
# Enable deletion protection, longer backup retention, etc.
```

## SSL/HTTPS Configuration

### 1. Request Certificate

```bash
# Request certificate via ACM
aws acm request-certificate \
    --domain-name yourdomain.com \
    --validation-method DNS
```

### 2. Update ALB Configuration

Uncomment HTTPS listener in `modules/alb/main.tf` and add:
```hcl
variable "certificate_arn" {
  description = "ARN of the SSL certificate"
  type        = string
  default     = "arn:aws:acm:us-east-1:123456789012:certificate/abc12345-1234-5678-9012-abc123456789"
}
```

### 3. Update DNS

Point your domain to the ALB DNS name:
```bash
ALB_DNS=$(terraform output -raw alb_dns_name)
echo "Create CNAME record: yourdomain.com -> $ALB_DNS"
```

## Backup and Disaster Recovery

### Database Backups
```bash
# Manual backup
aws rds create-db-snapshot \
    --db-instance-identifier $(terraform output -raw db_instance_identifier) \
    --db-snapshot-identifier manual-backup-$(date +%Y%m%d)
```

### Infrastructure Backup
```bash
# Export Terraform state
terraform show -json > infrastructure-backup-$(date +%Y%m%d).json

# Backup Terraform files
tar -czf terraform-backup-$(date +%Y%m%d).tar.gz *.tf modules/
```

## Scaling Operations

### Manual Scaling
```bash
# Scale up Auto Scaling Group
aws autoscaling update-auto-scaling-group \
    --auto-scaling-group-name $(terraform output -raw asg_name) \
    --desired-capacity 4
```

### Database Scaling
```bash
# Scale up RDS instance (requires downtime)
aws rds modify-db-instance \
    --db-instance-identifier $(terraform output -raw db_instance_identifier) \
    --db-instance-class db.t3.small \
    --apply-immediately
```

## Troubleshooting Common Issues

### Issue: ALB Health Checks Failing
```bash
# Check security group rules
aws ec2 describe-security-groups \
    --group-ids $(terraform output -raw app_security_group_id)

# Check instance status
aws ec2 describe-instance-status \
    --instance-ids $(aws autoscaling describe-auto-scaling-groups \
        --auto-scaling-group-names $(terraform output -raw asg_name) \
        --query 'AutoScalingGroups[0].Instances[*].InstanceId' \
        --output text)
```

### Issue: Database Connection Refused
```bash
# Verify database status
aws rds describe-db-instances \
    --db-instance-identifier $(terraform output -raw db_instance_identifier)

# Check security group
aws ec2 describe-security-groups \
    --group-ids $(terraform output -raw db_security_group_id)
```

### Issue: High CPU Utilization
```bash
# Check CloudWatch metrics
aws cloudwatch get-metric-statistics \
    --namespace AWS/EC2 \
    --metric-name CPUUtilization \
    --dimensions Name=AutoScalingGroupName,Value=$(terraform output -raw asg_name) \
    --start-time $(date -u -d '1 hour ago' +%Y-%m-%dT%H:%M:%S) \
    --end-time $(date -u +%Y-%m-%dT%H:%M:%S) \
    --period 300 \
    --statistics Average
```

## Cleanup and Destruction

### Safe Cleanup Process

1. **Backup Important Data**
   ```bash
   # Create final database snapshot
   aws rds create-db-snapshot \
       --db-instance-identifier $(terraform output -raw db_instance_identifier) \
       --db-snapshot-identifier final-backup-$(date +%Y%m%d)
   ```

2. **Scale Down Resources**
   ```bash
   # Scale ASG to 0 to stop charges
   aws autoscaling update-auto-scaling-group \
       --auto-scaling-group-name $(terraform output -raw asg_name) \
       --min-size 0 \
       --desired-capacity 0
   ```

3. **Destroy Infrastructure**
   ```bash
   terraform destroy
   ```

### Emergency Cleanup
If normal destroy fails:
```bash
# Force destroy (use with caution)
terraform destroy -auto-approve

# Clean up any remaining resources manually in AWS Console
```

## Security Hardening Checklist

- [ ] Database passwords stored in AWS Secrets Manager
- [ ] SSL/TLS certificates configured
- [ ] VPC Flow Logs enabled
- [ ] CloudTrail logging enabled
- [ ] GuardDuty threat detection enabled
- [ ] Regular security group audits
- [ ] Instance patching strategy implemented
- [ ] Backup encryption verified
- [ ] Access logging configured
- [ ] Multi-factor authentication enforced

This deployment guide should be customized based on your specific organizational requirements and security policies.