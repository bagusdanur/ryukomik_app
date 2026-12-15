const base='/api/app/v1';
const code=location.hash.slice(1)||sessionStorage.getItem('ryukomik_link_code');
if(code) sessionStorage.setItem('ryukomik_link_code',code);
history.replaceState(null,'',location.pathname);
let accessToken='';
const node=id=>document.getElementById(id);
async function post(path,body,token='') {
  const r=await fetch(base+path,{method:'POST',headers:{'Content-Type':'application/json',...(token?{Authorization:`Bearer ${token}`}:{})},body:JSON.stringify(body)});
  const data=await r.json(); if(!r.ok) throw new Error(data.error); return data;
}
async function preview() {
  try {
    const data=await post('/link/preview',{code});
    node('target').textContent=`Akun APK tujuan: ${data.app_user_id}`;
    node('check').disabled=data.status==='completed';
    if(data.status==='completed') { node('status').textContent='Akun sudah dihubungkan.';node('back').hidden=false; }
  } catch(e) {node('target').textContent=e.message;}
}
node('check').onclick=async()=> {
  node('confirm').disabled=true;
  try {
    const raw=localStorage.getItem('sb-wbjqfygiwtatqladzxji-auth-token');
    const session=raw?JSON.parse(raw):null;
    accessToken=session?.access_token??session?.currentSession?.access_token??'';
    if(!accessToken) throw new Error('Login di tab web dahulu, lalu periksa lagi.');
    // Display the account claimed by the existing web session. The server
    // independently verifies its token and entitlement when confirming.
    node('account').textContent=`Akun web: ${session.user?.email??session.currentSession?.user?.email??'akun login web'}`;
    node('confirm').disabled=false;
    node('status').textContent='Pastikan akun web dan akun APK tujuan sudah sesuai.';
  } catch(e) {node('status').textContent=e.message;}
};
node('confirm').onclick=async()=> {
  node('confirm').disabled=true;
  try {await post('/link/confirm',{code},accessToken);sessionStorage.removeItem('ryukomik_link_code');node('status').textContent='Premium web berhasil dihubungkan. Kembali ke APK untuk memperbarui status.';node('back').hidden=false;}
  catch(e) {node('status').textContent=e.message;node('confirm').disabled=false;}
};
preview();
