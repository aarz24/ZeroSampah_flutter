-- Demonstration dataset: locations supplied by the playbook, not verified
-- opening hours, partnerships, tariffs, historical transactions, or service offers.
begin;
insert into public.emission_factors(category_id,label,kg_co2e_per_kg,source,methodology_note) values
('organik_sisa_makanan','Organik / Sisa Makanan',0.65/0.90718474,'https://www.epa.gov/system/files/documents/2023-12/warm_organic_materials_v16_dec.pdf','EPA WARM v16 US landfill minus compost scenario; not a measured BSF factor.'),
('organik_kebun','Organik Kebun',0,null,'No positive credit assigned without local treatment evidence.'),
('plastik_pet','Botol Plastik PET',1.06/0.90718474,'https://www.epa.gov/system/files/documents/2023-12/warm_containers_packaging_and_non-durable_goods_materials_v16_dec.pdf','EPA WARM v16 US landfill minus recycling; local calibration required.'),
('plastik_keras','Plastik Keras HDPE / PP',0.78/0.90718474,'https://www.epa.gov/system/files/documents/2023-12/warm_containers_packaging_and_non-durable_goods_materials_v16_dec.pdf','HDPE proxy; US scenario estimate, not measured local impact.'),
('kertas_karton','Kertas dan Karton',3.57/0.90718474,'https://www.epa.gov/system/files/documents/2023-12/warm_containers_packaging_and_non-durable_goods_materials_v16_dec.pdf','Mixed residential paper proxy, US scenario estimate.'),
('logam_kaleng','Logam dan Kaleng',1.85/0.90718474,'https://www.epa.gov/system/files/documents/2023-12/warm_containers_packaging_and_non-durable_goods_materials_v16_dec.pdf','Steel-can proxy, not aluminium; US scenario estimate.'),
('kaca_botol','Botol Kaca',0.30/0.90718474,'https://www.epa.gov/system/files/documents/2023-12/warm_containers_packaging_and_non-durable_goods_materials_v16_dec.pdf','Container glass, US scenario estimate.'),
('minyak_jelantah','Minyak Jelantah',0,null,'No verified local conversion factor.'),
('b3_elektronik','B3 dan Elektronik',0,null,'Special handling; no automatic carbon credit.'),
('residu_sachet','Residu / Sachet',0,null,'No evidence of diversion/recycling; no automatic carbon credit.')
on conflict(category_id) do nothing;

insert into public.communities(id,name,type,kecamatan,population_estimate,is_demo) values
('10000000-0000-4000-8000-000000000001','Sivitas Telkom University Purwokerto','kampus','Purwokerto Selatan',1000,true),
('10000000-0000-4000-8000-000000000002','RT 05 RW 02 Karangpucung','rt_rw','Purwokerto Selatan',100,true),
('10000000-0000-4000-8000-000000000003','RT 03 RW 04 Sumampir','rt_rw','Purwokerto Utara',100,true),
('10000000-0000-4000-8000-000000000004','RT 01 RW 06 Berkoh','rt_rw','Purwokerto Selatan',150,true),
('10000000-0000-4000-8000-000000000005','Komunitas Mahasiswa Unsoed Grendeng','kampus','Purwokerto Utara',600,true),
('10000000-0000-4000-8000-000000000006','Desa Kedungrandu, Patikraja','kelurahan','Patikraja',200,true),
('10000000-0000-4000-8000-000000000007','Kelurahan Sokanegara','kelurahan','Purwokerto Timur',300,true),
('10000000-0000-4000-8000-000000000008','RT 04 RW 01 Bancarkembar','rt_rw','Purwokerto Utara',120,true)
on conflict(id) do nothing;

insert into public.drop_points(id,name,type,address,latitude,longitude,accepted_categories,is_demo,source_note)
select id::uuid,name,type,address,lat,lng,
  case when type in ('ksm','tpst','pdu') then array['organik_sisa_makanan','organik_kebun','plastik_pet','plastik_keras','kertas_karton','logam_kaleng','kaca_botol','minyak_jelantah','residu_sachet']
    else array['plastik_pet','plastik_keras','kertas_karton','logam_kaleng','kaca_botol','minyak_jelantah'] end,
  true,'Data simulasi playbook; lokasi, jam buka, layanan, dan harga wajib dikonfirmasi sebelum kunjungan.'
from (values
('20000000-0000-4000-8000-000000000001','TPST Kedungrandu Banyumas','tpst','Kedungrandu, Patikraja',-7.4695,109.2264),
('20000000-0000-4000-8000-000000000002','PDU / TPST Sumampir','pdu','Sumampir, Purwokerto Utara',-7.4022,109.2435),
('20000000-0000-4000-8000-000000000003','Bank Sampah Induk Banyumas / Karangpucung','bank_sampah','Karangpucung, Purwokerto Selatan',-7.4458,109.2472),
('20000000-0000-4000-8000-000000000004','KSM Berkoh Lestari','ksm','Berkoh, dekat RS Margono',-7.4391,109.2668),
('20000000-0000-4000-8000-000000000005','Drop-Point Eco Kampus Tel-U Purwokerto','bank_sampah','D.I. Panjaitan, Purwokerto',-7.4353,109.2491),
('20000000-0000-4000-8000-000000000006','KSM Pabuwaran Bersih','ksm','Pabuwaran, Purwokerto Utara',-7.3965,109.2512),
('20000000-0000-4000-8000-000000000007','TPST Tanjung','tpst','Tanjung, Purwokerto Selatan',-7.4340,109.2225),
('20000000-0000-4000-8000-000000000008','Bank Sampah Sokanegara','bank_sampah','Sokanegara, Purwokerto Timur',-7.4215,109.2410),
('20000000-0000-4000-8000-000000000009','KSM Arcawinangun Mandiri','ksm','Arcawinangun, Purwokerto Timur',-7.4178,109.2630),
('20000000-0000-4000-8000-000000000010','Bank Sampah Bancarkembar','bank_sampah','Bancarkembar, Purwokerto Utara',-7.4085,109.2520)
) as seed(id,name,type,address,lat,lng) on conflict(id) do nothing;

insert into public.price_list(drop_point_id,category_id,rp_per_kg,points_per_kg)
select d.id,p.category_id,p.rp,p.points from public.drop_points d
cross join (values ('organik_sisa_makanan',500,10),('organik_kebun',200,5),('plastik_pet',3000,20),
  ('plastik_keras',2000,15),('kertas_karton',1500,10),('logam_kaleng',5000,25),
  ('kaca_botol',500,5),('minyak_jelantah',4000,20),('b3_elektronik',0,0),('residu_sachet',0,0)) as p(category_id,rp,points)
where d.is_demo and p.category_id=any(d.accepted_categories)
on conflict(drop_point_id,category_id) do nothing;

-- Distinct demo identities cannot collide with real Clerk accounts.
insert into public.profiles(id,full_name,community_id,is_demo)
select 'demo-community-'||row_number() over(order by id), 'Warga Simulasi '||name,id,true
from public.communities where is_demo on conflict(id) do nothing;
insert into public.deposits(id,user_id,drop_point_id,qr_token,status,total_weight_kg,total_rp,total_points,total_co2e_kg,created_at,verified_at)
select ('30000000-0000-4000-8000-'||lpad(n::text,12,'0'))::uuid,
 'demo-community-'||n,'20000000-0000-4000-8000-000000000005','demo-expired-seed-'||n,
 'verified',40+n*5+case when n=3 then 1 else 0 end,(40+n*5+case when n=3 then 1 else 0 end)*3000,(40+n*5+case when n=3 then 1 else 0 end)*20,round((40+n*5+case when n=3 then 1 else 0 end)*1.06/0.90718474,3),
 now()-((n%7)+1)*interval '7 days',now()-((n%7)+1)*interval '7 days'
from generate_series(1,8) n on conflict(id) do nothing;
insert into public.deposit_items(deposit_id,category_id,weight_kg,rp_earned,points_earned,co2e_saved_kg)
select id,'plastik_pet',total_weight_kg,total_rp,total_points,total_co2e_kg
from public.deposits where qr_token like 'demo-expired-seed-%' on conflict(deposit_id,category_id) do nothing;
insert into public.points_ledger(user_id,delta,source,reference_id,description)
select user_id,total_points,'deposit',id::text,'Setoran simulasi untuk demo'
from public.deposits where qr_token like 'demo-expired-seed-%' on conflict(user_id,source,reference_id) do nothing;

insert into public.reward_catalog(id,title,points_cost) values
('v_gopay_10','Voucher GoPay 10K',100),('v_ovo_15','Voucher OVO 15K',150),
('v_shopee_20','Voucher ShopeePay 20K',200),('v_grab_25','Voucher GrabFood 25K',250),
('p_tas_lipat','Tas Belanja Lipat',50),('p_sedotan','Sedotan Bambu',80),
('p_botol','Botol Minum Stainless',120),('p_totebag','Tote Bag Kanvas',60),('p_lunchbox','Lunch Box Bambu',100),
('d_tanam_pohon','Tanam 1 Pohon',30),('d_bersih_pantai','Donasi Bersih Pantai',50),
('d_adopsi_pohon','Adopsi Pohon',100),('d_bank_sampah','Donasi Bank Sampah',70),
('b_eco_warrior','Badge Eco Warrior',200),('b_zero_waste','Badge Zero Waste Hero',300)
on conflict(id) do nothing;
commit;
-- Jadwal demo relatif terhadap hari instalasi; bukan undangan kegiatan nyata.
insert into public.events(id,title,description,location,starts_at,max_participants,is_demo)
select ('40000000-0000-4000-8000-' || lpad(n::text,12,'0'))::uuid,title,
  'Kegiatan simulasi edukasi dan aksi komunitas Purwokerto. Jadwal belum merupakan undangan kegiatan nyata.',
  location, date_trunc('day',now()) + make_interval(days => 3+(n-1)*2,hours => 1),50,true
from (values
  (1,'Gerebek Pilah Sampah Kos D.I. Panjaitan','D.I. Panjaitan, Purwokerto'),
  (2,'Bersih Bantaran Sungai Kranji','Sungai Kranji, Purwokerto'),
  (3,'Workshop Maggot BSF Kedungrandu','Kedungrandu, Patikraja'),
  (4,'Pilah Bersama Warga Sumampir','Sumampir, Purwokerto Utara'),
  (5,'Edukasi Isi Ulang Bancarkembar','Bancarkembar, Purwokerto Utara')
) as e(n,title,location) on conflict(id) do nothing;
