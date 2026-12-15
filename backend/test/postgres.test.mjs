import test from 'node:test';
import assert from 'node:assert/strict';
import { randomUUID } from 'node:crypto';
import { readFile } from 'node:fs/promises';
import pg from 'pg';
import { Store } from '../src/store.mjs';
import { createApi } from '../src/server.mjs';
import { ApiError } from '../src/auth.mjs';
import { pollChapters } from '../src/chapter-worker.mjs';

test('real PostgreSQL: notifications, approval races, linking, API authorization', {skip:!process.env.APP_TEST_DATABASE_URL}, async()=> {
  // This test may only run against the explicitly named disposable review DB.
  const connection=new URL(process.env.APP_TEST_DATABASE_URL);
  assert.equal(connection.pathname,'/ryukomik_app_review');
  const pool=new pg.Pool({connectionString:connection.href,max:4});
  const store=new Store(pool);
  let server;
  try {
    await pool.query(await readFile(new URL('../schema.sql',import.meta.url),'utf8'));
    await pool.query(`truncate app_private.notification_reads, app_private.notifications,app_private.announcements,
      app_private.premium_requests,app_private.premium_entitlements,app_private.premium_links,
      app_private.link_requests,app_private.audit,app_private.comic_subscriptions,app_private.comic_state restart identity`);
    const admin=randomUUID(),a=randomUUID(),b=randomUUID(),web=randomUUID();
    const published=await store.announcement(admin,{title:'Maintenance',message:'Info',status:'published',audience:'all'});
    const draft=await store.announcement(admin,{title:'Draft',message:'Private',status:'draft',audience:'all'});
    await store.announcement(admin,{title:'Members',message:'Login',status:'published',audience:'signed_in'});
    await pool.query(`insert into app_private.notifications values($1,$2,'test:user-a','Private A','Secret','system','{}',now())`,[randomUUID(),a]);
    assert.equal((await store.notifications(null)).data.length,1);
    const page=await store.notifications(a,null,1);
    assert.equal(page.data.length,1);assert.ok(page.next_cursor);
    assert.equal((await store.notifications(a,page.next_cursor,1)).data.length,1);
    assert.equal((await store.notifications(b)).data.some(n=>n.title==='Private A'),false);
    assert.equal((await store.notifications(a)).data.some(n=>n.id===`announcement_${draft.id}`),false);
    await store.markRead(a,{ids:[`announcement_${published.id}`]});
    assert.equal((await store.notifications(a)).data.find(n=>n.title==='Maintenance').isRead,true);
    assert.equal((await store.notifications(b)).data.find(n=>n.title==='Maintenance').isRead,false);
    assert.equal((await store.notifications(null,null,30,[`announcement_${published.id}`])).unread,0);
    await assert.rejects(()=>store.announcement(admin,{...published,title:'Overwrite',revision:0}),e=>e.status===409);

    const image=Buffer.concat([Buffer.from([137,80,78,71,13,10,26,10]),Buffer.alloc(8)]).toString('base64');
    const order=randomUUID();
    await store.request({id:a,email:'test@example.com'},{id:order,package_id:'manual_30',proof:image,amount:1,duration_days:999});
    assert.equal((await store.requests(a))[0].amount,10000);
    assert.equal((await store.requests(a))[0].duration_days,30);
    await store.request({id:a},{id:order,package_id:'manual_30',proof:image});
    assert.equal((await store.requests(a)).length,1);
    const decisions=await Promise.allSettled([store.review(admin,order,{action:'approve'}),store.review(admin,order,{action:'approve'})]);
    assert.equal(decisions.filter(v=>v.status==='fulfilled').length,1);
    const entitlement=await store.localPremium(a);
    const days=(new Date(entitlement.expires_at)-Date.now())/86400000;
    assert.ok(days>29.99 && days<30.01);
    assert.equal((await store.notifications(a)).data.filter(n=>n.title==='Premium aktif').length,1);
    const other=randomUUID();await store.request({id:b},{id:other,package_id:'manual_30',proof:image});
    await store.review(admin,other,{action:'reject',reason:'Mutasi tidak ditemukan'});
    assert.equal(await store.localPremium(b),null);
    const link=await store.beginLink(a,'https://ryukomik.my.id/api/app/v1');
    const code=link.url.split('#')[1];
    await store.completeLink(code,web);await store.completeLink(code,web);
    assert.equal(await store.linkedUser(a),web);
    const second=await store.beginLink(b,'https://ryukomik.my.id/api/app/v1');
    await assert.rejects(()=>store.completeLink(second.url.split('#')[1],web),e=>e.status===409);

    await store.subscriptions(a,{data:[{source:'kiryuu',slug:'test-comic'}]});
    const initial=(await pool.query('select subscribed_at from app_private.comic_subscriptions where user_id=$1',[a])).rows[0].subscribed_at;
    await store.subscriptions(a,{data:[{source:'kiryuu',slug:'test-comic'}]});
    assert.equal((await pool.query('select subscribed_at from app_private.comic_subscriptions where user_id=$1',[a])).rows[0].subscribed_at.getTime(),initial.getTime());
    let latest='chapter-1';
    const fakeFetch=async()=>({ok:true,json:async()=>({data:{title:'Test Comic',chapters:latest==='chapter-1'?[{slug:'chapter-1',title:'Chapter 1'}]:[{slug:'chapter-2',title:'Chapter 2'},{slug:'chapter-1',title:'Chapter 1'}]}})});
    await pollChapters(store,fakeFetch);
    assert.equal((await store.notifications(a)).data.filter(n=>n.type==='chapterUpdate').length,0);
    await pool.query("update app_private.comic_state set checked_at=now()-interval '31 minutes'");
    await pool.query("update app_private.comic_subscriptions set subscribed_at=now()-interval '1 hour'");
    latest='chapter-2';await pollChapters(store,fakeFetch);
    assert.equal((await store.notifications(a)).data.filter(n=>n.type==='chapterUpdate').length,1);
    await pool.query("update app_private.comic_state set checked_at=now()-interval '31 minutes'");
    await pollChapters(store,fakeFetch);
    assert.equal((await store.notifications(a)).data.filter(n=>n.type==='chapterUpdate').length,1);

    server=createApi({store,appAuth:{},webAuth:{},publicUrl:'http://127.0.0.1/api/app/v1',
      authenticate:async token=>{if(token!=='admin'&&token!=='user')throw new ApiError(401,'Login');return {id:token==='admin'?admin:b};},
      authorizeAdmin:async user=>{if(user.id!==admin)throw new ApiError(403,'Admin');}});
    await new Promise(resolve=>server.listen(0,'127.0.0.1',resolve));
    const base=`http://127.0.0.1:${server.address().port}/api/app/v1`;
    assert.equal((await fetch(base+'/admin/stats')).status,401);
    assert.equal((await fetch(base+'/admin/stats',{headers:{Authorization:'Bearer user'}})).status,403);
    assert.equal((await fetch(base+'/admin/stats',{headers:{Authorization:'Bearer admin'}})).status,200);
    assert.equal((await fetch(base+`/admin/premium/requests/${order}/proof`,{headers:{Authorization:'Bearer user'}})).status,403);
    assert.equal((await fetch(base+'/notifications',{headers:{Authorization:'Bearer invalid'}})).status,401);
    assert.equal((await fetch(base+'/config')).status,200);
  } finally {
    if(server)await new Promise(resolve=>server.close(resolve));
    await pool.end();
  }
});
