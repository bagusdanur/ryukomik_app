import pg from 'pg';
import { readFile } from 'node:fs/promises';
if(!process.env.APP_DATABASE_URL) throw new Error('APP_DATABASE_URL required');
const c=new pg.Client({connectionString:process.env.APP_DATABASE_URL});
try { await c.connect(); await c.query(await readFile(new URL('../schema.sql',import.meta.url),'utf8')); console.log('App schema ready'); }
finally { await c.end(); }
