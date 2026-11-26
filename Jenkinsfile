pipeline {
    agent any

    parameters {
        string(name: 'PR_ID', defaultValue: '42', description: 'Pull Request ID for the temporary preview server')
        string(name: 'APP_ENV', defaultValue: 'ephemeral', description: 'Environment name')
    }

    environment {
        AWS_DEFAULT_REGION = 'ap-south-1'
        TF_IN_AUTOMATION   = 'true'
    }

    stages {
        stage('Terraform Init & Plan') {
            steps {
                dir('terraform') {
                    withCredentials([[$class: 'UsernamePasswordMultiBinding', credentialsId: 'aws-creds', usernameVariable: 'AWS_ACCESS_KEY_ID', passwordVariable: 'AWS_SECRET_ACCESS_KEY']]) {
                        sh '''
                            terraform init -input=false
                            terraform plan -input=false -var="pr_id=${params.PR_ID}" -var="app_env=${params.APP_ENV}" -out=tfplan
                        '''
                    }
                }
            }
        }

        stage('Provision Temporary Server') {
            steps {
                dir('terraform') {
                    withCredentials([[$class: 'UsernamePasswordMultiBinding', credentialsId: 'aws-creds', usernameVariable: 'AWS_ACCESS_KEY_ID', passwordVariable: 'AWS_SECRET_ACCESS_KEY']]) {
                        sh '''
                            terraform apply -input=false -auto-approve tfplan
                            rm -f tfplan
                        '''
                    }
                }
            }
        }

        stage('Verify Preview Server') {
            steps {
                dir('terraform') {
                    sh '''
                        PUBLIC_IP=$(terraform output -raw public_ip)
                        echo "Testing preview server at http://${PUBLIC_IP}:8080"

                        for i in $(seq 1 18); do
                            if curl -fsS "http://${PUBLIC_IP}:8080/health" | grep -q '"status":"ok"'; then
                                echo "Health check passed on attempt ${i}"
                                break
                            fi
                            echo "Waiting for user_data and Docker container to start... (${i}/18)"
                            sleep 10
                        done

                        curl -fsS "http://${PUBLIC_IP}:8080/health" | grep -q '"status":"ok"'
                        curl -fsS "http://${PUBLIC_IP}:8080/" | grep -q "PR ID:</strong> ${params.PR_ID}"
                    '''
                }
            }
        }
    }

    post {
        always {
            dir('terraform') {
                withCredentials([[$class: 'UsernamePasswordMultiBinding', credentialsId: 'aws-creds', usernameVariable: 'AWS_ACCESS_KEY_ID', passwordVariable: 'AWS_SECRET_ACCESS_KEY']]) {
                    sh '''
                        terraform destroy -input=false -auto-approve \
                            -var="pr_id=${params.PR_ID}" \
                            -var="app_env=${params.APP_ENV}" || true
                    '''
                }
            }
        }
    }
}
