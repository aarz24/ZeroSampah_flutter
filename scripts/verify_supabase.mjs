import assert from 'node:assert/strict';
import { readdir, readFile } from 'node:fs/promises';
import { PGlite } from '../build/sql-check/node_modules/@electric-sql/pglite/dist/index.js';

// Isolated PostgreSQL engine: never reads .env or connects to a remote database.
const db = new PGlite();
let checks = 0;
const pass = (name) => { checks++; console.log(`PASS ${name}`); };
async function denied(sql, params = []) {
  await assert.rejects(() => db.query(sql, params));
}
async function session(sub, appRole = 'warga') {
  await db.exec('reset role');
  await db.query("select set_config('request.jwt.claims', $1, false)", [
    JSON.stringify({ sub, role: 'authenticated', app_role: appRole }),
  ]);
  await db.exec('set role authenticated');
}

try {
  await db.exec(`
    create role anon nologin;
    create role authenticated nologin;
    create role service_role nologin;
    create schema auth;
    create function auth.jwt() returns jsonb language sql stable as $$
      select coalesce(nullif(current_setting('request.jwt.claims', true), ''), '{}')::jsonb
    $$;
    grant usage on schema auth to anon, authenticated;
    grant execute on function auth.jwt() to anon, authenticated;

    -- Match hosted Supabase defaults: revoking PUBLIC alone is insufficient.
    alter default privileges in schema public grant all on tables to anon, authenticated, service_role;
    alter default privileges in schema public grant execute on functions to anon, authenticated, service_role;

    -- Minimal Storage catalog for PostgreSQL policy tests. HTTP/MIME/byte limits
    -- are enforced by the real Storage service and need a hosted smoke test.
    create schema storage;
    create table storage.buckets (
      id text primary key, name text not null, public boolean default false,
      file_size_limit bigint, allowed_mime_types text[]
    );
    create table storage.objects (
      id uuid primary key default gen_random_uuid(),
      bucket_id text references storage.buckets(id), name text not null,
      unique(bucket_id, name)
    );
    create function storage.foldername(name text) returns text[]
      language sql immutable set search_path = '' as $$
      select (string_to_array(name, '/'))[1:array_length(string_to_array(name, '/'), 1)-1]
    $$;
    alter table storage.objects enable row level security;
    grant usage on schema storage to anon, authenticated;
    grant select, insert, update, delete on storage.objects to anon, authenticated;
  `);
  const migrationDir = new URL('../supabase/migrations/', import.meta.url);
  const files = (await readdir(migrationDir)).filter(x => x.endsWith('.sql')).sort();
  for (const file of files) await db.exec(await readFile(new URL(file, migrationDir), 'utf8'));
  pass(`${files.length} migrations execute`);
  // Migration history applies each version once. Moving privileged functions
  // into a private schema deliberately changes older definitions' locations.

  await session('qa-warga');
  await db.query("insert into public.profiles(id,full_name,role) values ('qa-warga','Warga Uji','admin')");
  assert.equal((await db.query("select role from public.profiles where id='qa-warga'")).rows[0].role, 'warga');
  await denied("insert into public.profiles(id,full_name) values ('qa-other','Pemalsuan')");
  pass('profile identity and role escalation are protected');

  if (files.some(x => x.includes('seed_banyumas'))) {
    const points = (await db.query('select id from public.drop_points')).rows;
    assert.equal(points.length, 10);
    pass('10 drop-points are publicly readable');
  }
  if (files.some(x => x.includes('deposits_and_ledger'))) {
    await db.exec('reset role');
    await db.exec(`
      insert into public.emission_factors(category_id,label,kg_co2e_per_kg,methodology_note)
        values('plastik_pet','PET',1.06/0.90718474,'Testing') on conflict do nothing;
      insert into public.drop_points(id,name,type,address,latitude,longitude,accepted_categories,operator_ids)
        values('ffffffff-0000-4000-8000-000000000001','QA','bank_sampah','QA',-7.43,109.24,array['plastik_pet'],array['qa-operator']);
      insert into public.price_list(drop_point_id,category_id,rp_per_kg,points_per_kg)
        values('ffffffff-0000-4000-8000-000000000001','plastik_pet',3000,20);
      insert into public.profiles(id,full_name,role) values('qa-operator','Operator Uji','operator');
    `);
    await session('qa-warga');
    const drop = 'ffffffff-0000-4000-8000-000000000001';
    const estimated = JSON.stringify([{category_id:'plastik_pet',estimated_weight_kg:2.4}]);
    const create = async key => (await db.query('select public.create_deposit($1,$2::jsonb,$3) as ticket', [drop,estimated,key])).rows[0].ticket;
    const ticket = await create('qa-request');
    assert.equal((await create('qa-request')).id, ticket.id);
    await denied('select public.create_deposit($1,$2::jsonb,$3)', [drop, JSON.stringify([{category_id:'plastik_pet',estimated_weight_kg:9}]), 'qa-request']);
    await denied("insert into public.points_ledger(user_id,delta,source,reference_id,description) values('qa-warga',10000,'deposit','forged','Forgery')");
    await denied('select public.verify_deposit_qr($1,$2::jsonb)', [ticket.qr_token, JSON.stringify([{category_id:'plastik_pet',weight_kg:2.4}])]);
    await session('qa-operator','operator');
    await denied('select public.verify_deposit_qr($1,$2::jsonb)', [ticket.qr_token, JSON.stringify([{category_id:'plastik_pet',weight_kg:-1}])]);
    const verified = (await db.query('select public.verify_deposit_qr($1,$2::jsonb) as ticket', [ticket.qr_token, JSON.stringify([{category_id:'plastik_pet',weight_kg:2.4,rp_earned:99999999}])])).rows[0].ticket;
    assert.equal(verified.total_rp,7200);
    assert.equal(verified.total_points,48);
    assert.equal(verified.total_weight_kg,2.4);
    await denied('select public.verify_deposit_qr($1,$2::jsonb)', [ticket.qr_token, JSON.stringify([{category_id:'plastik_pet',weight_kg:2.4}])]);
    await session('qa-warga');
    const impact = (await db.query("select * from public.v_user_impact where user_id='qa-warga'")).rows[0];
    assert.equal(Number(impact.points_balance),48);
    assert.equal(Number(impact.total_weight_kg),2.4);
    const expiring = await create('qa-expired');
    await db.exec('reset role');
    await db.query("update public.deposits set expires_at=now()-interval '1 second' where id=$1",[expiring.id]);
    await session('qa-operator','operator');
    await denied('select public.verify_deposit_qr($1,$2::jsonb)',[expiring.qr_token,JSON.stringify([{category_id:'plastik_pet',weight_kg:2.4}])]);
    pass('deposit idempotency, operator authorization, server prices, ledger, replay, and expiry');
    if (files.some(x => x.includes('redeem_rpc'))) {
      await session('qa-warga');
      const redeem = async key => (await db.query('select public.redeem_user_reward($1,$2,$3,$4,$5) as redemption',[
        'qa-warga','d_tanam_pohon','Client title ignored',-999,key,
      ])).rows[0].redemption;
      const redemption = await redeem('qa-redeem');
      assert.equal(redemption.points_cost,30);
      assert.equal(redemption.reward_title,'Tanam 1 Pohon');
      assert.equal((await redeem('qa-redeem')).voucher_code,redemption.voucher_code);
      await denied('select public.redeem_user_reward($1,$2,$3,$4,$5)', ['qa-warga','v_gopay_10','',0,'qa-redeem']);
      await denied('select public.redeem_user_reward($1,$2,$3,$4,$5)', ['qa-warga','d_tanam_pohon','',0,'qa-second']);
      await denied('select public.redeem_user_reward($1,$2,$3,$4,$5)', ['qa-operator','d_tanam_pohon','',0,'qa-spoof']);
      const impactAfter = (await db.query("select * from public.v_user_impact where user_id='qa-warga'")).rows[0];
      assert.equal(Number(impactAfter.points_balance),18);
      assert.equal(Number(impactAfter.total_weight_kg),2.4);
      pass('redemption uses server price, retries once, blocks overspending, and preserves impact aggregation');
    }
  }
  if (files.some(x => x.includes('ai_rate_limit'))) {
    await session('user_qa_rate');
    await denied("select public.consume_ai_rate_limit('user_qa_rate')");
    await denied("select * from app_private.ai_rate_limits");
    await db.exec('reset role; set role service_role');
    await denied("select public.consume_ai_rate_limit('forged-not-clerk')");
    // Keep this check away from a real minute boundary by fixing the persisted
    // bucket to the database's current minute immediately before each call.
    for (let i = 0; i < 10; i++) {
      const result = (await db.query("select public.consume_ai_rate_limit('user_qa_rate') as quota")).rows[0].quota;
      assert.equal(result.allowed, true);
    }
    const limited = (await db.query("select public.consume_ai_rate_limit('user_qa_rate') as quota")).rows[0].quota;
    assert.equal(limited.allowed, false);
    assert.ok(limited.retry_after_seconds >= 1 && limited.retry_after_seconds <= 60);
    assert.equal((await db.query("select public.consume_ai_rate_limit('user_qa_other') as quota")).rows[0].quota.allowed,true);
    await db.exec('reset role');
    await db.exec("update app_private.ai_rate_limits set requests=100 where user_id='user_qa_other' and period='day'");
    await db.exec('set role service_role');
    const daily = (await db.query("select public.consume_ai_rate_limit('user_qa_other') as quota")).rows[0].quota;
    assert.equal(daily.allowed,false);
    assert.ok(daily.retry_after_seconds >= 1 && daily.retry_after_seconds <= 86400);
    pass('AI quota is shared, service-only, limited per user/minute/day, and isolated by identity');
  }
  if(files.some(x=>x.includes('engagement_workflows'))) {
    await db.exec('reset role');
    await db.exec("insert into public.events(id,title,description,location,starts_at,max_participants) values ('40000000-0000-4000-8000-999999999999','Uji kapasitas','QA','Purwokerto',now()+interval '2 days',1)");
    await session('qa-warga');
    await db.query("select public.join_event('40000000-0000-4000-8000-999999999999')");
    await db.query("select public.join_event('40000000-0000-4000-8000-999999999999')");
    assert.equal(Number((await db.query("select participant_count from public.v_event_counts where event_id='40000000-0000-4000-8000-999999999999'")).rows[0].participant_count),1);
    await session('qa-other');
    await db.query("insert into public.profiles(id,full_name) values ('qa-other','Warga lain') on conflict(id) do nothing");
    await denied("select public.join_event('40000000-0000-4000-8000-999999999999')");
    await denied("insert into public.event_participants(event_id,user_id) values ('40000000-0000-4000-8000-999999999999','qa-other')");
    const report=(await db.query("insert into public.reports(user_id,location,waste_type,amount,client_request_id) values ('qa-other','Purwokerto','plastik','1 kg','report-qa') returning id")).rows[0];
    await denied("insert into public.reports(user_id,location,waste_type,amount,status) values ('qa-other','Purwokerto','plastik','1 kg','validated')");
    await denied('select public.review_report($1,true)',[report.id]);
    await session('qa-admin','admin');
    await db.query('select public.review_report($1,true)',[report.id]);
    await db.query('select public.review_report($1,true)',[report.id]);
    await db.exec('reset role');
    assert.equal(Number((await db.query("select sum(delta) as points from public.points_ledger where user_id='qa-other' and source='waste_report'")).rows[0].points),10);
    pass('event capacity and idempotency enforced; reports require admin review and earn once');
  }
  if(files.some(x=>x.includes('community_and_challenges'))) {
    await session('qa-other');
    await denied("select public.claim_weekly_challenge('food')");
    await denied("select public.claim_weekly_challenge('packaging')");
    await denied("select public.claim_weekly_challenge('community')");
    await denied("insert into public.scan_records(user_id,category_ids) values ('qa-other',array['plastik_pet','kertas_karton','kaca_botol'])");
    await db.exec('reset role');
    await db.exec("insert into public.scan_records(user_id,category_ids) values ('qa-other',array['plastik_pet','plastik_pet','kertas_karton'])");
    await session('qa-other');
    await denied("select public.claim_weekly_challenge('packaging')");
    await db.exec('reset role');
    await db.exec("insert into public.scan_records(user_id,category_ids) values ('qa-other',array['kaca_botol'])");
    await session('qa-other');
    const earned=(await db.query("select public.claim_weekly_challenge('packaging') as entry")).rows[0].entry;
    assert.equal(earned.delta,40);
    const retried=(await db.query("select public.claim_weekly_challenge('packaging') as entry")).rows[0].entry;
    assert.equal(retried.id,earned.id);
    const progress=(await db.query('select public.weekly_challenge_progress() as progress')).rows[0].progress;
    assert.equal(progress.packaging,3);
    assert.deepEqual(progress.claimed,['packaging']);
    await session('qa-warga');
    assert.equal((await db.query('select * from public.scan_records')).rows.length,0);
    const community=(await db.query("select public.claim_weekly_challenge('community') as entry")).rows[0].entry;
    assert.equal(community.delta,30);
    await denied("select public.claim_weekly_challenge('food')");
    await denied("select public.claim_weekly_challenge('invented')");
    await db.exec('reset role');
    await db.exec("insert into public.scan_records(user_id,category_ids,created_at) values ('qa-warga',array['plastik_pet','kertas_karton','kaca_botol'],now()-interval '8 days')");
    await session('qa-warga');
    await denied("select public.claim_weekly_challenge('packaging')");
    pass('weekly challenges require verified current-week activity, distinct server scans, own identity, and award once');
  }
  if(files.some(x=>x.includes('offline_actor_guard'))) {
    await session('qa-warga');
    await denied("select public.create_deposit_for_user('qa-other','ffffffff-0000-4000-8000-000000000001','[]'::jsonb,'offline-spoof')");
    const params=['qa-warga','ffffffff-0000-4000-8000-000000000001',JSON.stringify([{category_id:'plastik_pet',estimated_weight_kg:2.4}]),'offline-retry'];
    const first=(await db.query('select public.create_deposit_for_user($1,$2,$3::jsonb,$4) as ticket',params)).rows[0].ticket;
    assert.equal((await db.query('select public.create_deposit_for_user($1,$2,$3::jsonb,$4) as ticket',params)).rows[0].ticket.id,first.id);
    pass('queued deposits enforce the original account and retry without duplicate tickets');
  }
  if(files.some(x=>x.includes('waste_photos_storage'))) {
    await db.exec('reset role');
    const bucket = (await db.query("select * from storage.buckets where id='waste-photos'")).rows[0];
    assert.equal(bucket.public, true);
    assert.equal(Number(bucket.file_size_limit), 300 * 1024);
    assert.deepEqual(bucket.allowed_mime_types, ['image/jpeg']);
    await session('qa-warga');
    await db.query("insert into storage.objects(bucket_id,name) values('waste-photos','qa-warga/evidence.jpg')");
    assert.equal((await db.query('select name from storage.objects')).rows.length, 1);
    assert.equal((await db.query("update storage.objects set name='qa-warga/replaced.jpg' returning id")).rows.length, 0);
    assert.equal((await db.query('delete from storage.objects returning id')).rows.length, 0);
    await session('qa-other');
    assert.equal((await db.query('select name from storage.objects')).rows.length, 0);
    await denied("insert into storage.objects(bucket_id,name) values('waste-photos','qa-warga/forged.jpg')");
    await denied("insert into storage.objects(bucket_id,name) values('waste-photos','no-owner.jpg')");
    await db.exec('reset role; set role anon');
    assert.equal((await db.query('select name from storage.objects')).rows.length, 0);
    await denied("insert into storage.objects(bucket_id,name) values('waste-photos','qa-other/anonymous.jpg')");
    pass('photo metadata and uploads are owner-only; evidence cannot be overwritten or deleted');
  }
  if(files.some(x=>x.includes('harden_api_privileges'))) {
    await db.exec('reset role');
    const exposed = (await db.query(`
      select p.proname from pg_proc p join pg_namespace n on n.oid=p.pronamespace
      where n.nspname='public' and
        (has_function_privilege('anon', p.oid, 'execute') or
         (p.prosecdef and has_function_privilege('authenticated', p.oid, 'execute')))
    `)).rows;
    assert.deepEqual(exposed, []);
    const unsafeViews = (await db.query(`
      select relname from pg_class c join pg_namespace n on n.oid=c.relnamespace
      where n.nspname='public' and c.relkind='v'
        and not coalesce(c.reloptions @> array['security_invoker=true'], false)
    `)).rows;
    assert.deepEqual(unsafeViews, []);
    await db.exec('set role anon');
    assert.equal((await db.query('select * from public.v_community_leaderboard')).rows.length, 8);
    assert.ok(Number((await db.query('select sum(total_weight_kg) as kg from public.v_community_leaderboard')).rows[0].kg) > 0);
    await denied('select * from public.v_individual_leaderboard');
    await denied('select * from public.profiles');
    await denied('select public.weekly_challenge_progress()');
    await denied("select public.join_event('40000000-0000-4000-8000-999999999999')");
    await session('qa-warga');
    assert.ok((await db.query('select * from public.v_individual_leaderboard')).rows.length > 1);
    assert.equal((await db.query('select * from public.profiles')).rows.length, 1);
    await denied("select public.consume_ai_rate_limit('user_qa_rate')");
    pass('hosted default grants cannot expose account RPCs or private rows; aggregate views remain usable');
  }
  console.log(`SQL verification complete: ${checks} checks passed.`);
} catch (error) {
  console.error(`SQL verification failed: ${error.message}`);
  process.exitCode=1;
} finally {
  await db.close();
}
