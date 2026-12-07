resource "aws_ecr_repository" "api" {
  name                 = "${var.project}-${var.app_name}-${var.environment}"
  image_tag_mutability = "MUTABLE" # with MUTABLE you can upload v1 and another tag v1 and the secondone is going to set deleting the afterone, INMUTABLE you need to upload v1 v2 etc.. tags are not replaceable.
  force_delete         = true      # true is for practicing, in false you can't delete any container with tf destroy.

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

