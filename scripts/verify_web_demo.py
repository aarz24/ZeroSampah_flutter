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


def check_offline_scan(page, control):
    page.get_by_role('tab', name='Pilah AI', exact=True).click()
    loading = control('Mengenali foto dan menyiapkan panduan pilah...')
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

            def open_home():
                page.locator('flt-semantics-placeholder').evaluate('(node) => node.click()')
                control('Coba demo tanpa internet').click()

            def open_settings():
                open_home()
                control('Pengaturan aksesibilitas').click()
                expect(control('Aksesibilitas')).to_be_visible()

            page.route('**/*', local_only)
            page.goto(f'http://{authority}', wait_until='domcontentloaded')
            open_home()
            check_offline_scan(page, control)
            page.reload(wait_until='domcontentloaded')
            open_settings()
            expect_painted_text(control('Aksesibilitas'))

            control('200%').click()
            selected = page.locator('[aria-checked="true"], [aria-selected="true"], [aria-pressed="true"]')
            active_scale = selected.and_(page.get_by_label('200%', exact=True).or_(
                page.get_by_text('200%', exact=True)))
            expect(active_scale).to_be_visible()
            page.reload(wait_until='domcontentloaded')
            open_settings()
            expect(active_scale).to_be_visible()
            if errors or external:
                raise AssertionError(f'{len(errors)} page errors, external hosts: {sorted(external)}')
            browser.close()
            return dict(viewportWidth=360, scanLoadingPainted=True, offlineManualFormOpened=True,
                        titlePainted=True, restored200Percent=True,
                        pageErrors=len(errors), externalRequests=0)
        finally:
            server.shutdown()


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('build', type=Path, nargs='?', default=Path('build/web'))
    print(json.dumps(check_demo(parser.parse_args().build.resolve())))
