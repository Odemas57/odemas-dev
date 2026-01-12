output "dashboard_name" {
  description = "Name of the CloudWatch dashboard"
  value       = aws_cloudwatch_dashboard.main.dashboard_name
}

output "log_group_names" {
  description = "Names of the CloudWatch log groups"
  value = {
    app_access = aws_cloudwatch_log_group.app_access_logs.name
    app_error  = aws_cloudwatch_log_group.app_error_logs.name
    system     = aws_cloudwatch_log_group.system_logs.name
  }
}

output "alarm_names" {
  description = "Names of the CloudWatch alarms"
  value = {
    alb_unhealthy_hosts = aws_cloudwatch_metric_alarm.alb_unhealthy_hosts.alarm_name
    alb_response_time   = aws_cloudwatch_metric_alarm.alb_response_time.alarm_name
    rds_cpu_high        = aws_cloudwatch_metric_alarm.rds_cpu_high.alarm_name
    rds_connections     = aws_cloudwatch_metric_alarm.rds_connections_high.alarm_name
  }
}