import { ClerkJwtVerifier } from '../ai-waste-scan/handler.ts';
export function createRedemptionHandler(config: {issuer:string; parties:string[]; origins:string[]; supabaseUrl:string; anonKey:string}, fetcher:typeof fetch=fetch) {
  let verifier:ClerkJwtVerifier|undefined;
  let backend='';
  try {
    verifier=new ClerkJwtVerifier(config.issuer,config.parties,undefined,fetcher);
    const url=new URL(config.supabaseUrl);
    if(url.protocol==='https:'&&!url.username&&!url.password)backend=url.origin;
  } catch { /* Safe configuration error below. */ }
  return async(request:Request):Promise<Response>=>{
    const origin=request.headers.get('origin');
    const headers:Record<string,string>={'content-type':'application/json','cache-control':'no-store','vary':'Origin'};
    if(origin&&config.origins.includes(origin))Object.assign(headers,{
      'access-control-allow-origin':origin,'access-control-allow-headers':'authorization, apikey, content-type, x-client-info','access-control-allow-methods':'POST, OPTIONS'});
    const reply=(data:unknown,status=200)=>new Response(JSON.stringify(data),{status,headers});
    if(origin&&!config.origins.includes(origin))return reply({error:'Asal permintaan tidak diizinkan.'},403);
    if(request.method==='OPTIONS')return new Response(null,{status:204,headers});
    if(request.method!=='POST')return reply({error:'Gunakan POST.'},405);
    if(!verifier||!backend||!config.anonKey)return reply({error:'Layanan hadiah belum tersedia.'},503);
    const token=/^Bearer ([^\s]+)$/i.exec(request.headers.get('authorization')??'')?.[1];
    let actor:string;
    try {if(!token)throw Error();actor=await verifier.verify(token);}catch{return reply({error:'Sesi tidak valid. Masuk kembali.'},401);}
    let body:Record<string,unknown>;
    try {
      if(!request.headers.get('content-type')?.startsWith('application/json'))throw Error();
      const reader=request.body?.getReader();if(!reader)throw Error();
      const chunks:Uint8Array[]=[];let length=0;
      try {while(true){const {value,done}=await reader.read();if(done)break;length+=value.length;if(length>16384){await reader.cancel();return reply({error:'Permintaan terlalu besar.'},413);}chunks.push(value);}}finally{reader.releaseLock();}
      const bytes=new Uint8Array(length);let offset=0;for(const chunk of chunks){bytes.set(chunk,offset);offset+=chunk.length;}
      body=JSON.parse(new TextDecoder().decode(bytes));
      if(!body||typeof body!=='object'||typeof body.rewardId!=='string'||body.rewardId.length>100||
        typeof body.idempotencyKey!=='string'||body.idempotencyKey.length<1||body.idempotencyKey.length>200)throw Error();
    }catch{return reply({error:'Pilihan hadiah atau kunci permintaan tidak valid.'},400);}
    try {
      // Forward the verified user JWT, not a service-role bypass. The SQL RPC
      // locks the user's balance and uses authoritative catalog cost/title.
      const response=await fetcher(backend+'/rest/v1/rpc/redeem_user_reward',{
        method:'POST',headers:{'content-type':'application/json',apikey:config.anonKey,authorization:'Bearer '+token},
        body:JSON.stringify({p_user_id:actor,p_reward_id:body.rewardId,p_reward_title:'',p_points_cost:0,p_idempotency_key:body.idempotencyKey}),
        signal:AbortSignal.timeout(10000),redirect:'error'});
      if(!response.ok)return reply({error:'Penukaran belum berhasil. Periksa saldo, hadiah, dan sesi Anda.'},422);
      return reply({redemption:await response.json()});
    }catch{return reply({error:'Koneksi terputus. Coba ulang dengan kunci permintaan yang sama.'},503);}
  };
}
