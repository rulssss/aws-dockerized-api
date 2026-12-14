# Upload the Docker Image to ECR and Deploy It to ECS

Run these commands from the repository root.

## 1. Authenticate Docker with ECR

```bash
AWS_REGION=sa-east-1
AWS_ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text)

aws ecr get-login-password --region "$AWS_REGION" |
  docker login \
    --username AWS \
    --password-stdin \
    "$AWS_ACCOUNT_ID.dkr.ecr.$AWS_REGION.amazonaws.com"
```

## 2. Build the Image

The ECS task is configured for `X86_64`, so the image must be built for `linux/amd64`.

```bash
docker build --platform linux/amd64 -t dockerized-api:v1 .
```

## 3. Tag the Image for ECR

```bash
ECR_URI="$AWS_ACCOUNT_ID.dkr.ecr.$AWS_REGION.amazonaws.com/rulss-dockerized-api-dev/prod" # change it depending the env

docker tag dockerized-api:v1 "$ECR_URI:v1"
```

## 3.5. Confirm That the Image Exists

```bash
docker images "$ECR_URI"
```

You should see an image with the `v1` tag.

## 4. Push the Image to ECR

```bash
docker push "$ECR_URI:v1"
```

## 5. Update the ECS Service

This command forces ECS to launch a new task with the uploaded image:

```bash
aws ecs update-service \
  --cluster rulss-cluster-dev \
  --service rulss-dockerized-api \
  --desired-count 1 \
  --force-new-deployment \
  --region sa-east-1
```

## 5.5. Wait for the Deployment to Finish

```bash
aws ecs wait services-stable \
  --cluster rulss-cluster-dev \
  --services rulss-dockerized-api \
  --region sa-east-1
```

When this command finishes without errors, ECS has a stable service and the new task is running.