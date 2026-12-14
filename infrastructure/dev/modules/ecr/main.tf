resource "aws_ecr_repository" "api" {
  name                 = "${var.project}-${var.app_name}-${var.environment}"
  image_tag_mutability = "IMMUTABLE" # Prevents an existing tag from being overwritten.
  force_delete         = true      # Allows Terraform to delete the ECR repository even when it contains images.

  image_scanning_configuration {
    scan_on_push = true # free scanning for img looking for vulnerabilities.
  }
}

resource "aws_ecr_lifecycle_policy" "api" {
  repository = aws_ecr_repository.api.name # what repo is going to be seted this lifecycle.

  policy = jsonencode({
    rules = [{
      rulePriority = 1
      description  = "save just the last 10 images"
      selection = {
        tagStatus   = "any" # any image, whether it has a tag or not
        countType   = "imageCountMoreThan"
        countNumber = 10 # limit
      }
      action = { type = "expire" } #delete

    }]
  })
}

