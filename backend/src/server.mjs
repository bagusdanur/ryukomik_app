import http from 'node:http';
import { readFile } from 'node:fs/promises';
import { fileURLToPath } from 'node:url';
import pg from 'pg';
import { ApiError, verifiedUser, verifiedAdmin, text } from './auth.mjs';
import { Store } from './store.mjs';

const prefix='/api/app/v1';
export function createApi({ store, appAuth, webAuth, webServiceKey, publicUrl,
  authenticate=verifiedUser, authorizeAdmin=verifiedAdmin, fetcher=fetch }) {
  const limits=new Map();
  async function webPremium(id) {
    if(!webServiceKey) throw new ApiError(503,'Hubungkan premium belum dikonfigurasi.');
    const params=new URLSearchParams({id:`eq.${id}`,select:'is_premium,premium_until'});
    const response=await fetcher(`${webAuth.url}/rest/v1/profiles?${params}`, {
      headers:{apikey:webServiceKey,Authorization:`Bearer ${webServiceKey}`},signal:AbortSignal.timeout(8000),
    });
    if(!response.ok) throw new ApiError(503,'Status premium web gagal diperiksa.');
    const profile=(await response.json())[0];
    const active=profile?.is_premium===true && (!profile.premium_until || Date.parse(profile.premium_until)>Date.now());
    return {active,expires_at:profile?.premium_until??null,lifetime:active&&!profile.premium_until};
  }
  return http.createServer(async(req,res)=> {
    res.setHeader('Cache-Control','private, no-store');
    res.setHeader('X-Content-Type-Options','nosniff');
    res.setHeader('Referrer-Policy','no-referrer');
    const json=(data,status=200)=> { res.writeHead(status,{'Content-Type':'application/json; charset=utf-8'}); res.end(JSON.stringify(data)); };
    try {
      const url=new URL(req.url,'http://localhost'); const path=url.pathname.slice(prefix.length);
      if(!url.pathname.startsWith(prefix+'/')) throw new ApiError(404,'Endpoint tidak tersedia.');
      const origin=req.headers.origin;
      if(origin && origin!==new URL(publicUrl).origin) throw new ApiError(403,'Origin tidak valid.');
      const ip=req.headers['x-real-ip']??req.socket.remoteAddress;
      const key=`${ip}:${req.method==='GET'?'read':'write'}`;
      const now=Date.now();
      for(const [k,v] of limits) if(v.until<now) limits.delete(k);
      const limit=limits.get(key)??{count:0,until:now+60000}; limit.count++; limits.set(key,limit);
      if(limit.count>(req.method==='GET'?180:30)) throw new ApiError(429,'Terlalu banyak permintaan. Coba sebentar lagi.');
      if(req.method==='GET' && (path==='/link'||path==='/link.js')) {
        res.setHeader('Content-Security-Policy',"default-src 'self'; script-src 'self'; style-src 'self' 'unsafe-inline'; connect-src 'self'; frame-ancestors 'none'; base-uri 'none'");
        res.setHeader('Content-Type',path==='/link'?'text/html; charset=utf-8':'text/javascript; charset=utf-8');
        res.end(await readFile(new URL(path==='/link'?'../public/link.html':'../public/link.js',import.meta.url))); return;
      }
      if(req.method==='GET' && path==='/health') { await store.pool.query('select 1'); json({ok:true}); return; }
      if(req.method==='GET' && path==='/config') { json(await store.config()); return; }
      if(req.method==='GET' && path==='/premium/packages') { json({data:await store.packages()}); return; }
      let body={};
      if(req.method==='POST') {
        if(!req.headers['content-type']?.startsWith('application/json')) throw new ApiError(415,'Gunakan JSON.');
        const chunks=[]; let size=0;
        for await(const chunk of req) { size+=chunk.length; if(size>2900000) throw new ApiError(413,'Gambar maksimal 2 MB.'); chunks.push(chunk); }
        try { body=JSON.parse(Buffer.concat(chunks).toString('utf8')); } catch { throw new ApiError(400,'JSON tidak valid.'); }
        if(!body || typeof body!=='object' || Array.isArray(body)) throw new ApiError(400,'JSON tidak valid.');
      }
      const token=req.headers.authorization?.replace(/^Bearer\s+/i,'')??'';
      if(path==='/link/preview' && req.method==='POST') {
        const preview=await store.linkPreview(text(body.code,128,'Kode'));
        json({app_user_id:preview.app_user_id,status:preview.status}); return;
      }
      if(path==='/link/confirm' && req.method==='POST') {
        const user=await authenticate(token,webAuth); const premium=await webPremium(user.id);
        if(!premium.active) throw new ApiError(400,'Akun web belum memiliki premium aktif.');
        json(await store.completeLink(text(body.code,128,'Kode'),user.id)); return;
      }
      if(path==='/notifications' && req.method==='GET') {
        const user=token?await authenticate(token,appAuth):null;
        let guestReads=[];
        if(!user&&url.searchParams.has('read_ids')) {
          try {guestReads=JSON.parse(url.searchParams.get('read_ids'));}catch{throw new ApiError(400,'Status baca tidak valid.');}
          if(!Array.isArray(guestReads)||guestReads.length>100||guestReads.some(id=>typeof id!=='string'||id.length>80))throw new ApiError(400,'Status baca tidak valid.');
        }
        json(await store.notifications(user?.id??null,url.searchParams.get('before'),url.searchParams.get('limit'),guestReads)); return;
      }
      const user=await authenticate(token,appAuth);
      if(path==='/notifications/read' && req.method==='POST') { json(await store.markRead(user.id,body)); return; }
      if(path==='/notifications/read-all' && req.method==='POST') { json(await store.readAll(user.id,body)); return; }
      if(path==='/notifications/subscriptions' && req.method==='POST') {json(await store.subscriptions(user.id,body));return;}
      if(path==='/premium' && req.method==='GET') {
        const local=await store.localPremium(user.id), linkedId=await store.linkedUser(user.id);
        const linked=linkedId?await webPremium(linkedId):null;
        const lifetime=local?.lifetime===true||linked?.lifetime===true;
        const expiries=[local?.expires_at,linked?.active?linked.expires_at:null].filter(Boolean).map(v=>new Date(v));
        const expires=expiries.length?new Date(Math.max(...expiries.map(v=>v.getTime()))):null;
        json({active:lifetime||(expires!=null&&expires.getTime()>Date.now()),lifetime,expires_at:expires,linked:!!linkedId}); return;
      }
      if(path==='/premium/link' && req.method==='POST') { json(await store.beginLink(user.id,publicUrl)); return; }
      if(path==='/premium/requests' && req.method==='GET') { json({data:await store.requests(user.id)}); return; }
      if(path==='/premium/requests' && req.method==='POST') { json(await store.request(user,body)); return; }
      if(!path.startsWith('/admin/')) throw new ApiError(404,'Endpoint tidak tersedia.');
      await authorizeAdmin(user,token,appAuth);
      if(path==='/admin/stats' && req.method==='GET') { json(await store.stats()); return; }
      if(path==='/admin/announcements' && req.method==='GET') { json({data:await store.announcements()}); return; }
      if(path==='/admin/announcements' && req.method==='POST') { json(await store.announcement(user.id,body)); return; }
      if(path==='/admin/config' && req.method==='POST') { json(await store.saveConfig(user.id,body)); return; }
      if(path==='/admin/premium/requests' && req.method==='GET') { json({data:await store.requests()}); return; }
      if(path==='/admin/premium/links' && req.method==='GET') { json({data:await store.links()}); return; }
      const match=path.match(/^\/admin\/premium\/requests\/([^/]+)\/(review|proof)$/);
      if(match?.[2]==='review' && req.method==='POST') { json(await store.review(user.id,match[1],body)); return; }
      if(match?.[2]==='proof' && req.method==='GET') {
        const proof=await store.proof(user.id,match[1]);
        res.setHeader('Content-Type',proof.proof_mime); res.setHeader('Content-Disposition','attachment; filename="payment-proof"');
        res.end(proof.proof); return;
      }
      throw new ApiError(404,'Endpoint tidak tersedia.');
    } catch(e) {
      const status=e instanceof ApiError?e.status:500;
      if(status===500) console.error('App API request failed:',e.code??e.name);
      json({error:status===500?'Layanan gagal memproses permintaan.':e.message},status);
    }
  });
}

export function startApi() {
  for(const key of ['APP_DATABASE_URL','APP_SUPABASE_URL','APP_SUPABASE_KEY','PUBLIC_APP_API_URL']) {
    if(!process.env[key]) throw new Error(`Missing ${key}`);
  }
  const pool=new pg.Pool({connectionString:process.env.APP_DATABASE_URL,max:5,connectionTimeoutMillis:5000,
    idleTimeoutMillis:30000,statement_timeout:10000,application_name:'ryukomik-app-api'});
  const server=createApi({store:new Store(pool),appAuth:{url:process.env.APP_SUPABASE_URL,key:process.env.APP_SUPABASE_KEY},
    webAuth:{url:process.env.WEB_SUPABASE_URL,key:process.env.WEB_SUPABASE_KEY},
    webServiceKey:process.env.WEB_SUPABASE_SERVICE_KEY,publicUrl:process.env.PUBLIC_APP_API_URL});
  server.requestTimeout=15000;
  server.listen(Number(process.env.PORT??3088),process.env.HOST??'127.0.0.1',()=>console.log('App API listening'));
  const close=()=>server.close(async()=>{await pool.end();process.exit(0);});
  process.on('SIGTERM',close);process.on('SIGINT',close);
}
if(process.argv[1]===fileURLToPath(import.meta.url)) startApi();
