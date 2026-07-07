aws_region   = "ap-south-1"
project_name = "hotel-booking"
environment  = "prod"
plan_only    = true

vpc_cidr             = "10.1.0.0/16"
availability_zones   = ["ap-south-1a", "ap-south-1b"]
public_subnet_cidrs  = ["10.1.1.0/24", "10.1.2.0/24"]
private_subnet_cidrs = ["10.1.10.0/24", "10.1.20.0/24"]

app_port          = 80
container_image   = "nginx:alpine"
ecs_cpu           = 512
ecs_memory        = 1024
ecs_desired_count = 2

# Prod: larger instance, longer backup retention, deletion protection enabled
rds_instance_class          = "db.t3.small"
rds_allocated_storage       = 100
rds_backup_retention_period = 14
rds_deletion_protection     = true
rds_multi_az                = true

db_name     = "hoteldb"
db_username = "dbadmin"
db_password = "prod-password-change-me"
