"""Take real browser screenshots (Chrome via Selenium) of Jenkins/GitHub/app/Mailpit pages.

Usage: python browser_shots.py <out_dir> name=url[@WxH][#css-to-wait] ...
Jenkins pages (localhost:8080, through the SSH tunnel) are opened after a real
login with the admin account; the password is read from .local-secrets and is
never displayed.
"""
import pathlib
import sys
import time

from selenium import webdriver
from selenium.webdriver.common.by import By

ROOT = pathlib.Path(__file__).resolve().parents[1]
out = pathlib.Path(sys.argv[1])
out.mkdir(parents=True, exist_ok=True)

opts = webdriver.ChromeOptions()
opts.add_argument("--headless=new")
opts.add_argument("--window-size=1400,1000")
opts.add_argument("--hide-scrollbars")
d = webdriver.Chrome(options=opts)

logged_in = False
for spec in sys.argv[2:]:
    name, url = spec.split("=", 1)
    size = None
    if "@" in url:
        url, size = url.rsplit("@", 1)
    if "localhost:8080" in url and not logged_in:
        d.get("http://localhost:8080/login")
        pw = (ROOT / ".local-secrets" / "jenkins_admin_password").read_text().strip()
        d.find_element(By.NAME, "j_username").send_keys("admin")
        d.find_element(By.NAME, "j_password").send_keys(pw)
        d.find_element(By.NAME, "Submit").click()
        time.sleep(2)
        logged_in = True
    w, h = (1400, 1000)
    if size:
        w, h = map(int, size.split("x"))
    d.set_window_size(w, h)
    d.get(url)
    time.sleep(4)
    d.save_screenshot(str(out / f"{name}.png"))
    print("saved", name, d.title)
d.quit()
