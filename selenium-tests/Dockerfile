# Selenium test image: Python + Chromium + ChromeDriver + test scripts
# (same Chromium/Debian approach as the earlier cicd-lab Selenium image)
FROM python:3.12-slim

RUN apt-get update && \
    apt-get install -y --no-install-recommends chromium chromium-driver && \
    rm -rf /var/lib/apt/lists/*

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    HOME=/tmp

WORKDIR /tests

COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

COPY test_student_records.py .

# JUnit XML report is written to /tests/reports (bind-mounted from the Jenkins workspace)
CMD ["pytest", "-v", "--junitxml=/tests/reports/report.xml", "-o", "junit_suite_name=selenium-student-records", "test_student_records.py"]
