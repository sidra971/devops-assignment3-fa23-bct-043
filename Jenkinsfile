// DevOps Assignment 03 - Jenkins Declarative CI/CD Pipeline
// Syeda Sidra Abbas (FA23-BCT-043) - Student Records System (Flask + MySQL)
// Runs on Jenkins installed on AWS EC2; triggered by a GitHub push webhook.

pipeline {
    agent any

    triggers {
        githubPush()                       // GitHub webhook -> /github-webhook/
    }

    options {
        disableConcurrentBuilds()
        buildDiscarder(logRotator(numToKeepStr: '20'))
        timeout(time: 30, unit: 'MINUTES')
    }

    environment {
        APP_IMAGE      = 'a3-student-app'
        SELENIUM_IMAGE = 'a3-selenium'
        NETWORK        = 'a3-net'
        DB_CONTAINER   = 'a3-mysql'
        WEB_CONTAINER  = 'a3-web'
        DB_VOLUME      = 'a3-mysql-data'
        APP_PORT       = '5000'
        DB_NAME        = 'studentdb'
        REPORT_DIR     = 'reports'
    }

    stages {

        stage('Checkout') {
            steps {
                checkout scm               // source code fetched from GitHub
                sh 'git log -1 --pretty=format:"Commit %h by %an: %s%n"'
                sh 'rm -rf ${REPORT_DIR} && mkdir -p ${REPORT_DIR}'
            }
        }

        stage('1. Code Linting') {
            steps {
                sh '''
                    docker run --rm --user $(id -u):$(id -g) -e HOME=/tmp \
                        -v "$WORKSPACE":/src -w /src python:3.12-slim sh -c '
                        pip install --quiet --user --no-warn-script-location flake8 &&
                        echo "== flake8 $(python -m flake8 --version | head -1)" &&
                        echo "== Pass 1: syntax errors / undefined names (blocking)" &&
                        python -m flake8 app selenium-tests --count --select=E9,F63,F7,F82 --show-source --statistics &&
                        echo "== Pass 2: full PEP 8 / pyflakes check (report)" &&
                        python -m flake8 app selenium-tests --count --statistics --exit-zero \
                            --tee --output-file=reports/flake8-report.txt'
                '''
            }
        }

        stage('2. Code Build') {
            steps {
                sh '''
                    set -o pipefail
                    docker run --rm --user $(id -u):$(id -g) -e HOME=/tmp \
                        -v "$WORKSPACE":/src -w /src python:3.12-slim sh -c '
                        python -m venv /tmp/venv &&
                        /tmp/venv/bin/pip install --quiet -r app/requirements.txt &&
                        /tmp/venv/bin/pip check &&
                        /tmp/venv/bin/python -m compileall -q app &&
                        cd app && /tmp/venv/bin/python -c "
import app
print(\\"Build check: Flask app imported OK\\")
print(\\"Routes:\\", sorted(r.rule for r in app.app.url_map.iter_rules()))
"' 2>&1 | tee ${REPORT_DIR}/build-log.txt
                    docker build -t ${APP_IMAGE}:${BUILD_NUMBER} -t ${APP_IMAGE}:latest app
                    docker images ${APP_IMAGE}
                '''
            }
        }

        stage('3. Containerized Deployment') {
            steps {
                withCredentials([
                    usernamePassword(credentialsId: 'a3-mysql-app', usernameVariable: 'DB_USER', passwordVariable: 'DB_PASSWORD'),
                    string(credentialsId: 'a3-mysql-root', variable: 'MYSQL_ROOT_PASSWORD')
                ]) {
                    sh '''
                        # Dedicated network and volume (only a3-* resources are touched)
                        docker network inspect ${NETWORK} >/dev/null 2>&1 || docker network create ${NETWORK}
                        docker volume inspect ${DB_VOLUME} >/dev/null 2>&1 || docker volume create ${DB_VOLUME}

                        # MySQL container: reused across builds so stored data is kept
                        if [ "$(docker inspect -f '{{.State.Running}}' ${DB_CONTAINER} 2>/dev/null)" != "true" ]; then
                            docker rm -f ${DB_CONTAINER} 2>/dev/null || true
                            docker run -d --name ${DB_CONTAINER} --network ${NETWORK} \
                                --restart unless-stopped --memory 400m \
                                -v ${DB_VOLUME}:/var/lib/mysql \
                                -e MYSQL_ROOT_PASSWORD -e MYSQL_DATABASE=${DB_NAME} \
                                -e MYSQL_USER=${DB_USER} -e MYSQL_PASSWORD=${DB_PASSWORD} \
                                mysql:8.0 --performance-schema=OFF --innodb-buffer-pool-size=32M
                        fi
                        for i in $(seq 1 60); do
                            docker exec ${DB_CONTAINER} sh -c 'mysqladmin ping -h 127.0.0.1 -uroot -p"$MYSQL_ROOT_PASSWORD" --silent' 2>/dev/null && break
                            sleep 3
                        done

                        # Web container: replaced on every build with the new image
                        docker rm -f ${WEB_CONTAINER} 2>/dev/null || true
                        docker run -d --name ${WEB_CONTAINER} --network ${NETWORK} \
                            --restart unless-stopped -p 127.0.0.1:${APP_PORT}:5000 \
                            -e DB_HOST=${DB_CONTAINER} -e DB_NAME=${DB_NAME} -e DB_USER -e DB_PASSWORD \
                            ${APP_IMAGE}:latest
                        for i in $(seq 1 30); do
                            curl -fs http://localhost:${APP_PORT}/health && break
                            sleep 2
                        done
                        echo

                        # Verify data is stored in and read back from MySQL
                        curl -fs -o /dev/null -X POST -d "name=CI Deploy Check" \
                            -d "registration=CI-DEPLOY-${BUILD_NUMBER}" http://localhost:${APP_PORT}/add
                        curl -fs http://localhost:${APP_PORT}/ | grep -q "CI-DEPLOY-${BUILD_NUMBER}"
                        docker exec ${DB_CONTAINER} sh -c 'mysql -u"$MYSQL_USER" -p"$MYSQL_PASSWORD" ${MYSQL_DATABASE} \
                            -e "SELECT id, name, registration, created_at FROM students ORDER BY id DESC LIMIT 5;"' 2>/dev/null \
                            | tee ${REPORT_DIR}/db-check.txt
                        docker ps --filter name=a3- --format 'table {{.Names}}\\t{{.Image}}\\t{{.Status}}\\t{{.Ports}}'

                        # Keep only the latest few build-tagged app images (own images only)
                        docker images ${APP_IMAGE} --format '{{.Tag}}' | grep -E '^[0-9]+$' | sort -n | head -n -3 \
                            | xargs -r -I{} docker rmi ${APP_IMAGE}:{} >/dev/null 2>&1 || true
                    '''
                }
            }
        }

        stage('4. Containerized Selenium Testing') {
            steps {
                sh '''
                    docker build -t ${SELENIUM_IMAGE}:latest selenium-tests
                    docker run --rm --name a3-selenium-${BUILD_NUMBER} --network ${NETWORK} \
                        --shm-size=256m --user $(id -u):$(id -g) \
                        -e BASE_URL=http://${WEB_CONTAINER}:5000 -e BUILD_NUMBER \
                        -v "$WORKSPACE/${REPORT_DIR}":/tests/reports \
                        ${SELENIUM_IMAGE}:latest
                '''
            }
        }
    }

    post {
        always {
            script {
                // If the pipeline failed before Selenium ran, record that in JUnit format.
                if (!fileExists("${env.REPORT_DIR}/report.xml")) {
                    sh 'mkdir -p ${REPORT_DIR}'
                    writeFile file: "${env.REPORT_DIR}/report.xml", text: """<?xml version="1.0" encoding="utf-8"?>
<testsuites>
  <testsuite name="selenium-student-records" tests="1" failures="0" errors="0" skipped="1">
    <testcase classname="selenium.NotExecuted" name="selenium_tests_not_executed">
      <skipped message="Selenium tests were not executed because the pipeline failed in an earlier stage (build #${env.BUILD_NUMBER})."/>
    </testcase>
  </testsuite>
</testsuites>
"""
                }
            }
            junit testResults: "${env.REPORT_DIR}/report.xml", allowEmptyResults: false
            archiveArtifacts artifacts: "${env.REPORT_DIR}/**", fingerprint: true, allowEmptyArchive: false

            emailext(
                to: "${env.NOTIFY_TO}",
                subject: "Jenkins A3: ${env.JOB_NAME} #${env.BUILD_NUMBER} - ${currentBuild.currentResult}",
                mimeType: 'text/html',
                attachmentsPattern: "${env.REPORT_DIR}/report.xml",
                body: """
                    <h3>DevOps Assignment 03 - CI/CD Pipeline Result</h3>
                    <table border="1" cellpadding="6" style="border-collapse:collapse">
                      <tr><td><b>Job</b></td><td>${env.JOB_NAME}</td></tr>
                      <tr><td><b>Build number</b></td><td>#${env.BUILD_NUMBER}</td></tr>
                      <tr><td><b>Status</b></td><td>${currentBuild.currentResult}</td></tr>
                      <tr><td><b>Build URL</b></td><td><a href="${env.BUILD_URL}">${env.BUILD_URL}</a></td></tr>
                      <tr><td><b>Duration</b></td><td>${currentBuild.durationString}</td></tr>
                    </table>
                    <p>The Selenium JUnit XML test report is attached as <b>report.xml</b>.</p>
                """
            )
        }
        success {
            echo 'Pipeline completed successfully: app deployed and Selenium tests passed.'
        }
        failure {
            echo 'Pipeline FAILED - see stage logs; notification e-mail sent with report.xml.'
        }
    }
}
