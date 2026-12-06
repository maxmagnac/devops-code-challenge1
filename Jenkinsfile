pipeline {
    agent any

    environment {
        AWS_REGION        = 'us-east-2'
        AWS_ACCOUNT_ID    = '693142839621'
        ECR_REGISTRY      = '693142839621.dkr.ecr.us-east-2.amazonaws.com'
        BACKEND_REPO      = 'backend-app'
        FRONTEND_REPO     = 'frontend-app'
        ECS_CLUSTER       = 'devops-challenge1-cluster'
        BACKEND_SERVICE   = 'devops-challenge1-backend-service'
        FRONTEND_SERVICE  = 'devops-challenge1-frontend-service'
        BACKEND_TASK_FAM  = 'devops-challenge1-backend'
        FRONTEND_TASK_FAM = 'devops-challenge1-frontend'
        IMAGE_TAG         = "${BUILD_NUMBER}"
    }

    stages {
        stage('Checkout code') {
            steps {
                checkout scm
                sh 'git rev-parse --short HEAD'
            }
        }

        stage('Build Docker images') {
            steps {
                sh '''
                    docker build -t ${ECR_REGISTRY}/${BACKEND_REPO}:${IMAGE_TAG} -t ${ECR_REGISTRY}/${BACKEND_REPO}:latest ./backend
                    docker build -t ${ECR_REGISTRY}/${FRONTEND_REPO}:${IMAGE_TAG} -t ${ECR_REGISTRY}/${FRONTEND_REPO}:latest ./frontend
                '''
            }
        }

        stage('Push images to ECR') {
            steps {
                withCredentials([
                    string(credentialsId: 'AWS_ACCESS_KEY_ID', variable: 'AWS_ACCESS_KEY_ID'),
                    string(credentialsId: 'AWS_SECRET_ACCESS_KEY', variable: 'AWS_SECRET_ACCESS_KEY')
                ]) {
                    sh '''
                        aws ecr get-login-password --region ${AWS_REGION} | docker login --username AWS --password-stdin ${ECR_REGISTRY}
                        docker push ${ECR_REGISTRY}/${BACKEND_REPO}:${IMAGE_TAG}
                        docker push ${ECR_REGISTRY}/${BACKEND_REPO}:latest
                        docker push ${ECR_REGISTRY}/${FRONTEND_REPO}:${IMAGE_TAG}
                        docker push ${ECR_REGISTRY}/${FRONTEND_REPO}:latest
                    '''
                }
            }
        }

        stage('Register new ECS task definitions') {
            steps {
                withCredentials([
                    string(credentialsId: 'AWS_ACCESS_KEY_ID', variable: 'AWS_ACCESS_KEY_ID'),
                    string(credentialsId: 'AWS_SECRET_ACCESS_KEY', variable: 'AWS_SECRET_ACCESS_KEY')
                ]) {
                    sh '''
                        aws ecs describe-task-definition --task-definition ${BACKEND_TASK_FAM} --region ${AWS_REGION} --query 'taskDefinition' > backend-td.json
                        python3 -c "
import json
with open('backend-td.json') as f:
    td = json.load(f)
for k in ['taskDefinitionArn', 'revision', 'status', 'requiresAttributes', 'compatibilities', 'registeredAt', 'registeredBy']:
    td.pop(k, None)
td['containerDefinitions'][0]['image'] = '${ECR_REGISTRY}/${BACKEND_REPO}:${IMAGE_TAG}'
with open('backend-td-new.json', 'w') as f:
    json.dump(td, f)
"
                        BACKEND_TD_ARN=$(aws ecs register-task-definition --cli-input-json file://backend-td-new.json --region ${AWS_REGION} --query 'taskDefinition.taskDefinitionArn' --output text)
                        echo "Registered Backend Task Definition: ${BACKEND_TD_ARN}"

                        aws ecs describe-task-definition --task-definition ${FRONTEND_TASK_FAM} --region ${AWS_REGION} --query 'taskDefinition' > frontend-td.json
                        python3 -c "
import json
with open('frontend-td.json') as f:
    td = json.load(f)
for k in ['taskDefinitionArn', 'revision', 'status', 'requiresAttributes', 'compatibilities', 'registeredAt', 'registeredBy']:
    td.pop(k, None)
td['containerDefinitions'][0]['image'] = '${ECR_REGISTRY}/${FRONTEND_REPO}:${IMAGE_TAG}'
with open('frontend-td-new.json', 'w') as f:
    json.dump(td, f)
"
                        FRONTEND_TD_ARN=$(aws ecs register-task-definition --cli-input-json file://frontend-td-new.json --region ${AWS_REGION} --query 'taskDefinition.taskDefinitionArn' --output text)
                        echo "Registered Frontend Task Definition: ${FRONTEND_TD_ARN}"
                    '''
                }
            }
        }

        stage('Update ECS services') {
            steps {
                withCredentials([
                    string(credentialsId: 'AWS_ACCESS_KEY_ID', variable: 'AWS_ACCESS_KEY_ID'),
                    string(credentialsId: 'AWS_SECRET_ACCESS_KEY', variable: 'AWS_SECRET_ACCESS_KEY')
                ]) {
                    sh '''
                        aws ecs update-service \
                            --cluster ${ECS_CLUSTER} \
                            --service ${BACKEND_SERVICE} \
                            --task-definition ${BACKEND_TASK_FAM} \
                            --force-new-deployment \
                            --region ${AWS_REGION} \
                            --no-cli-pager

                        aws ecs update-service \
                            --cluster ${ECS_CLUSTER} \
                            --service ${FRONTEND_SERVICE} \
                            --task-definition ${FRONTEND_TASK_FAM} \
                            --force-new-deployment \
                            --region ${AWS_REGION} \
                            --no-cli-pager

                        aws ecs wait services-stable \
                            --cluster ${ECS_CLUSTER} \
                            --services ${BACKEND_SERVICE} ${FRONTEND_SERVICE} \
                            --region ${AWS_REGION}
                    '''
                }
            }
        }
    }

    post {
        always {
            sh 'rm -f backend-td.json backend-td-new.json frontend-td.json frontend-td-new.json'
        }
    }
}
