import assert from 'node:assert/strict';
import { mkdir, readFile, writeFile } from 'node:fs/promises';
import { parseEnv } from 'node:util';
import { DEFAULT_GEMINI_MODEL } from '../supabase/functions/ai-waste-scan/handler.ts';

// Uses only the public client key. Never prints keys, JWTs, or response records.
// All probes are reads or requests that must fail before a mutation can run.
const config = parseEnv(await readFile(new URL('../.env', import.meta.url), 'utf8'));
const base = new URL(config.SUPABASE_URL);
assert.equal(base.protocol, 'https:');
assert.equal(base.hostname, 'mpgbrhysvhywinddczet.supabase.co');
assert.ok(config.SUPABASE_ANON_KEY);
const checks = [];

async function check(label, path, options, expected, validate) {
  const response = await fetch(new URL(path, base), {
    ...options,
    headers: { apikey: config.SUPABASE_ANON_KEY, ...options?.headers },
    signal: AbortSignal.timeout(15000),
    redirect: 'error',
  });
  assert.ok(expected.includes(response.status), `${label}: unexpected HTTP ${response.status}`);
  if (validate) validate(await response.json());
  else await response.arrayBuffer();
  checks.push({ label, status: response.status });
  console.log(`PASS ${label}: HTTP ${response.status}`);
}

try {
  for (const [table, minimum] of [['drop_points', 10], ['communities', 8], ['reward_catalog', 15]]) {
    await check(`Public ${table}`, `/rest/v1/${table}?select=id`, {}, [200], rows => {
      assert.ok(Array.isArray(rows) && rows.length >= minimum, `${table}: missing seed catalog`);
    });
  }
  for (const view of ['v_community_leaderboard', 'v_community_weekly', 'v_event_counts']) {
    await check(`Public aggregate ${view}`, `/rest/v1/${view}?select=*&limit=1`, {}, [200]);
  }
  for (const table of ['profiles', 'deposits', 'points_ledger', 'scan_records', 'v_individual_leaderboard']) {
    await check(`Anonymous cannot read ${table}`, `/rest/v1/${table}?select=*&limit=1`, {}, [401, 403]);
  }
  for (const [rpc, body] of [
    ['weekly_challenge_progress', {}],
    ['consume_ai_rate_limit', {p_user_id: 'user_smoke_unauthorized'}],
  ]) {
    await check(`Anonymous cannot invoke ${rpc}`, `/rest/v1/rpc/${rpc}`, {
      method: 'POST', headers: {'content-type': 'application/json'}, body: JSON.stringify(body),
    }, [401, 403]);
  }
  for (const name of ['ai-waste-scan', 'redeem-reward']) {
    await check(`${name} requires a session`, `/functions/v1/${name}`, {
      method: 'POST', headers: {'content-type': 'application/json'}, body: '{}',
    }, [401]);
    await check(`${name} rejects an untrusted web origin`, `/functions/v1/${name}`, {
      method: 'OPTIONS', headers: {origin: 'https://untrusted.example'},
    }, [403]);
  }
  await check('JPEG scan requires a session', '/functions/v1/ai-waste-scan', {
    method: 'POST', headers: {'content-type': 'image/jpeg'}, body: new Uint8Array(),
  }, [401], body => assert.equal(body.error?.code, 'invalid_token'));
  const domain = Buffer.from(config.CLERK_PUBLISHABLE_KEY.replace(/^pk_(test|live)_/, ''), 'base64')
    .toString().replace(/\$$/, '');
  assert.match(domain, /^[a-z0-9.-]+$/);
  const jwks = await fetch(`https://${domain}/.well-known/jwks.json`, {
    signal: AbortSignal.timeout(15000), redirect: 'error',
  });
  assert.equal(jwks.status, 200, 'Clerk signing-key endpoint unavailable');
  assert.ok((await jwks.json()).keys.some(key => key.kty === 'RSA'));
  checks.push({label: 'Clerk signing keys reachable', status: 200});
  console.log('PASS Clerk signing keys reachable');

  if (process.argv.includes('--check-ai-provider')) {
    assert.ok(config.GEMINI_API_KEY, 'Local Gemini key not configured');
    const response = await fetch(`https://generativelanguage.googleapis.com/v1beta/models/${DEFAULT_GEMINI_MODEL}`, {
      headers: {'x-goog-api-key': config.GEMINI_API_KEY},
      signal: AbortSignal.timeout(15000), redirect: 'error',
    });
    assert.equal(response.status, 200, `Gemini model lookup: HTTP ${response.status}`);
    assert.ok((await response.json()).supportedGenerationMethods.includes('generateContent'));
    checks.push({label: `Gemini model metadata reachable: ${DEFAULT_GEMINI_MODEL} (generation not tested)`, status: 200});
    console.log(`PASS Gemini model metadata reachable: ${DEFAULT_GEMINI_MODEL} (generation not tested)`);
  }
  await mkdir(new URL('../build/cloud-setup/', import.meta.url), {recursive: true});
  await writeFile(new URL('../build/cloud-setup/public-api-verification.json', import.meta.url),
    JSON.stringify({checkedAt: new Date().toISOString(), project: base.hostname, checks,
      limitations: ['No signed-in Clerk session', 'No real image upload or AI generation', 'No device or concurrent-client test']}, null, 2));
  console.log(`Hosted verification complete: ${checks.length} checks passed.`);
} catch (error) {
  console.error(`Hosted verification failed: ${error.message}${error.cause?.code ? ` (${error.cause.code})` : ''}`);
  process.exitCode = 1;
}
