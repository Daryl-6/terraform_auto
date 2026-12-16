resource "aws_launch_template" "app" {
  count = var.enable_phase3 ? 1 : 0

  name_prefix   = "${var.project_name}-lt-"
  image_id      = data.aws_ami.ubuntu.id
  instance_type = var.instance_type
  key_name      = var.key_name

  vpc_security_group_ids = [aws_security_group.app[0].id]

  iam_instance_profile {
    name = local.app_instance_profile_name
  }

  metadata_options {
    http_endpoint = "enabled"
    http_tokens   = "optional"
  }

  user_data = base64encode(templatefile("${path.module}/scripts/user_data_phase2.sh.tftpl", {
    app_port = var.app_port
  }))

  tag_specifications {
    resource_type = "instance"
    tags = {
      Name = "${var.project_name}-asg-app"
    }
  }

  depends_on = [
    aws_db_instance.mysql,
    aws_secretsmanager_secret_version.db
  ]
}

resource "aws_autoscaling_group" "app" {
  count = var.enable_phase3 ? 1 : 0

  name_prefix               = "${var.project_name}-asg-"
  vpc_zone_identifier       = local.public_subnet_ids
  min_size                  = var.asg_min_size
  max_size                  = var.asg_max_size
  desired_capacity          = var.asg_desired_capacity
  health_check_type         = "ELB"
  health_check_grace_period = 300
  target_group_arns         = [aws_lb_target_group.app[0].arn]

  launch_template {
    id      = aws_launch_template.app[0].id
    version = "$Latest"
  }

  instance_refresh {
    strategy = "Rolling"
  }

  tag {
    key                 = "Name"
    value               = "${var.project_name}-asg-app"
    propagate_at_launch = true
  }
}

resource "aws_autoscaling_policy" "cpu_target" {
  count = var.enable_phase3 ? 1 : 0

  name                   = "${var.project_name}-cpu-scaling"
  autoscaling_group_name = aws_autoscaling_group.app[0].name
  policy_type            = "TargetTrackingScaling"

  target_tracking_configuration {
    predefined_metric_specification {
      predefined_metric_type = "ASGAverageCPUUtilization"
    }
    target_value = var.asg_cpu_target_value
  }
}
