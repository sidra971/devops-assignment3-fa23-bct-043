"""
Student Records System - DevOps Assignment 03 (CI/CD with Jenkins)
Syeda Sidra Abbas (FA23-BCT-043)

Flask web application backed by a MySQL database server. Reused from
Assignment 04 (separate copy): the Kubernetes-only memory-load endpoints
were removed and table creation is done lazily so the module can be
imported during the CI build stage without a running database.
"""
import os
import socket
import time

import pymysql
from flask import Flask, jsonify, redirect, render_template, request

app = Flask(__name__)

DB_HOST = os.getenv("DB_HOST", "a3-mysql")
DB_PORT = int(os.getenv("DB_PORT", "3306"))
DB_NAME = os.getenv("DB_NAME", "studentdb")
DB_USER = os.getenv("DB_USER", "appuser")
DB_PASSWORD = os.getenv("DB_PASSWORD", "")

_table_ready = False


def get_connection():
    return pymysql.connect(
        host=DB_HOST,
        port=DB_PORT,
        user=DB_USER,
        password=DB_PASSWORD,
        database=DB_NAME,
        connect_timeout=5,
    )


def init_db(retries=30, delay=3):
    """Create the students table, waiting for MySQL to become ready."""
    global _table_ready
    for attempt in range(1, retries + 1):
        try:
            conn = get_connection()
            with conn:
                with conn.cursor() as cur:
                    cur.execute(
                        "CREATE TABLE IF NOT EXISTS students ("
                        " id INT AUTO_INCREMENT PRIMARY KEY,"
                        " name VARCHAR(100) NOT NULL,"
                        " registration VARCHAR(50) NOT NULL UNIQUE,"
                        " created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP)"
                    )
                conn.commit()
            _table_ready = True
            print("Database ready", flush=True)
            return True
        except pymysql.MySQLError as exc:
            print(f"DB not ready (attempt {attempt}): {exc}", flush=True)
            time.sleep(delay)
    return False


@app.before_request
def ensure_table():
    if not _table_ready and request.endpoint != "health":
        init_db(retries=10, delay=2)


@app.route("/")
def home():
    conn = get_connection()
    with conn:
        with conn.cursor() as cur:
            cur.execute(
                "SELECT id, name, registration, created_at "
                "FROM students ORDER BY id"
            )
            students = cur.fetchall()
    return render_template(
        "index.html",
        students=students,
        pod=socket.gethostname(),
        error=request.args.get("error"),
    )


@app.route("/add", methods=["POST"])
def add_student():
    name = request.form.get("name", "").strip()
    registration = request.form.get("registration", "").strip()
    if not name or not registration:
        return redirect("/?error=Name+and+registration+are+required")
    if len(name) > 100 or len(registration) > 50:
        return redirect("/?error=Input+exceeds+allowed+length")
    conn = get_connection()
    try:
        with conn:
            with conn.cursor() as cur:
                cur.execute(
                    "INSERT INTO students (name, registration) VALUES (%s, %s)",
                    (name, registration),
                )
            conn.commit()
    except pymysql.err.IntegrityError:
        return redirect("/?error=Registration+number+already+exists")
    return redirect("/")


@app.route("/delete/<int:student_id>", methods=["POST"])
def delete_student(student_id):
    conn = get_connection()
    with conn:
        with conn.cursor() as cur:
            cur.execute("DELETE FROM students WHERE id = %s", (student_id,))
        conn.commit()
    return redirect("/")


@app.route("/health")
def health():
    return jsonify(status="ok", host=socket.gethostname())


if __name__ == "__main__":
    app.run(host="0.0.0.0", port=5000)
