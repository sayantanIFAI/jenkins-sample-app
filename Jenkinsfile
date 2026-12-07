pipeline {
    agent any

    triggers {
        pollSCM('H/5 * * * *')
    }

    options {
        disableConcurrentBuilds()
        skipDefaultCheckout()
        timestamps()
        timeout(time: 20, unit: 'MINUTES')
        buildDiscarder(logRotator(numToKeepStr: '20'))
    }

    stages {
        stage('Checkout') {
            steps {
                checkout scm
                script {
                    def sha = sh(script: 'git rev-parse --short HEAD', returnStdout: true).trim()
                    env.IMAGE = "myapp:${env.BUILD_NUMBER}-${sha}"
                }
            }
        }
        stage('Test') {
            steps {
                sh 'docker build --target test .'
            }
        }
        stage('Build image') {
            steps {
                sh 'docker build -t "$IMAGE" .'
            }
        }
        stage('Deploy') {
            steps {
                sh 'sh scripts/deploy.sh "$IMAGE"'
            }
        }
    }

    post {
        success { echo "Deployed ${env.IMAGE}" }
        failure { echo 'Build or deployment failed. Read the console output.' }
    }
}
