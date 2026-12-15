import { randomUUID, randomBytes, createHash } from 'node:crypto';
import { ApiError, text, uuid, proofImage } from './auth.mjs';

export const hash = token => createHash('sha256').update(token).digest('hex');
const visible = `select 'announcement_'||id::text as id, title,message,'announcement' as type,
  published_at as created_at,'{}'::jsonb as payload from app_private.announcements
  where status='published' and (audience='all' or $1::uuid is not null)
  union all select id::text,title,message,type,created_at,payload from app_private.notifications where user_id=$1::uuid`;

export class Store {
  constructor(pool) { this.pool=pool; }
  async tx(work) {
    const c=await this.pool.connect();
    try { await c.query('begin'); const result=await work(c); await c.query('commit'); return result; }
    catch(e) { await c.query('rollback'); throw e; } finally { c.release(); }
  }
  async audit(c, actor, action, target, details={}) {
    await c.query('insert into app_private.audit(actor_id,action,target_id,details) values($1,$2,$3,$4)',
      [actor,action,target,details]);
  }
  async config() { return (await this.pool.query('select * from app_private.config where platform=$1',['android'])).rows[0]; }
  async saveConfig(actor, body) {
    for (const key of ['minimum_version','latest_version']) {
      if (!/^\d+\.\d+\.\d+$/.test(body[key]??'')) throw new ApiError(400,'Versi harus berupa angka, contoh 1.0.2.');
    }
    const compare=(a,b)=> { const x=a.split('.').map(Number),y=b.split('.').map(Number); for(let i=0;i<3;i++) if(x[i]!==y[i]) return x[i]-y[i]; return 0; };
    if(compare(body.latest_version,body.minimum_version)<0) throw new ApiError(400,'Versi terbaru harus sama atau lebih besar dari minimum.');
    let url;
    try { url=new URL(body.update_url); } catch { throw new ApiError(400,'URL update tidak valid.'); }
    if(url.protocol!=='https:' || url.username || url.password) throw new ApiError(400,'URL update harus HTTPS.');
    const message=text(body.message,1000,'Pesan');
    return this.tx(async c=> {
      const r=await c.query(`update app_private.config set minimum_version=$1,latest_version=$2,update_url=$3,message=$4,
        revision=revision+1,updated_at=now() where platform='android' and revision=$5 returning *`,
        [body.minimum_version,body.latest_version,url.href,message,body.revision]);
      if(!r.rowCount) throw new ApiError(409,'Konfigurasi sudah berubah. Muat ulang.');
      await this.audit(c,actor,'config.update','android',r.rows[0]); return r.rows[0];
    });
  }
  async notifications(userId, before, limit=30, guestReads=[]) {
    limit=Math.max(1,Math.min(100,Number(limit)||30));
    let cursor=null;
    if(before) {
      try { cursor=JSON.parse(Buffer.from(before,'base64url').toString()); } catch { throw new ApiError(400,'Cursor tidak valid.'); }
      if(!cursor.date || !cursor.id || !Number.isFinite(Date.parse(cursor.date))) throw new ApiError(400,'Cursor tidak valid.');
    }
    const r=await this.pool.query(`with visible as (${visible}) select v.*,(r.notification_id is not null or v.id=any($5::text[])) as is_read
      from visible v left join app_private.notification_reads r on r.user_id=$1::uuid and r.notification_id=v.id
      where ($2::timestamptz is null or (v.created_at,v.id)<($2::timestamptz,$3::text))
      order by v.created_at desc,v.id desc limit $4`,[userId,cursor?.date??null,cursor?.id??null,limit+1,guestReads]);
    const more=r.rows.length>limit; const rows=r.rows.slice(0,limit);
    const last=rows.at(-1);
    const counts=await this.pool.query(`with visible as (${visible}) select count(*)::int as unread
      from visible v where not v.id=any($2::text[]) and not exists(select 1 from app_private.notification_reads r where r.user_id=$1::uuid and r.notification_id=v.id)`,[userId,guestReads]);
    return { data:rows.map(n=>({ ...n.payload,id:n.id,title:n.title,message:n.message,type:n.type,
      createdAt:n.created_at,isRead:n.is_read })), unread:counts.rows[0].unread,
      next_cursor:more?Buffer.from(JSON.stringify({date:last.created_at,id:last.id})).toString('base64url'):null,
      read_before:new Date().toISOString() };
  }
  async markRead(userId, body) {
    if(!Array.isArray(body.ids) || body.ids.length>100 || body.ids.some(id=>typeof id!=='string'||id.length>80)) throw new ApiError(400,'Daftar notifikasi tidak valid.');
    await this.pool.query(`with visible as (${visible}) insert into app_private.notification_reads(user_id,notification_id)
      select $1::uuid,v.id from visible v where v.id=any($2::text[]) on conflict do nothing`,[userId,body.ids]);
    return {success:true};
  }
  async readAll(userId, body) {
    if(!Number.isFinite(Date.parse(body.before))) throw new ApiError(400,'Batas waktu tidak valid.');
    await this.pool.query(`with visible as (${visible}) insert into app_private.notification_reads(user_id,notification_id)
      select $1::uuid,v.id from visible v where v.created_at<=least($2::timestamptz,now()) on conflict do nothing`,[userId,body.before]);
    return {success:true};
  }
  async announcements() { return (await this.pool.query('select * from app_private.announcements order by created_at desc,id desc limit 100')).rows; }
  async announcement(actor, body) {
    const title=text(body.title,120,'Judul'),message=text(body.message,3000,'Pesan');
    if(!['draft','published','archived'].includes(body.status)||!['all','signed_in'].includes(body.audience)) throw new ApiError(400,'Status atau penerima tidak valid.');
    return this.tx(async c=> {
      let r;
      if(body.id) r=await c.query(`update app_private.announcements set title=$1,message=$2,status=$3,audience=$4,
        published_at=case when $3='published' then coalesce(published_at,now()) else published_at end,
        updated_at=now(),revision=revision+1 where id=$5 and revision=$6 returning *`,
        [title,message,body.status,body.audience,uuid(body.id),body.revision]);
      else r=await c.query(`insert into app_private.announcements(id,title,message,status,audience,author_id,published_at)
        values($1,$2,$3,$4,$5,$6,case when $4='published' then now() else null end) returning *`,
        [randomUUID(),title,message,body.status,body.audience,actor]);
      if(!r.rowCount) throw new ApiError(409,'Pengumuman sudah berubah. Muat ulang.');
      await this.audit(c,actor,'announcement.save',r.rows[0].id,{status:body.status}); return r.rows[0];
    });
  }
  async packages() { return (await this.pool.query('select * from app_private.premium_packages where active order by amount')).rows; }
  async requests(userId=null) { return (await this.pool.query(`select id,user_id,user_name,package_id,amount,duration_days,status,
    decision_reason,reviewed_at,created_at from app_private.premium_requests where ($1::uuid is null or user_id=$1)
    order by created_at desc,id desc limit 100`,[userId])).rows; }
  async request(user, body) {
    const id=uuid(body.id); const image=proofImage(body.proof);
    return this.tx(async c=> {
      const existing=(await c.query('select id,status from app_private.premium_requests where user_id=$1 and id=$2',[user.id,id])).rows[0];
      if(existing) return existing;
      const pack=(await c.query('select * from app_private.premium_packages where id=$1 and active',[body.package_id])).rows[0];
      if(!pack) throw new ApiError(400,'Paket tidak tersedia.');
      try {
        await c.query(`insert into app_private.premium_requests(id,user_id,user_name,package_id,amount,duration_days,proof,proof_mime)
          values($1,$2,$3,$4,$5,$6,$7,$8)`,[id,user.id,user.email??user.id,pack.id,pack.amount,pack.duration_days,image.bytes,image.mime]);
      } catch(e) { if(e.code==='23505') throw new ApiError(409,'Masih ada permintaan premium menunggu review.'); throw e; }
      return {id,status:'pending'};
    });
  }
  async proof(actor, id) {
    const row=(await this.pool.query('select proof,proof_mime from app_private.premium_requests where id=$1',[uuid(id)])).rows[0];
    if(!row?.proof) throw new ApiError(404,'Bukti tidak tersedia.');
    return row;
  }
  async review(actor, id, body) {
    if(!['approve','reject'].includes(body.action)) throw new ApiError(400,'Aksi tidak valid.');
    const reason=body.action==='reject'?text(body.reason,500,'Alasan penolakan'):'';
    return this.tx(async c=> {
      const order=(await c.query('select * from app_private.premium_requests where id=$1 for update',[uuid(id)])).rows[0];
      if(!order) throw new ApiError(404,'Permintaan tidak ditemukan.');
      if(order.status!=='pending') throw new ApiError(409,'Permintaan sudah diproses.');
      if(body.action==='approve') await c.query(`insert into app_private.premium_entitlements(user_id,expires_at)
        values($1,now()+$2*interval '1 day') on conflict(user_id) do update set
        expires_at=greatest(app_private.premium_entitlements.expires_at,now())+$2*interval '1 day',updated_at=now()`,[order.user_id,order.duration_days]);
      const status=body.action==='approve'?'approved':'rejected';
      await c.query('update app_private.premium_requests set status=$1,decision_reason=$2,reviewed_by=$3,reviewed_at=now() where id=$4',[status,reason,actor,id]);
      await c.query(`insert into app_private.notifications(id,user_id,event_key,title,message,type)
        values($1,$2,$3,$4,$5,'system')`,[randomUUID(),order.user_id,`premium:${id}:${status}`,
        status==='approved'?'Premium aktif':'Permintaan premium ditolak',status==='approved'?`Premium ${order.duration_days} hari telah diaktifkan.`:reason]);
      await this.audit(c,actor,`premium.${status}`,id,{reason}); return {success:true,status};
    });
  }
  async localPremium(userId) { return (await this.pool.query('select * from app_private.premium_entitlements where user_id=$1',[userId])).rows[0]??null; }
  async linkedUser(userId) { return (await this.pool.query('select web_user_id from app_private.premium_links where app_user_id=$1',[userId])).rows[0]?.web_user_id??null; }
  async beginLink(userId, base) {
    const token=randomBytes(32).toString('base64url'), id=randomUUID();
    await this.pool.query(`insert into app_private.link_requests(id,app_user_id,token_hash,expires_at)
      values($1,$2,$3,now()+interval '10 minutes')`,[id,userId,hash(token)]);
    return {id,url:`${base}/link#${token}`};
  }
  async linkPreview(token) {
    const r=(await this.pool.query(`select id,app_user_id,status from app_private.link_requests
      where token_hash=$1 and expires_at>now()`,[hash(token)])).rows[0];
    if(!r) throw new ApiError(410,'Permintaan sudah kedaluwarsa. Mulai ulang dari APK.'); return r;
  }
  async completeLink(token, webUserId) {
    return this.tx(async c=> {
      const r=(await c.query('select * from app_private.link_requests where token_hash=$1 and expires_at>now() for update',[hash(token)])).rows[0];
      if(!r) throw new ApiError(410,'Permintaan sudah kedaluwarsa.');
      if(r.status==='completed') {
        if(r.web_user_id!==webUserId) throw new ApiError(409,'Permintaan telah digunakan akun lain.');
        return {success:true};
      }
      try { await c.query('insert into app_private.premium_links(app_user_id,web_user_id) values($1,$2)',[r.app_user_id,webUserId]); }
      catch(e) { if(e.code==='23505') throw new ApiError(409,'Akun web atau APK sudah dihubungkan.'); throw e; }
      await c.query(`update app_private.link_requests set status='completed',web_user_id=$1 where id=$2`,[webUserId,r.id]);
      await c.query(`insert into app_private.notifications(id,user_id,event_key,title,message,type)
        values($1,$2,$3,'Premium web terhubung','Status premium web sekarang dapat digunakan di APK.','system')`,[randomUUID(),r.app_user_id,`link:${r.id}`]);
      await this.audit(c,r.app_user_id,'premium.link',r.id,{web_user_id:webUserId}); return {success:true};
    });
  }
  async links() { return (await this.pool.query('select * from app_private.premium_links order by linked_at desc limit 100')).rows; }
  async stats() { return (await this.pool.query(`select
    (select count(*)::int from app_private.premium_requests where status='pending') as pending_requests,
    (select count(*)::int from app_private.announcements where status='published') as active_announcements,
    (select count(*)::int from app_private.premium_links) as premium_links`)).rows[0]; }
  async subscriptions(userId, body) {
    const items=body.data;
    if(!Array.isArray(items)||items.length>500)throw new ApiError(400,'Maksimal 500 langganan komik.');
    const sources=['kiryuu','komiku','sekte','doujindesu'];
    for(const item of items)if(!sources.includes(item.source)||typeof item.slug!=='string'||!/^[-a-zA-Z0-9_]{1,200}$/.test(item.slug))throw new ApiError(400,'Komik tidak valid.');
    return this.tx(async c=> {
      await c.query('select pg_advisory_xact_lock(hashtextextended($1,0))',[`subscriptions:${userId}`]);
      for(const item of items) {
        await c.query('insert into app_private.comic_state(source,slug) values($1,$2) on conflict do nothing',[item.source,item.slug]);
        await c.query('insert into app_private.comic_subscriptions(user_id,source,slug) values($1,$2,$3) on conflict do nothing',[userId,item.source,item.slug]);
      }
      await c.query(`delete from app_private.comic_subscriptions s where user_id=$1 and not exists(
        select 1 from jsonb_to_recordset($2::jsonb) as desired(source text,slug text)
        where desired.source=s.source and desired.slug=s.slug)`,[userId,JSON.stringify(items)]);
      return {success:true};
    });
  }
}
