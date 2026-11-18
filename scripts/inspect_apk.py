"""Inspect release artifacts without printing any configuration values."""
import base64
import hashlib
import json
from pathlib import Path
from zipfile import ZipFile
from verify_android_scanner import verify_scanner_registrars

root = Path(__file__).resolve().parent.parent
apks = sorted((root / 'build/app/outputs/flutter-apk').glob('app-*-release.apk'))
if not apks:
    raise SystemExit('Belum ada APK release per ABI.')
allowed = {'CLERK_PUBLISHABLE_KEY', 'SUPABASE_URL', 'SUPABASE_ANON_KEY',
           'MAPBOX_ACCESS_TOKEN', 'DEMO_MODE'}
results = []
for apk in apks:
    scanner = verify_scanner_registrars(apk)
    with ZipFile(apk) as archive:
        config = {}
        for line in archive.read('assets/flutter_assets/.env').decode('utf-8').splitlines():
            line = line.strip()
            if line and not line.startswith('#') and '=' in line:
                key, value = line.split('=', 1)
                config[key.strip()] = value.strip().strip('\"\'')
        if set(config) - allowed:
            raise SystemExit(f'{apk.name}: variabel nonpublik ditemukan; jangan distribusikan.')
        if config.get('CLERK_PUBLISHABLE_KEY') and not config['CLERK_PUBLISHABLE_KEY'].startswith(('pk_test_', 'pk_live_')):
            raise SystemExit(f'{apk.name}: jenis key Clerk tidak sesuai.')
        supabase_key = config.get('SUPABASE_ANON_KEY', '')
        if supabase_key.startswith('sb_secret_'):
            raise SystemExit(f'{apk.name}: key Supabase server ditemukan.')
        if supabase_key.count('.') == 2:
            payload = supabase_key.split('.')[1]
            claims = json.loads(base64.urlsafe_b64decode(payload + '=' * (-len(payload) % 4)))
            if claims.get('role') != 'anon':
                raise SystemExit(f'{apk.name}: key Supabase bukan anon.')
        abis = sorted({name.split('/')[1] for name in archive.namelist()
                       if name.startswith('lib/') and name.endswith('/libapp.so')})
        if len(abis) != 1:
            raise SystemExit(f'{apk.name}: APK belum dipisah per ABI.')
    result = {'file': apk.name, 'abi': abis[0], 'size_bytes': apk.stat().st_size,
              'size_mb': round(apk.stat().st_size / 1_000_000, 2),
              'size_mib': round(apk.stat().st_size / (1024 * 1024), 2),
              'sha256': hashlib.sha256(apk.read_bytes()).hexdigest(),
              'configuration_keys': sorted(config), 'public_config_only': True,
              **scanner}
    results.append(result)
    print(f"PASS {result['file']}: {result['size_mb']} MB ({result['size_mib']} MiB); satu ABI; konfigurasi publik saja; konstruktor pemindai lengkap")
(root / 'build/apk-verification.json').write_text(json.dumps(results, indent=2), encoding='utf-8')
