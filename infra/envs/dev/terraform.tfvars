aws_region   = "ap-south-1"
project_name = "hotel-booking"
environment  = "dev"
plan_only    = true

vpc_cidr             = "10.0.0.0/16"
availability_zones   = ["ap-south-1a", "ap-south-1b"]
public_subnet_cidrs  = ["10.0.1.0/24", "10.0.2.0/24"]
private_subnet_cidrs = ["10.0.10.0/24", "10.0.20.0/24"]

app_port          = 80
container_image   = "nginx:alpine"
ecs_cpu           = 256
ecs_memory        = 512
ecs_desired_count = 1

# Dev: smaller instance, shorter backup retention, no deletion protection
rds_instance_class          = "db.t3.micro"
rds_allocated_storage       = 20
rds_backup_retention_period = 3
rds_deletion_protection     = false
rds_multi_az                = false

db_name     = "hoteldb"
db_username = "dbadmin"
db_password = "dev-password-change-me"
