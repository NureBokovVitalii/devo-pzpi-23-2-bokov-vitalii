# -*- coding: utf-8 -*-
"""Проходження веб-майстра встановлення OpenCart (headless Chrome, Playwright) зі знімками кожного кроку.
python web_install.py install   — кроки майстра 1–4
python web_install.py after     — вітрина та адмін-панель (після видалення install/)"""
import sys
from pathlib import Path

from playwright.sync_api import sync_playwright

IMG = Path(__file__).resolve().parent / "img"
IMG.mkdir(exist_ok=True)
BASE = "http://localhost:8180/opencart"
PW = "Lv-2026DevOps"
mode = sys.argv[1] if len(sys.argv) > 1 else "install"

with sync_playwright() as p:
    b = p.chromium.launch(channel="chrome", headless=True)
    pg = b.new_page(viewport={"width": 1280, "height": 900})
    if mode == "install":
        pg.goto(f"{BASE}/install/index.php")
        pg.wait_for_load_state("networkidle")
        pg.screenshot(path=IMG / "oc_step1.png", full_page=True)
        pg.click("input[type=submit][value=Continue], button:has-text('Continue')")
        pg.wait_for_load_state("networkidle")
        pg.screenshot(path=IMG / "oc_step2.png", full_page=True)
        pg.click("input[type=submit][value=Continue], button:has-text('Continue')")
        pg.wait_for_load_state("networkidle")
        pg.fill("input[name=db_hostname]", "localhost")
        pg.fill("input[name=db_username]", PW)
        pg.fill("input[name=db_password]", PW)
        pg.fill("input[name=db_database]", "opencart")
        pg.fill("input[name=username]", "admin")
        pg.fill("input[name=password]", PW)
        pg.fill("input[name=email]", "admin@example.com")
        pg.screenshot(path=IMG / "oc_step3.png", full_page=True)
        pg.click("input[type=submit][value=Continue], button:has-text('Continue')")
        pg.wait_for_load_state("networkidle", timeout=180000)
        pg.screenshot(path=IMG / "oc_step4.png", full_page=True)
        print("final url:", pg.url)
        print(pg.inner_text("body")[:1500])
    else:
        pg.goto(f"{BASE}/")
        pg.wait_for_load_state("networkidle")
        pg.wait_for_timeout(2000)
        # слайдер Swiper у headless-режимі ініціалізується лише після події resize
        pg.set_viewport_size({"width": 1300, "height": 900}); pg.wait_for_timeout(1000)
        pg.set_viewport_size({"width": 1280, "height": 900}); pg.wait_for_timeout(3000)
        pg.screenshot(path=IMG / "oc_store.png", full_page=True)
        pg.goto(f"{BASE}/admin/")
        pg.wait_for_load_state("networkidle")
        pg.screenshot(path=IMG / "oc_admin_login.png")
        pg.fill("input[name=username]", "admin")
        pg.fill("input[name=password]", PW)
        pg.click("button[type=submit]")
        pg.wait_for_load_state("networkidle")
        pg.wait_for_timeout(1500)
        pg.screenshot(path=IMG / "oc_admin_security.png")
        pg.click("#modal-security .close")
        pg.wait_for_timeout(1000)
        pg.screenshot(path=IMG / "oc_admin_dashboard.png")
        print("admin url:", pg.url)
        print(pg.inner_text("body")[:800])
    b.close()
