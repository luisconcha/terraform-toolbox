output "schedule_group_name" {
  description = "Scheduler group name"
  value       = aws_scheduler_schedule_group.main.name
}

output "schedule_group_arn" {
  description = "Scheduler group ARN"
  value       = aws_scheduler_schedule_group.main.arn
}

output "schedule_name" {
  description = "ETL schedule name"
  value       = aws_scheduler_schedule.etl.name
}

output "schedule_arn" {
  description = "ETL schedule ARN"
  value       = aws_scheduler_schedule.etl.arn
}

output "schedule_state" {
  description = "ETL schedule state"
  value       = aws_scheduler_schedule.etl.state
}