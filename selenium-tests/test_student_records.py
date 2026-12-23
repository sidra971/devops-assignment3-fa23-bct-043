"""
Selenium functional tests - Student Records System (DevOps Assignment 03)
Syeda Sidra Abbas (FA23-BCT-043)

Runs headless Chromium inside the a3-selenium Docker container against the
deployed web container (BASE_URL, default http://a3-web:5000) and produces a
JUnit XML report via pytest --junitxml=reports/report.xml.
"""
import os
import time
import uuid

import pytest
from selenium import webdriver
from selenium.webdriver.chrome.options import Options
from selenium.webdriver.chrome.service import Service
from selenium.webdriver.common.by import By
from selenium.webdriver.support import expected_conditions as EC
from selenium.webdriver.support.ui import WebDriverWait

BASE_URL = os.getenv("BASE_URL", "http://a3-web:5000")
RUN_ID = os.getenv("BUILD_NUMBER", "local") + "-" + uuid.uuid4().hex[:6]


@pytest.fixture
def driver():
    options = Options()
    options.binary_location = "/usr/bin/chromium"
    for arg in ("--headless=new", "--no-sandbox", "--disable-dev-shm-usage",
                "--disable-gpu", "--window-size=1280,900"):
        options.add_argument(arg)
    drv = webdriver.Chrome(service=Service("/usr/bin/chromedriver"), options=options)
    drv.implicitly_wait(5)
    yield drv
    drv.quit()


def open_home(driver):
    driver.get(BASE_URL + "/")
    WebDriverWait(driver, 15).until(EC.presence_of_element_located((By.ID, "students")))


def add_student(driver, name, registration):
    open_home(driver)
    driver.find_element(By.ID, "name").send_keys(name)
    driver.find_element(By.ID, "registration").send_keys(registration)
    driver.find_element(By.ID, "add-btn").click()
    WebDriverWait(driver, 15).until(EC.presence_of_element_located((By.ID, "students")))


def rows_with_registration(driver, registration):
    return driver.find_elements(By.CSS_SELECTOR, f'#students tr[data-reg="{registration}"]')


def test_add_student_record_appears(driver):
    """Test 1: add a student record and verify it is displayed (read back from MySQL)."""
    reg = f"SEL-ADD-{RUN_ID}"
    add_student(driver, "Selenium Add Test", reg)
    rows = rows_with_registration(driver, reg)
    assert len(rows) == 1, f"record {reg} not found after adding"
    assert "Selenium Add Test" in rows[0].text


def test_delete_student_record_removed(driver):
    """Test 2: add a temporary record, delete it and verify it is removed."""
    reg = f"SEL-DEL-{RUN_ID}"
    add_student(driver, "Selenium Delete Test", reg)
    assert len(rows_with_registration(driver, reg)) == 1, "precondition: record must exist"
    driver.find_element(By.CSS_SELECTOR, f'button.del[data-reg="{reg}"]').click()
    WebDriverWait(driver, 15).until(EC.presence_of_element_located((By.ID, "students")))
    time.sleep(0.5)
    assert len(rows_with_registration(driver, reg)) == 0, f"record {reg} still present after delete"


def test_duplicate_registration_rejected(driver):
    """Test 3: adding the same registration number twice shows a validation error."""
    reg = f"SEL-DUP-{RUN_ID}"
    add_student(driver, "Selenium Duplicate Test", reg)
    add_student(driver, "Selenium Duplicate Test 2", reg)
    error = driver.find_element(By.ID, "error").text
    assert "already exists" in error
    assert len(rows_with_registration(driver, reg)) == 1
