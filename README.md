# 🚀 AWS Dockerized API

A containerized Node.js API running on **AWS ECS Fargate**, with the infrastructure defined in **Terraform**, a **CI/CD pipeline** in GitHub Actions, **two isolated environments** (dev and prod), observability with **CloudWatch + SNS**, and documented **incident simulations**.

---

## 📌 Overview

```text
Users → IGW → ALB (public subnets) → ECS Fargate (private subnets)
                                          │
                                          ├── VPC endpoints → DynamoDB (tasks table)
                                          │                 → S3 (ECR image layers)
                                          │
                                          └── NAT Gateway → IGW → ECR API / CloudWatch Logs
```

* **App:** Node.js (Express) API that stores and lists tasks in DynamoDB
* **Infrastructure as Code:** everything is created with Terraform, nothing by hand in the console
* **Environments:** `dev` and `prod`, each with its own VPC, ALB, ECS cluster, DynamoDB table and Terraform state
* **CI/CD:** pull requests are validated; merges to `main` deploy to dev automatically and to prod after manual approval
* **Observability:** logs, metrics, alarms and email notifications

---

## 🧱 Stack

| Area | Tools |
| --- | --- |
| Application | Node.js 20, Express, AWS SDK v3 |
| Containers | Docker, Amazon ECR |
| Compute | Amazon ECS (Fargate), Application Load Balancer |
| Data | Amazon DynamoDB (on-demand) |
| Networking | VPC, public/private subnets, Internet Gateway, NAT Gateway, VPC Gateway Endpoints |
| Security | IAM (task role + execution role), Security Groups |
| Observability | CloudWatch Logs, Metrics, Alarms, Dashboard, Amazon SNS |
| IaC | Terraform, remote state in S3 |
| CI/CD | GitHub Actions |

---

## 🏗 Architecture

### Dev

![Dev architecture](infrastructure/dev/Diagram.png)

### Prod

![Prod architecture](infrastructure/prod/Diagram.png)

### Request flow

1. A user sends an HTTP request to the ALB (port 80).
2. The ALB forwards it to a healthy ECS task on port 3000 (only the ALB security group is allowed in).
3. The app reads or writes DynamoDB through the **DynamoDB gateway endpoint** (no NAT, no internet).
4. The response goes back through the ALB to the user.

### Outbound traffic from the private subnets

| Destination | Path | Why |
| --- | --- | --- |
| DynamoDB | Gateway endpoint | Free, traffic stays inside AWS |
| S3 (ECR image layers) | Gateway endpoint | Image pulls do not go through the NAT |
| ECR API, CloudWatch Logs | NAT Gateway → IGW | Only path to public AWS endpoints |

---

## 🌍 Environments

Both environments use the same Terraform modules and are fully isolated (separate VPC, resources and state).

| | Dev | Prod |
| --- | --- | --- |
| NAT Gateways | 1 (shared by both AZs) | 1 per AZ (high availability) |
| Private route tables | Both AZs route to the single NAT | Each AZ routes to its own NAT |
| ECR repository | `rulss-dockerized-api-dev` | `rulss-dockerized-api-prod` |
| Deployment | Automatic on merge to `main` | Manual approval in GitHub |

If one Availability Zone fails in prod, the other AZ keeps its own outbound path.

---

## 📁 Project Structure

```text
.
├── app/
│   ├── index.js            # Express API
│   ├── db.js               # DynamoDB client
│   └── package.json
├── infrastructure/
│   ├── bootstrap/          # S3 bucket for the Terraform state (shared, applied once)
│   ├── dev/                # dev environment (root module + modules)
│   └── prod/               # prod environment (root module + modules)
├── docs/
│   └── incidents.md        # incident simulations
├── .github/workflows/
│   ├── ci.yml              # PR validation
│   └── cd.yml              # build, push and deploy
├── Dockerfile
└── README.md
```

### Terraform modules

| Module | Creates |
| --- | --- |
| `vpc` | VPC |
| `subnets` | 2 public + 2 private subnets in 2 AZs |
| `routing` | Internet Gateway, NAT Gateway(s) + EIP(s), public and private route tables |
| `vpc_endpoints` | S3 and DynamoDB gateway endpoints |
| `security_group` | ALB SG (80 from internet) and ECS SG (3000 only from the ALB) |
| `alb` | Application Load Balancer, target group with `/health` check, HTTP listener |
| `ecr` | Container registry with scan on push and lifecycle policy |
| `dynamo_db` | `tasks` table (on-demand) |
| `iam` | Execution role (pull image, write logs) and task role (DynamoDB access) |
| `cloudwatch` | Log group with retention |
| `monitoring` | SNS topic + email subscription, 4 CloudWatch alarms (ALB 5XX, app 5XX, CPU, memory) and dashboard |
| `ecs` | Cluster, task definition and service with deployment circuit breaker |

---

## 🔌 API Endpoints

| Method | Path | Description |
| --- | --- | --- |
| GET | `/health` | Health check used by the ALB |
| GET | `/tasks` | List tasks |
| POST | `/tasks` | Create a task (`{ "title": "..." }`) |

```bash
curl http://<alb-dns>/health
curl -X POST http://<alb-dns>/tasks -H "Content-Type: application/json" -d '{"title":"first task"}'
curl http://<alb-dns>/tasks
```

---

## ▶️ Run Locally

```bash
docker build -t dockerized-api .
docker run -p 3000:3000 \
  -e AWS_REGION=sa-east-1 \
  -e TABLE_NAME=<table-name> \
  -v ~/.aws:/home/node/.aws:ro \
  dockerized-api
```

`/health` works without AWS access. `/tasks` needs AWS credentials with access to the table.

---

## ☁️ Deploy the Infrastructure

### 1. Bootstrap (once)

Creates the S3 bucket that stores the Terraform state for every environment.

```bash
cd infrastructure/bootstrap
terraform init
terraform apply
```

### 2. Environment

First, create an `alert.auto.tfvars` file in the environment folder with the email that receives the alarm notifications:

```hcl
# infrastructure/dev/alert.auto.tfvars   (and the same in infrastructure/prod)
alert_email = "you@example.com"
```

Files ending in `.auto.tfvars` are loaded automatically by Terraform, and they are ignored by `.gitignore`, so the email is never committed. Each environment folder needs its own file.

Then:

```bash
cd infrastructure/dev      # or infrastructure/prod
terraform init
terraform plan
terraform apply
```

Each environment uses its own state key in the same bucket (`dockerized-api/dev/...` and `dockerized-api/prod/...`), so changes in one environment never affect the other.

> After the first `apply`, AWS sends a **subscription confirmation email**. Click the link: until it is confirmed, no alarm notification is delivered.

### 3. First image

The ECS service needs an image in ECR. After the first `apply`, push one manually or let the CD pipeline do it on the next merge to `main`.

---

## 🔄 CI/CD

```text
Pull request → CI ──────────────► checks
Merge to main → CD → build → ECR → deploy dev → approval → deploy prod
```

### CI (`ci.yml`) — on every pull request

* Installs dependencies and runs tests
* Builds the Docker image
* Runs `terraform fmt -check` and `terraform validate` for dev and prod

### CD (`cd.yml`) — on push to `main`

1. Builds the image **once** and tags it with the commit SHA
2. Pushes it to the **dev** ECR repository
3. Takes the current task definition created by Terraform and replaces only the image
4. Deploys to **dev** and waits until the service is stable
5. Waits for **manual approval** (GitHub environment `production`)
6. Copies the **same image** (no rebuild) to the **prod** ECR repository
7. Deploys it to **prod** and waits until the service is stable

Prod always runs exactly the version that was validated in dev, and each environment pulls images only from its own repository.

### GitHub setup (one time)

The workflows need some configuration in the repository before they work.

#### 1. Secrets

**Settings → Secrets and variables → Actions → New repository secret**

| Secret | Value |
| --- | --- |
| `AWS_ACCESS_KEY_ID` | Access key of the IAM user used by GitHub Actions |
| `AWS_SECRET_ACCESS_KEY` | Secret key of that user |

The IAM user needs permissions to:

* Push and pull images in ECR (`ecr:GetAuthorizationToken`, `ecr:BatchCheckLayerAvailability`, `ecr:InitiateLayerUpload`, `ecr:UploadLayerPart`, `ecr:CompleteLayerUpload`, `ecr:PutImage`, `ecr:BatchGetImage`, `ecr:GetDownloadUrlForLayer`)
* Deploy to ECS (`ecs:DescribeTaskDefinition`, `ecs:RegisterTaskDefinition`, `ecs:UpdateService`, `ecs:DescribeServices`)
* Pass the task roles to ECS (`iam:PassRole` on the execution role and task role of each environment)

Without `iam:PassRole`, registering the new task definition fails.

#### 2. Manual approval for production

The `cd.yml` only says `environment: production`. **The approval rule is not in the code: it is configured in GitHub.** If it is not configured, GitHub creates the environment automatically on the first run **without rules**, and prod deploys without waiting for anyone.

Steps:

1. Go to **Settings → Environments**
2. Click **New environment**
3. Name it `production` (exactly as in `cd.yml`) and confirm
4. Enable **Required reviewers** and add the people who can approve (at least yourself)
5. Click **Save protection rules**

The `dev` environment needs no rules (GitHub creates it automatically on the first run).

How it looks when it runs:

1. The `deploy-dev` job finishes
2. The workflow stays in **Waiting** and GitHub sends a notification
3. In the **Actions** tab, open the run and click **Review deployments**
4. Select `production` and click **Approve and deploy** (or **Reject**)
5. Only then does the `deploy-prod` job start

> Required reviewers is free for public repositories. Private repositories on the free plan do not have it.

#### 3. Skipping a run

To push changes without triggering the pipeline (for example, when adding the workflows for the first time), add `[skip ci]` to the commit message:

```bash
git commit -m "add CI/CD workflows [skip ci]"
```

### Terraform and CD working together

Terraform owns the infrastructure and the first task definition. The CD pipeline owns which image is running. The ECS service ignores task definition changes in Terraform (`ignore_changes`), so a `terraform apply` never reverts a deployment.

---

## 🔁 Rollback

* **Automatic:** the ECS deployment circuit breaker stops a failing deployment and rolls back to the last stable version.
* **Manual:** redeploy a previous task definition revision (each revision points to an image tagged with its commit SHA), without rebuilding the image.

---

## 📊 Observability

### Logs

* Container logs sent to CloudWatch Logs with the `awslogs` driver
* Structured JSON logs (method, path, timestamp)
* One log group per environment with limited retention

### Alarms

| Alarm | Metric | Condition |
| --- | --- | --- |
| ALB errors | `HTTPCode_ELB_5XX_Count` (ALB) | > 0 for 2 of 2 minutes |
| Application errors | `HTTPCode_Target_5XX_Count` (ALB) | > 0 for 2 of 2 minutes |
| High CPU | `CPUUtilization` (ECS service) | > 80% for 5 of 5 minutes |
| High memory | `MemoryUtilization` (ECS service) | > 80% for 5 of 5 minutes |

### Notifications

Alarms publish to an **SNS topic** that sends an email when an alarm fires and again when it recovers.

### Where the metrics come from

* ALB metrics (`AWS/ApplicationELB`) are identified by the ALB and target group `arn_suffix`
* ECS metrics (`AWS/ECS`) are identified by the cluster and service names
* CPU and memory per service are available without Container Insights (no extra cost)

### Dashboard

A CloudWatch dashboard shows latency, 5XX errors, request count, CPU and memory.

**Goal:** detect failures in less than 5 minutes.

---

## 🚨 Incident Simulations

Controlled failures to practice detection, troubleshooting, root cause analysis and recovery. Each one is introduced and recovered through Terraform or the CD pipeline:

1. **ECS service unavailable:** no running tasks → the ALB returns 503 (ALB 5XX alarm)
2. **DynamoDB permission failure:** healthy infrastructure, failing application with `AccessDeniedException` (Target 5XX alarm)
3. **High CPU utilization:** performance degradation without an outage (ECS CPU alarm)

How to run each one, expected symptoms and recovery: [docs/incidents.md](docs/incidents.md)

---

## 🔐 Security

* **Private compute:** ECS tasks run in private subnets with no public IP
* **Least-privilege security groups:** the app port only accepts traffic from the ALB
* **Least-privilege IAM:** the task role only allows `dynamodb:PutItem` and `dynamodb:Scan` on its own table
* **Separate roles:** the execution role (ECS) and the task role (application) have different permissions
* **No secrets in code or image:** the app uses the IAM task role, no access keys
* **Image scanning:** ECR scans every image on push
* **Non-root container:** the image runs as the `node` user
* **Protected state:** the Terraform state bucket has versioning, blocked public access and `prevent_destroy`

---

## 💰 Cost Control

* DynamoDB in on-demand mode
* Minimal Fargate tasks (0.25 vCPU / 512 MB)
* Single NAT Gateway in dev
* Free gateway endpoints for S3 and DynamoDB reduce NAT traffic
* ECR lifecycle policy keeps only the latest images
* Short log retention
* `desired_count = 0` stops compute; `terraform destroy` removes everything when not in use

---

## 🐳 Docker Best Practices

* Lightweight base image (`node:20-alpine`)
* Dependencies copied first for layer caching
* `.dockerignore` keeps the image small
* Runs as a non-root user
* No credentials inside the image

---

## 🧭 Project Evolution

This project grew in stages:

1. **Containerization:** Docker image built and pushed manually to ECR
2. **CI/CD on manual infrastructure:** GitHub Actions, staging/prod, rollback, observability and incidents, with resources created in the console ([dockerized-api-cicd](https://github.com/rulssss/dockerized-api-cicd))
3. **Infrastructure as Code:** the whole platform rebuilt with Terraform, private networking and isolated environments (this repository)

---

## 🎯 Learnings

* Difference between the ECS task role and execution role
* Public vs private subnets, NAT Gateway and VPC endpoints
* Designing for high availability across Availability Zones
* Separating environments with isolated state
* Coordinating Terraform and a CD pipeline without conflicts
* Debugging ALB health checks and security groups
* ARM vs AMD64 images
* Incident response using logs, metrics and alarms