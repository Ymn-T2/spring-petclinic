
pipeline {
    agent any

    options {
        skipDefaultCheckout(true)
    }

    tools {
        terraform 'terraform'
        ansible 'ansible'
        maven 'Maven-3.8.7'
    }

    environment {
        AWS_ACCESS_KEY_ID = credentials('AWS_KEY')
        AWS_SECRET_ACCESS_KEY = credentials('AWS_SECRET')
        SSH_PRIVATE_KEY_PATH = '/var/lib/jenkins/.ssh/mujahed.pem'
    }

    stages {

        stage('Checkout Repository') {
            steps {
                git branch: 'main',
                    url: 'https://github.com/Ymn-T2/spring-petclinic.git'
            }
        }

        stage('Setup Terraform') {
            steps {
                sh '''
                    terraform init
                    terraform apply -auto-approve
                '''
            }
        }

        stage('Generate Inventory') {
            steps {
                sh """
                    echo "[tomcat_server]" > inventory
                    echo "\$(terraform output -raw tomcat_server_ip) ansible_user=ubuntu ansible_ssh_private_key_file=${SSH_PRIVATE_KEY_PATH} ansible_ssh_common_args='-o StrictHostKeyChecking=no'" >> inventory

                    echo "" >> inventory
                    echo "[mysql_server]" >> inventory
                    echo "\$(terraform output -raw mysql_server_ip) ansible_user=ubuntu ansible_ssh_private_key_file=${SSH_PRIVATE_KEY_PATH} ansible_ssh_common_args='-o StrictHostKeyChecking=no'" >> inventory

                    echo "" >> inventory
                    echo "[maven_server]" >> inventory
                    echo "\$(terraform output -raw maven_server_ip) ansible_user=ubuntu ansible_ssh_private_key_file=${SSH_PRIVATE_KEY_PATH} ansible_ssh_common_args='-o StrictHostKeyChecking=no'" >> inventory

                    cat inventory
                """
            }
        }

        stage('Verify Ansible Connectivity') {
            steps {
                script {
                    def tomcatServerIp = sh(
                        script: "terraform output -raw tomcat_server_ip",
                        returnStdout: true
                    ).trim()

                    def mysqlServerIp = sh(
                        script: "terraform output -raw mysql_server_ip",
                        returnStdout: true
                    ).trim()

                    def mavenServerIp = sh(
                        script: "terraform output -raw maven_server_ip",
                        returnStdout: true
                    ).trim()

                    def servers = [
                        "tomcat_server": tomcatServerIp,
                        "mysql_server": mysqlServerIp,
                        "maven_server": mavenServerIp
                    ]

                    def sshUser = "ubuntu"
                    def sshPrivateKey = SSH_PRIVATE_KEY_PATH

                    def retries = 0
                    def maxRetries = 30
                    def waitTime = 10

                    def reachableServers = [:]

                    servers.each { serverName, ip ->
                        reachableServers[serverName] = false
                    }

                    while (reachableServers.containsValue(false) &&
                           retries < maxRetries) {

                        servers.each { serverName, ip ->

                            if (!reachableServers[serverName]) {

                                def result = sh(
                                    script: """
                                        ssh -o BatchMode=yes \
                                        -o StrictHostKeyChecking=no \
                                        -i ${sshPrivateKey} \
                                        ${sshUser}@${ip} 'echo SSH connected'
                                    """,
                                    returnStatus: true
                                )

                                if (result == 0) {
                                    echo "${serverName} (${ip}) is reachable."
                                    reachableServers[serverName] = true
                                } else {
                                    echo "${serverName} (${ip}) is not reachable yet."
                                }
                            }
                        }

                        if (reachableServers.containsValue(false)) {
                            retries++
                            echo "Attempt ${retries}/${maxRetries}. Waiting..."
                            sleep(waitTime)
                        }
                    }

                    if (reachableServers.containsValue(false)) {
                        error "Some EC2 instances are not reachable via SSH."
                    }

                    echo "All servers are reachable. Running Ansible Ping."

                    sh 'ansible -i inventory all -m ping'
                }
            }
        }

        stage('Run Ansible Setup') {
            steps {
                sh '''
                    ansible-playbook -i inventory setup.yml
                '''
            }
        }

        stage('Build WAR File with Maven') {
            steps {
                sh '''
                    which mvn
                    mvn --version
                    mvn clean package
                '''
            }
        }

        stage('Copy WAR File to Artifact Server') {
            steps {
                script {
                    def artifactServerIp = sh(
                        script: "terraform output -raw maven_server_ip",
                        returnStdout: true
                    ).trim()

                    sh """
                        scp -i ${SSH_PRIVATE_KEY_PATH} \
                        -o StrictHostKeyChecking=no \
                        target/*.war \
                        ubuntu@${artifactServerIp}:/home/ubuntu/app.war
                    """
                }
            }
        }

        stage('Deploy WAR to Tomcat via Ansible') {
            steps {
                sh '''
                    ansible-playbook -i inventory deploy.yml
                '''
            }
        }
    }

    post {
        failure {
            echo "Build or deployment failed."
        }

        success {
            echo "Application deployed successfully."
        }
    }
}
