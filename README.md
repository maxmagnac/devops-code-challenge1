# DevOps Code Challenge 1 — Full-Stack AWS ECS Fargate & Jenkins CI/CD

Automated end-to-end deployment of a React frontend (`frontend-app`) and Express backend (`backend-app`) on **AWS ECS Fargate** in `us-east-2`, provisioned with **Terraform** and deployed via a 5-stage **Jenkins** CI/CD pipeline.

---

## Public Endpoints & AWS Architecture (`us-east-2`)

* **Live Application (ALB DNS):** `http://devops-challenge1-alb-1111223980.us-east-2.elb.amazonaws.com`
* **Jenkins Master Portal:** `http://3.133.123.121:8080`
* **ECS Cluster:** `devops-challenge1-cluster` (Fargate launch type)
* **ECS Services:**
  * `devops-challenge1-frontend-service` (Task Definition: `devops-challenge1-frontend`)
  * `devops-challenge1-backend-service` (Task Definition: `devops-challenge1-backend`)
* **ECR Repositories:** `frontend-app`, `backend-app` (`693142839621.dkr.ecr.us-east-2.amazonaws.com`)

---

## 1. Local Setup & Container Validation

1. **Run Backend Locally:**
   ```bash
   cd backend
   npm ci
   npm start
   ```

2. **Run Frontend Locally:**
   ```bash
   cd frontend
   npm ci
   npm start
   ```

3. **Build & Test Containers:**
   ```bash
   docker build -t backend-app ./backend
   docker build -t frontend-app ./frontend
   ```

---

## 2. Infrastructure Provisioning (Terraform)

Navigate to the `terraform` directory and provision the VPC, public/private subnets, NAT Gateway, Security Groups, Application Load Balancer, ECR repositories, ECS Fargate cluster/services, Auto Scaling policies, and Jenkins EC2 instance:

```bash
cd terraform
terraform init
terraform plan
terraform apply -auto-approve
```

---

## 3. Jenkins CI/CD Pipeline Setup

1. **Server Setup (`3.133.123.121`):** Installed Java 21, Docker Engine, AWS CLI v2, and `jenkins.service` on Ubuntu EC2.
2. **Global Credentials:**
   * `github-pat` — GitHub username and Personal Access Token (`repo` scope) for private repository checkout.
   * `AWS_ACCESS_KEY_ID` & `AWS_SECRET_ACCESS_KEY` — IAM credentials (`W5D1-terraform-admin`) for ECR pushes and ECS updates.
3. **Pipeline Job (`devops-challenge1-pipeline`):** Configured as **Pipeline script from SCM** targeting `https://github.com/maxmagnac/devops-code-challenge1.git` (`*/main`, script path `Jenkinsfile`).
4. **5-Stage `Jenkinsfile` Workflow:**
   1. **Checkout code** — Pulls latest commit from `main`.
   2. **Build Docker images** — Builds `backend-app` and `frontend-app` tagged with `${BUILD_NUMBER}` and `latest`.
   3. **Push images to ECR** — Authenticates via `aws ecr get-login-password` and pushes images to `us-east-2` ECR.
   4. **Register new ECS task definitions** — Clones active task definitions, updates container image URIs, and registers new revisions.
   5. **Update ECS services** — Forces rolling Fargate deployments and waits for service stability (`aws ecs wait services-stable`).

---

## 4. Load Testing & Auto Scaling Results

* **Tool:** `siege`
* **Command Executed:**
  ```bash
  siege -c 250 -t 2M [http://devops-challenge1-alb-1111223980.us-east-2.elb.amazonaws.com/](http://devops-challenge1-alb-1111223980.us-east-2.elb.amazonaws.com/)
  ```
* **Observed Behavior:**
  * Sustained 250 concurrent users for 2 minutes against the frontend ALB endpoint.
  * Frontend ECS service CPU utilization spiked under load, triggering Target Tracking Auto Scaling to launch additional Fargate tasks and maintain `200 OK` availability, followed by scale-in once traffic subsided.
  * Scaling screenshots and `siege` summary logs are stored in `final/artifacts/`.

---

## 5. Endpoint Verification

```bash
curl -i [http://devops-challenge1-alb-1111223980.us-east-2.elb.amazonaws.com](http://devops-challenge1-alb-1111223980.us-east-2.elb.amazonaws.com)
```
