# DevOps Assignment 03 – Jenkins CI/CD Pipeline (FA23-BCT-043)

Student Records System (Flask + MySQL) built, deployed and tested by a Jenkins
declarative pipeline running on AWS EC2, triggered automatically by a GitHub webhook.

| Path | Purpose |
|------|---------|
| `app/` | Flask application, templates, `Dockerfile` (application image) |
| `selenium-tests/` | Selenium test cases + `Dockerfile` (test image: Chromium, ChromeDriver, pytest) |
| `Jenkinsfile` | 5-stage pipeline: Linting → Build → Containerized Deployment → Containerized Selenium Testing → Email notification |
| `ec2-setup/` | Scripts used to prepare Jenkins on the EC2 instance (no secrets) |

Pipeline output: `reports/report.xml` (JUnit XML) published with the JUnit plugin,
archived as a build artifact and attached to the notification e-mail.

_Webhook test: first automatic pipeline run triggered by a GitHub push._
