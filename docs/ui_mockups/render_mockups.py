"""Render all HTML/CSS UI overhaul mockups into crisp 2x PNG screenshots using Chrome + Playwright."""
import math
from pathlib import Path
from PIL import Image
from playwright.sync_api import sync_playwright

ROOT = Path(__file__).resolve().parent
OUT_DIR = ROOT / "screens"
OUT_DIR.mkdir(parents=True, exist_ok=True)

HTML_FILES = [
    ROOT / "part1_foundation_and_core.html",
    ROOT / "part2_circular_community_operator.html",
]


def render_all():
    saved = []
    with sync_playwright() as p:
        browser = p.chromium.launch(channel="chrome", headless=True)
        context = browser.new_context(
            viewport={"width": 1440, "height": 1200},
            device_scale_factor=2,
        )
        page = context.new_page()
        for html_file in HTML_FILES:
            page.goto(html_file.as_uri(), wait_until="networkidle")
            page.evaluate("() => document.fonts.ready")
            page.wait_for_timeout(400)
            shots = page.locator("section[data-shot]")
            count = shots.count()
            for i in range(count):
                el = shots.nth(i)
                name = el.get_attribute("data-shot")
                out_path = OUT_DIR / f"{name}.png"
                el.scroll_into_view_if_needed()
                el.screenshot(path=str(out_path))
                saved.append(out_path)
                print(f"RENDERED {out_path.name} ({out_path.stat().st_size // 1024} KB)")
        browser.close()

    # Create a clean 3-column contact sheet overview
    thumbs = []
    cell_w, cell_h, pad = 640, 520, 24
    for path in sorted(saved):
        with Image.open(path) as img:
            img = img.convert("RGB")
            img.thumbnail((cell_w - 20, cell_h - 20), Image.Resampling.LANCZOS)
            thumbs.append(img.copy())
    cols = 3
    rows = math.ceil(len(thumbs) / cols)
    sheet = Image.new("RGB", (cols * cell_w + pad * (cols + 1), rows * cell_h + pad * (rows + 1)), (233, 239, 234))
    for idx, im in enumerate(thumbs):
        r, c = divmod(idx, cols)
        x = pad + c * (cell_w + pad) + (cell_w - im.width) // 2
        y = pad + r * (cell_h + pad) + (cell_h - im.height) // 2
        sheet.paste(im, (x, y))
    overview_path = ROOT / "ALL_SCREENS_OVERVIEW.png"
    sheet.save(overview_path, optimize=True)
    print(f"RENDERED {overview_path.name} ({overview_path.stat().st_size // 1024} KB)")


if __name__ == "__main__":
    render_all()
