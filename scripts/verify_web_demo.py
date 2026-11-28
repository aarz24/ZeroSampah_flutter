"""Check an existing demo web build with Chrome, Playwright and Pillow."""
import argparse
import json
import re
from functools import partial
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from io import BytesIO
from pathlib import Path
from threading import Thread
from urllib.parse import urlsplit

from PIL import Image
from playwright.sync_api import expect, sync_playwright


class QuietHandler(SimpleHTTPRequestHandler):
    def log_message(self, *args):
        pass


def expect_painted_text(locator):
    # Chrome can expose a Flutter label even when CanvasKit cannot paint its font.
    expect(locator).to_be_visible()
    with Image.open(BytesIO(locator.screenshot())) as text:
        if sum(max(pixel) < 150 for pixel in text.convert('RGB').getdata()) < 50:
            raise AssertionError(f'No visible text in {locator}')


def check_weekly_details(page):
    # The dashboard is a lazy Flutter ListView. Scroll its painted surface until
    # the disclosure, which has its own accessible name, is in the viewport.
    details = page.get_by_role('button', name='Rincian per minggu', exact=True)
    page.mouse.move(160, 450)
    for _ in range(40):
        box = details.bounding_box() if details.count() else None
        if box and 72 <= box['y'] <= 520:
            break
        page.mouse.wheel(0, box['y'] - 280 if box else 240)
        page.wait_for_timeout(150)
    else:
        raise AssertionError('Weekly details control is unreachable on the dashboard')

    details.focus()
    page.keyboard.press('Enter')
    current = re.compile(r'^Minggu ini\. Total [\d.,]+ kg\. Organik [\d.,]+ kg\. Daur ulang [\d.,]+ kg$')
    surface = page.locator('flt-semantics-host')
    row = surface.get_by_text(current).or_(surface.get_by_label(current)).first
    expect(row).to_be_visible()
    page.keyboard.press('Enter')
    expect(row).to_have_count(0)


def check_offline_scan(page, control):
    page.get_by_role('tab', name='Pilah AI', exact=True).click()
    # Flutter also announces live regions through an offscreen 1px DOM node.
    # Capture the bounds of the on-canvas status label itself.
    status = 'Mengenali foto dan menyiapkan panduan pilah...'
    surface = page.locator('flt-semantics-host')
    loading = surface.get_by_text(status, exact=True).or_(surface.get_by_label(status, exact=True)).first
    # Hold the first image read so the loading frame after file selection can be observed.
    page.evaluate("""() => {
        const read = FileReader.prototype.readAsArrayBuffer;
        FileReader.prototype.readAsArrayBuffer = function (blob) {
            if (!blob.type.startsWith('image/')) return read.call(this, blob);
            FileReader.prototype.readAsArrayBuffer = read;
            window.resumeTestPhotoRead = () => read.call(this, blob);
        };
    }""")
    with page.expect_file_chooser() as chooser:
        control('Galeri').click()
    jpeg = BytesIO()
    Image.new('RGB', (32, 24), 'green').save(jpeg, 'JPEG')
    chooser.value.set_files({'name': 'contoh.jpg', 'mimeType': 'image/jpeg', 'buffer': jpeg.getvalue()})
    page.wait_for_function("typeof window.resumeTestPhotoRead === 'function'")
    expect_painted_text(loading)
    page.evaluate('() => window.resumeTestPhotoRead()')
    expect(page.get_by_text(re.compile(r'^Belum ada hasil pemilahan\b'))).to_be_visible()
    expect(loading).to_have_count(0)
    control('Pilih manual').click()
    expect(control('Tambah jenis sampah')).to_be_visible()


def check_demo(build):
    env = {}
    for line in (build / 'assets/.env').read_text(encoding='utf-8-sig').splitlines():
        if line.strip() and not line.lstrip().startswith('#') and '=' in line:
            key, value = line.split('=', 1)
            env[key.strip()] = value.strip().strip("\"'")
    public_keys = {'DEMO_MODE', 'CLERK_PUBLISHABLE_KEY', 'SUPABASE_URL',
                   'SUPABASE_ANON_KEY', 'MAPBOX_ACCESS_TOKEN'}
    if env.get('DEMO_MODE') != 'true' or any(env[key] for key in env.keys() - public_keys):
        raise ValueError('Use a web build with only public demo configuration.')

    handler = partial(QuietHandler, directory=str(build))
    with ThreadingHTTPServer(('127.0.0.1', 0), handler) as server, sync_playwright() as pw:
        Thread(target=server.serve_forever, daemon=True).start()
        try:
            authority = f'127.0.0.1:{server.server_port}'
            browser = pw.chromium.launch(channel='chrome', headless=True)
            page = browser.new_page(viewport={'width': 360, 'height': 800},
                                    device_scale_factor=1, service_workers='block')
            errors, external = [], set()
            page.on('pageerror', lambda error: errors.append(error))

            def local_only(route):
                url = urlsplit(route.request.url)
                if url.scheme in ('http', 'https') and url.netloc != authority:
                    external.add(url.hostname)
                    route.abort()
                else:
                    route.continue_()

            def control(name):
                return page.get_by_label(name, exact=True).or_(page.get_by_text(name, exact=True)).first

            def open_launcher():
                start = page.get_by_role('button', name='Coba demo tanpa internet', exact=True)
                # Previously built demos use Flutter's opt-in accessibility button.
                placeholder = page.locator('flt-semantics-placeholder')
                start.or_(placeholder).first.wait_for(state='attached')
                placeholder.evaluate_all('(nodes) => nodes[0]?.click()')
                return start

            def open_settings():
                open_launcher().click()
                control('Pengaturan aksesibilitas').click()
                expect(control('Aksesibilitas')).to_be_visible()

            page.route('**/*', local_only)
            page.goto(f'http://{authority}', wait_until='domcontentloaded')
            open_launcher().press('Enter')
            check_weekly_details(page)
            check_offline_scan(page, control)
            page.reload(wait_until='domcontentloaded')
            open_settings()
            expect_painted_text(control('Aksesibilitas'))

            contrast = page.get_by_role('switch', name=re.compile('Kontras tinggi'))
            contrast.click()
            expect(contrast).to_be_checked()
            control('200%').click()
            selected = page.locator('[aria-checked="true"], [aria-selected="true"], [aria-pressed="true"]')
            active_scale = selected.and_(page.get_by_label('200%', exact=True).or_(
                page.get_by_text('200%', exact=True)))
            expect(active_scale).to_be_visible()
            page.set_viewport_size({'width': 320, 'height': 640})
            page.reload(wait_until='domcontentloaded')
            start = open_launcher()
            expect(start).to_be_in_viewport(ratio=1)
            size = start.bounding_box()
            if min(size['width'], size['height']) < 48:
                raise AssertionError('Demo entry target is smaller than 48 dp')
            start.click()
            control('Pengaturan aksesibilitas').click()
            expect(contrast).to_be_checked()
            expect(active_scale).to_be_visible()
            if errors or external:
                raise AssertionError(f'{len(errors)} page errors, external hosts: {sorted(external)}')
            browser.close()
            return dict(viewportWidth=360, weeklyDetailsKeyboard=True, scanLoadingPainted=True,
                        offlineManualFormOpened=True, titlePainted=True, restored200Percent=True,
                        restoredHighContrast=True, demoEntryFits320=True,
                        pageErrors=len(errors), externalRequests=0)
        finally:
            server.shutdown()


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('build', type=Path, nargs='?', default=Path('build/web'))
    print(json.dumps(check_demo(parser.parse_args().build.resolve())))
