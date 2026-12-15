import { mkdir } from 'node:fs/promises';
import { execFile } from 'node:child_process';
import { promisify } from 'node:util';
process.umask(0o077);
const dir='/home/ryukomik/backups/ryukomik-app';
await mkdir(dir,{recursive:true,mode:0o700});
const url=new URL(process.env.APP_DATABASE_URL);
const env={...process.env,PGHOST:url.hostname,PGPORT:url.port||'5432',PGUSER:decodeURIComponent(url.username),
  PGPASSWORD:decodeURIComponent(url.password),PGDATABASE:url.pathname.slice(1)};
const path=`${dir}/app_${new Date().toISOString().replace(/[^0-9]/g,'')}.dump`;
await promisify(execFile)('pg_dump',['--format=custom',`--file=${path}`],{env});
console.log(path);
