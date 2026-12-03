#!/usr/bin/env python3
"""QuartzWrt App 重构草案 · 评审截图（可复跑）。

用法: python3 design/重构草稿/shot_refactor.py
依赖: playwright（chromium 已装，与 design/shot.py 同源）
产物: design/shots/refactor/*.png
"""
import pathlib

from playwright.sync_api import sync_playwright

ROOT = pathlib.Path(__file__).resolve().parents[2]
PAGE = (ROOT / "design" / "重构草稿" / "QuartzWrt-App-可交互原型.html").as_uri()
OUT = ROOT / "design" / "shots" / "refactor"
OUT.mkdir(parents=True, exist_ok=True)


def shot(page, name: str):
    page.wait_for_timeout(240)
    path = OUT / f"{name}.png"
    page.locator(".phone").screenshot(path=str(path))
    print(f"phone -> {path.name}")


def main() -> int:
    with sync_playwright() as p:
        browser = p.chromium.launch()
        page = browser.new_page(
            viewport={"width": 1440, "height": 1000}, device_scale_factor=2
        )

        # 全页评审图
        page.goto(PAGE)
        page.wait_for_timeout(500)
        page.screenshot(path=str(OUT / "review-full.png"), full_page=True)
        print("full page -> review-full.png")

        cases = [
            ("01-home-dark", "home", "dark"),
            ("02-home-light", "home", "light"),
            ("03-network-dark", "network", "dark"),
            ("04-cellular-dark", "cellular", "dark"),
            ("05-apps-dark", "apps", "dark"),
            ("06-settings-dark", "settings", "dark"),
            ("07-config-clean", "config", "dark"),
            ("08-pair-dark", "pair", "dark"),
        ]
        for name, screen, theme in cases:
            page.goto(f"{PAGE}?screen={screen}&theme={theme}")
            page.wait_for_timeout(260)
            shot(page, name)

        # 蜂窝 · 网络子页
        page.goto(f"{PAGE}?screen=cellular&theme=dark")
        page.click('.tabs [data-cell-tab="network"]')
        shot(page, "09-cellular-network")

        # 蜂窝 · 系统与硬件
        page.goto(f"{PAGE}?screen=cellular&theme=dark")
        page.click('.tabs [data-cell-tab="advanced"]')
        shot(page, "15-cellular-system")

        # 设置 · 设备组
        page.goto(f"{PAGE}?screen=settings&theme=dark")
        page.locator('.view[data-page="settings"]').evaluate("el => el.scrollTop = 560")
        shot(page, "16-settings-device")

        # 无蜂窝能力：条件 tab 空态 + 4 tab 首页
        page.goto(f"{PAGE}?screen=cellular&theme=dark")
        page.click("#cap-cellular")
        shot(page, "17-cellular-empty")
        page.click('.view[data-page="cellular-empty"] .back')
        shot(page, "18-home-no-cellular")

        # 应用 · 软件包子页
        page.goto(f"{PAGE}?screen=apps&theme=dark")
        page.click('[data-apps-tab="packages"]')
        shot(page, "10-apps-packages")

        # 全部指标弹层
        page.goto(f"{PAGE}?screen=home&theme=dark")
        page.click('[data-sheet="system"]')
        shot(page, "11-system-sheet")

        # 配对弹层
        page.goto(f"{PAGE}?screen=pair&theme=dark")
        page.click('.view[data-page="pair"] [data-sheet="pair"]')
        shot(page, "12-pair-sheet")

        # 配置：修改 → 审阅弹层
        page.goto(f"{PAGE}?screen=config&theme=dark")
        page.click("#switch-hide")
        page.click('[data-sheet="edit-ssid"]')
        page.fill("#ssid-input", "QuartzWrt-5G-A")
        page.click("#save-ssid")
        page.click("#review-btn")
        shot(page, "13-review-sheet")

        # 确认条（90 秒倒计时）
        page.click("#apply-btn")
        shot(page, "14-confirm-bar")

        browser.close()
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
