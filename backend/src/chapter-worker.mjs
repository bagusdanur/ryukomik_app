import pg from 'pg';
import { randomUUID } from 'node:crypto';
import { fileURLToPath } from 'node:url';
import { Store } from './store.mjs';

export async function pollChapters(store, fetcher=fetch) {
  // Keep one worker per DB active. Requests are sequential and capped.
  const lock=await store.pool.connect();
  const locked=(await lock.query("select pg_try_advisory_lock(hashtextextended('app-chapter-worker',0)) as locked")).rows[0].locked;
  if(!locked){lock.release();return;}
  try {
    const comics=(await store.pool.query(`select s.* from app_private.comic_state s where
      exists(select 1 from app_private.comic_subscriptions c where c.source=s.source and c.slug=s.slug)
      and (s.checked_at is null or s.checked_at<now()-interval '30 minutes')
      order by checked_at asc nulls first limit 10`)).rows;
    for(const comic of comics) {
      try {
        const r=await fetcher(`https://api.ryukomik.web.id/${comic.source}/detail/${encodeURIComponent(comic.slug)}`,{signal:AbortSignal.timeout(20000)});
        if(!r.ok)continue;
        const detail=(await r.json()).data;
        const chapters=detail?.chapters;
        if(!Array.isArray(chapters)||!chapters.length||typeof chapters[0].slug!=='string')continue;
        const latest=chapters[0].slug;
        await store.tx(async c=> {
          const state=(await c.query('select * from app_private.comic_state where source=$1 and slug=$2 for update',[comic.source,comic.slug])).rows[0];
          const oldIndex=chapters.findIndex(ch=>ch.slug===state.last_chapter);
          if(state.last_chapter && oldIndex>0) {
            // One event for the latest chapter, not the entire imported history.
            const subscribers=(await c.query(`select user_id from app_private.comic_subscriptions
              where source=$1 and slug=$2 and subscribed_at<=coalesce($3::timestamptz,now())`,[comic.source,comic.slug,state.checked_at])).rows;
            for(const subscriber of subscribers) await c.query(`insert into app_private.notifications(id,user_id,event_key,title,message,type,payload)
              values($1,$2,$3,$4,$5,'chapterUpdate',$6) on conflict(event_key) do nothing`,[
              randomUUID(),subscriber.user_id,`chapter:${subscriber.user_id}:${comic.source}:${latest}`,
              `Update Komik: ${String(detail.title??comic.slug).slice(0,150)}`,String(chapters[0].title??'Chapter terbaru').slice(0,500),
              {mangaSlug:comic.slug,mangaSource:comic.source,mangaTitle:String(detail.title??comic.slug),mangaImage:typeof detail.thumbnail==='string'?detail.thumbnail:'',chapterSlug:latest,chapterTitle:chapters[0].title},
            ]);
          }
          await c.query('update app_private.comic_state set last_chapter=$1,checked_at=now() where source=$2 and slug=$3',[latest,comic.source,comic.slug]);
        });
      } catch(e){console.error('Chapter poll failed:',e.code??e.name);}
    }
  } finally {await lock.query("select pg_advisory_unlock(hashtextextended('app-chapter-worker',0))");lock.release();}
}
if(process.argv[1]===fileURLToPath(import.meta.url)) {
  const pool=new pg.Pool({connectionString:process.env.APP_DATABASE_URL,max:3,statement_timeout:10000});
  try {await pollChapters(new Store(pool));}finally{await pool.end();}
}
