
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
