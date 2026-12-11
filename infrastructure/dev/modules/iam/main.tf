
# Trust policy, only ECS tasks can assume the roles that use it
data "aws_iam_policy_document" "ecs_tasks_assume" {
  statement {
    actions = ["sts:AssumeRole"]

    principals {
      type        = "Service"
      identifiers = ["ecs-tasks.amazonaws.com"]
    }
  }
}

# Empty role and then ECS uses it to pull the image after the policy is attached
resource "aws_iam_role" "execution" {
  name               = "${var.project}-ecs-execution-role-${var.environment}"
  assume_role_policy = data.aws_iam_policy_document.ecs_tasks_assume.json
}

# Attaches the AWS managed policy to the execution role, so ECS can pull the image and write logs 
resource "aws_iam_role_policy_attachment" "execution" {
  role       = aws_iam_role.execution.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AmazonECSTaskExecutionRolePolicy"
}

# Solo lo que usa index.js: PutCommand y ScanCommand
data "aws_iam_policy_document" "dynamodb_access" {
  statement {
    actions   = ["dynamodb:PutItem", "dynamodb:Scan"]
    resources = [var.dynamodb_table_arn]
  }
}

# role used by the app to acces dynamodb(it says who can use the role)
resource "aws_iam_role" "task" {
  name               = "${var.project}-ecs-task-role-${var.environment}"
  assume_role_policy = data.aws_iam_policy_document.ecs_tasks_assume.json
}

# attaches the dynamodb policy to the task role, so the app can save and read tasks
resource "aws_iam_role_policy" "task_dynamodb" {
  name   = "${var.project}-dynamodb-access"
  role   = aws_iam_role.task.id
  policy = data.aws_iam_policy_document.dynamodb_access.json
}


# iam to users

# Existing IAM user used by GitHub Actions (created manually, keys stored in GitHub secrets)
data "aws_iam_user" "github_actions" {
  user_name = var.ci_user_name
}

# Permissions for the CD pipeline on THIS environment's resources
data "aws_iam_policy_document" "ci_deploy" {
  # Login to ECR (cannot be restricted to a repository)
  statement {
    actions   = ["ecr:GetAuthorizationToken"]
    resources = ["*"]
  }

  # Push and pull images in this environment's repository
  statement {
    actions = [
      "ecr:BatchCheckLayerAvailability",
      "ecr:InitiateLayerUpload",
      "ecr:UploadLayerPart",
      "ecr:CompleteLayerUpload",
      "ecr:PutImage",
      "ecr:BatchGetImage",
      "ecr:GetDownloadUrlForLayer",
    ]
    resources = [var.ecr_repository_arn]
  }

  # Read and register task definitions (these actions do not support resource restrictions)
  statement {
    actions   = ["ecs:DescribeTaskDefinition", "ecs:RegisterTaskDefinition"]
    resources = ["*"]
  }

  # Update only this environment's service
  statement {
    actions   = ["ecs:UpdateService", "ecs:DescribeServices"]
    resources = [var.ecs_service_arn]
  }

  # Allow ECS to use this environment's roles in the new task definition
  statement {
    actions   = ["iam:PassRole"]
    resources = [aws_iam_role.execution.arn, aws_iam_role.task.arn]
  }
}

resource "aws_iam_user_policy" "ci_deploy" {
  name   = "${var.project}-ci-deploy-${var.environment}"
  user   = data.aws_iam_user.github_actions.user_name
  policy = data.aws_iam_policy_document.ci_deploy.json
}