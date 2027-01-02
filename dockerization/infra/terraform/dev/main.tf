module "network" {
  source = "../modules/network"

  project_name         = var.project_name
  environment          = var.environment
  vpc_cidr             = var.vpc_cidr
  availability_zones   = var.availability_zones
  public_subnet_cidrs  = var.public_subnet_cidrs
  private_subnet_cidrs = var.private_subnet_cidrs
  app_port             = var.app_port
  allowed_app_cidrs    = var.allowed_app_cidrs
  allowed_ssh_cidrs    = var.allowed_ssh_cidrs
}

module "ecr" {
  source = "../modules/ecr"

  repository_name      = "${var.project_name}-${var.environment}"
  image_tag_mutability = "MUTABLE"
  max_image_count      = 5
  force_delete         = true
}

module "rds" {
  source = "../modules/rds"

  project_name               = var.project_name
  environment                = var.environment
  private_subnet_ids         = module.network.private_subnet_ids
  rds_security_group_id      = module.network.rds_security_group_id
  engine_version             = var.db_engine_version
  instance_class             = var.db_instance_class
  db_name                    = var.db_name
  db_username                = var.db_username
  multi_az                   = false
  backup_retention_period    = 1
  skip_final_snapshot        = true
  deletion_protection        = false
  secret_recovery_window_days = 0
}

module "compute" {
  source = "../modules/compute"

  project_name          = var.project_name
  environment           = var.environment
  aws_region            = var.aws_region
  public_subnet_id      = module.network.public_subnet_ids[0]
  ec2_security_group_id = module.network.ec2_security_group_id
  instance_type         = var.ec2_instance_type
  key_name              = var.ec2_key_name
  ecr_repository_url    = module.ecr.repository_url
  image_tag             = var.image_tag
  app_port              = var.app_port
  app_timezone          = var.app_timezone
  db_secret_arn         = module.rds.db_secret_arn
}

module "github_oidc" {
  source = "../modules/github-oidc"

  project_name         = var.project_name
  environment          = var.environment
  aws_region           = var.aws_region
  github_owner         = var.github_owner
  github_repo_name     = var.github_repo_name
  github_branch        = var.github_branch
  create_oidc_provider = var.create_github_oidc_provider
  ecr_repository_arn   = module.ecr.repository_arn
  ec2_instance_arn     = module.compute.instance_arn
  ec2_instance_id      = module.compute.instance_id
}
