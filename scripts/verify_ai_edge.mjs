import { strict as assert } from 'node:assert';
import { mock } from 'node:test';
import { createHandler, DEFAULT_GEMINI_MODEL, MAX_BODY_BYTES } from '../supabase/functions/ai-waste-scan/handler.ts';
const now=Date.UTC(2026,10,16,8);
const pair=await crypto.subtle.generateKey({name:'RSASSA-PKCS1-v1_5',modulusLength:2048,publicExponent:new Uint8Array([1,0,1]),hash:'SHA-256'},true,['sign','verify']);
const key={...await crypto.subtle.exportKey('jwk',pair.publicKey),kid:'test-key',alg:'RS256',use:'sig'};
const config={clerkIssuer:'https://clerk.example.test',authorizedParties:['https://app.example.test'],allowedOrigins:['https://app.example.test'],supabaseUrl:'https://project.example.test',serviceRoleKey:'server-only-test-key',geminiApiKey:'server-gemini-test-key',geminiModel:DEFAULT_GEMINI_MODEL};
const encode=o=>Buffer.from(JSON.stringify(o)).toString('base64url');
async function jwt(change={}) {
 const content=encode({alg:'RS256',kid:'test-key'})+'.'+encode({iss:config.clerkIssuer,sub:'user_rina',sid:'sess_test',role:'authenticated',nbf:now/1000-1,exp:now/1000+60,...change});
 const signature=await crypto.subtle.sign('RSASSA-PKCS1-v1_5',pair.privateKey,new TextEncoder().encode(content));
 return content+'.'+Buffer.from(signature).toString('base64url');
}
let allowed=true,modelCalls=0,quotaCalls=0,scanWrites=0,saveFails=false,providerStatus=200,lastBody;
const validScan={items:[{itemName:'Botol',categoryId:'plastik_pet',estimatedWeightKg:2.4,sortingInstruction:'Kosongkan dan keringkan.'}],confidence:90,summaryTip:'Berat perlu ditimbang.'};
let answer=validScan;
const fetcher=async(url,options)=>{
 if(url.endsWith('/.well-known/jwks.json'))return Response.json({keys:[key]});
 if(url.endsWith('/consume_ai_rate_limit')) {
  quotaCalls++;assert.equal(JSON.parse(options.body).p_user_id,'user_rina');
  assert.equal(options.headers.apikey,config.serviceRoleKey);
  return Response.json({allowed,retry_after_seconds:30});
 }
 if(url.startsWith('https://generativelanguage.googleapis.com/')) {
  modelCalls++;lastBody=JSON.parse(options.body);
  assert.equal(url,`https://generativelanguage.googleapis.com/v1beta/models/${DEFAULT_GEMINI_MODEL}:generateContent`);
  assert.equal(options.headers['x-goog-api-key'],config.geminiApiKey);
  // Emulate Gemini 3's rejected parameters so an obsolete request fails this
  // end-to-end handler test instead of silently passing the network fake.
  if ('candidateCount' in lastBody.generationConfig || 'temperature' in lastBody.generationConfig) {
   return Response.json({error:{status:'INVALID_ARGUMENT'}},{status:400});
  }
  if(providerStatus!==200)return Response.json({error:{status:'NOT_FOUND',message:'synthetic provider detail'}},{status:providerStatus});
  return Response.json({candidates:[{finishReason:'STOP',content:{parts:[{text:JSON.stringify(answer)}]}}]});
 }
 if(url.endsWith('/scan_records')) {
  scanWrites++;
  assert.equal(options.headers.apikey,config.serviceRoleKey);
  assert.deepEqual(JSON.parse(options.body),{user_id:'user_rina',category_ids:['plastik_pet']});
  return new Response(null,{status:saveFails?503:201});
 }
 throw Error('Unexpected external host');
};
const handler=createHandler(config,{fetch:fetcher,now:()=>now});
const token=await jwt();
const payload={mode:'scan_sort',imageBase64:Buffer.from([255,216,255,224,0,16,74,70,73,70,0]).toString('base64'),imageMimeType:'image/jpeg'};
const request=(body=payload,headers={})=>new Request('https://edge.example.test/ai-waste-scan',{method:'POST',headers:{'content-type':'application/json',authorization:'Bearer '+token,...headers},body:JSON.stringify(body)});
let response=await handler(request());assert.equal(response.status,200);assert.equal((await response.json()).result.items[0].categoryId,'plastik_pet');assert.equal(modelCalls,1);assert.ok(lastBody.generationConfig.responseMimeType.includes('json'));
assert.equal(scanWrites,1);
console.log('PASS verified Clerk JWT reaches quota and structured Gemini request');
for(const change of [{exp:now/1000-1},{iss:'https://attacker.test'},{role:'admin'},{azp:'https://attacker.test'},{sts:'pending'}]) {
 response=await handler(request(payload,{authorization:'Bearer '+await jwt(change)}));assert.equal(response.status,401);
}
response=await handler(request(payload,{authorization:'Bearer '+token.slice(0,-5)+'xxxxx'}));assert.equal(response.status,401);
response=await handler(request(payload,{authorization:'Bearer anon-public-key'}));assert.equal(response.status,401);
assert.equal(modelCalls,1);console.log('PASS expired, forged, wrong issuer/role/origin, pending, and anonymous tokens denied');
response=await handler(request(payload,{origin:'https://attacker.test'}));assert.equal(response.status,403);
response=await handler(new Request('https://edge.test',{method:'OPTIONS',headers:{origin:'https://app.example.test'}}));assert.equal(response.status,204);assert.equal(response.headers.get('access-control-allow-origin'),'https://app.example.test');
response=await handler(request(payload,{'content-length':String(MAX_BODY_BYTES+1)}));assert.equal(response.status,413);
response=await handler(request({...payload,imageBase64:'not-an-image'}));assert.equal(response.status,400);
console.log('PASS CORS, payload size, and image format boundaries');
saveFails=true;response=await handler(request());assert.equal(response.status,503);saveFails=false;
console.log('PASS scan progress uses verified identity and server persistence; write failures are explicit');
allowed=false;const before=modelCalls;response=await handler(request());assert.equal(response.status,429);assert.equal(response.headers.get('retry-after'),'30');assert.equal(modelCalls,before);
allowed=true;answer={items:[{itemName:'Secret',categoryId:'invented_category',estimatedWeightKg:1,sortingInstruction:'x'}],confidence:90,summaryTip:'x'};response=await handler(request());assert.equal(response.status,502);assert.ok(!(await response.text()).includes(config.geminiApiKey));
console.log('PASS exhausted quota never calls AI and malformed AI output fails safely');
const writesBeforeProviderError=scanWrites;
providerStatus=404;response=await handler(request());assert.equal(response.status,502);
assert.deepEqual(await response.json(),{error:{code:'ai_unavailable',message:'AI belum dapat memproses foto. Gunakan kategori manual.'}});
assert.equal(scanWrites,writesBeforeProviderError);providerStatus=200;
console.log('PASS unavailable model never creates a scan or exposes provider details');

const jpegRequest = (body, headers = {}) => new Request('https://edge.example.test/ai-waste-scan', {
  method: 'POST', headers: { 'content-type': 'image/jpeg', authorization: 'Bearer ' + token, ...headers }, body,
});
const jpeg = Buffer.alloc(300 * 1024);
for (let i = 0; i < jpeg.length; i++) jpeg[i] = i % 256;
jpeg.set([0xff, 0xd8, 0xff]);
answer = validScan;
const timingLog = mock.method(console, 'info', () => {});
try {
  response = await handler(jpegRequest(jpeg));
} finally {
  timingLog.mock.restore();
}
assert.equal(response.status, 200);
assert.deepEqual(await response.json(), { mode: 'scan_sort', result: validScan });
assert.equal(timingLog.mock.callCount(), 1);
const [timingMessage] = timingLog.mock.calls[0].arguments;
const timing = JSON.parse(timingMessage);
assert.deepEqual(Object.keys(timing).sort(), ['after_gemini_ms', 'before_gemini_ms', 'event', 'gemini_ms', 'item_count']);
assert.equal(timing.event, 'scan_sort_timing');
assert.equal(timing.item_count, validScan.items.length);
for (const phase of ['before_gemini_ms', 'gemini_ms', 'after_gemini_ms']) {
  assert.ok(Number.isInteger(timing[phase]) && timing[phase] >= 0);
}
assert.deepEqual(lastBody.contents[0].parts.find(part => part.inlineData).inlineData, {
  data: jpeg.toString('base64'), mimeType: 'image/jpeg',
});
assert.equal(scanWrites, writesBeforeProviderError + 1);
const callsBeforeInvalidJpegs = quotaCalls;
for (const [request, status] of [
  [jpegRequest(jpeg, { authorization: '' }), 401],
  [jpegRequest(jpeg, { 'content-length': String(jpeg.length + 1) }), 413],
  [jpegRequest(Buffer.concat([jpeg, Buffer.of(0)])), 413],
  [jpegRequest(Buffer.of(0x89, 0x50, 0x4e, 0x47)), 400],
  [jpegRequest(Buffer.alloc(0)), 400],
]) {
  assert.equal((await handler(request)).status, status);
}
assert.equal(quotaCalls, callsBeforeInvalidJpegs);
console.log('PASS binary JPEG upload preserves every byte, identity, size limit and scan record');
console.log(`AI Edge verification complete (${quotaCalls} mocked quota calls; no network used).`);

const {createRedemptionHandler}=await import('../supabase/functions/redeem-reward/handler.ts');
let redeemCalls=0;
const redeem=createRedemptionHandler({issuer:config.clerkIssuer,parties:config.authorizedParties,origins:config.allowedOrigins,supabaseUrl:config.supabaseUrl,anonKey:'public-test-key'},async(url,options)=>{
 if(url.endsWith('/redeem_user_reward')) {
  redeemCalls++;const body=JSON.parse(options.body);
  assert.equal(body.p_user_id,'user_rina');assert.equal(body.p_points_cost,0);assert.equal(body.p_idempotency_key,'retry-key');
  assert.equal(options.headers.apikey,'public-test-key');
  return Response.json({id:'voucher-1',voucher_code:'ZS-SIM-1'});
 }
 return fetcher(url,options);
});
const fresh=await jwt({nbf:Math.floor(Date.now()/1000)-1,exp:Math.floor(Date.now()/1000)+60});
response=await redeem(request({rewardId:'v_gopay_10',idempotencyKey:'retry-key',userId:'forged',pointsCost:-999},{authorization:'Bearer '+fresh}));
assert.equal(response.status,200);assert.equal((await response.json()).redemption.voucher_code,'ZS-SIM-1');
response=await redeem(request({rewardId:'v_gopay_10',idempotencyKey:'retry-key'},{authorization:'Bearer anon'}));
assert.equal(response.status,401);assert.equal(redeemCalls,1);
console.log('PASS reward Edge authenticates Clerk and forwards only server-checked actor/price contract');
