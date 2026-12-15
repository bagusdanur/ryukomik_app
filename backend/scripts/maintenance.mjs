import pg from 'pg';
const pool=new pg.Pool({connectionString:process.env.APP_DATABASE_URL,max:1});
const c=await pool.connect();
try {
  await c.query('begin');
  // Keep decisions/audit; only expire sensitive evidence after 90 days.
  await c.query("update app_private.premium_requests set proof=null,proof_mime=null where status<>'pending' and reviewed_at<now()-interval '90 days' and proof is not null");
  await c.query("delete from app_private.link_requests where expires_at<now()-interval '30 days'");
  await c.query("delete from app_private.notification_reads r where not exists(select 1 from app_private.notifications n where n.id::text=r.notification_id) and not exists(select 1 from app_private.announcements a where 'announcement_'||a.id::text=r.notification_id)");
  await c.query('commit');console.log('App maintenance complete');
}catch(e){await c.query('rollback');throw e;}finally{c.release();await pool.end();}
