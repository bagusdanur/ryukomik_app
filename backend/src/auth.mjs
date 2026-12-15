export class ApiError extends Error {
  constructor(status, message) { super(message); this.status = status; }
}

export async function verifiedUser(token, { url, key }, fetcher = fetch) {
  if (!token || token.length > 10000) throw new ApiError(401, 'Login diperlukan.');
  let response;
  try {
    response = await fetcher(`${url}/auth/v1/user`, {
      headers: { apikey: key, Authorization: `Bearer ${token}` },
      signal: AbortSignal.timeout(8000),
    });
  } catch { throw new ApiError(503, 'Layanan login tidak dapat dihubungi.'); }
  if (!response.ok) throw new ApiError(401, 'Sesi login tidak valid.');
  const user = await response.json();
  if (!/^[a-f0-9-]{36}$/i.test(user.id ?? '')) throw new ApiError(401, 'Sesi login tidak valid.');
  return user;
}

export async function verifiedAdmin(user, token, config) {
  const query = new URLSearchParams({ id: `eq.${user.id}`, select: 'role' });
  const response = await fetch(`${config.url}/rest/v1/profiles?${query}`, {
    headers: { apikey: config.key, Authorization: `Bearer ${token}` },
    signal: AbortSignal.timeout(8000),
  });
  if (!response.ok) throw new ApiError(503, 'Role admin gagal diperiksa.');
  const rows = await response.json();
  if (rows[0]?.role !== 'admin') throw new ApiError(403, 'Akses admin diperlukan.');
}

export function text(value, max, label) {
  if (typeof value !== 'string' || !value.trim() || value.trim().length > max) {
    throw new ApiError(400, `${label} tidak valid.`);
  }
  return value.trim();
}

export function uuid(value) {
  if (!/^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i.test(value ?? '')) {
    throw new ApiError(400, 'ID tidak valid.');
  }
  return value;
}

export function proofImage(value) {
  if (typeof value !== 'string' || value.length > 2800000 || !/^[A-Za-z0-9+/]+={0,2}$/.test(value)) {
    throw new ApiError(400, 'Bukti harus gambar JPG, PNG, atau WebP maksimal 2 MB.');
  }
  const bytes = Buffer.from(value, 'base64');
  if (bytes.length < 12 || bytes.length > 2097152 || bytes.toString('base64') !== value) {
    throw new ApiError(400, 'Bukti tidak valid atau terlalu besar.');
  }
  let mime;
  if (bytes.subarray(0,8).equals(Buffer.from([137,80,78,71,13,10,26,10]))) mime='image/png';
  if (bytes[0]===255 && bytes[1]===216 && bytes[2]===255) mime='image/jpeg';
  if (bytes.toString('ascii',0,4)==='RIFF' && bytes.toString('ascii',8,12)==='WEBP') mime='image/webp';
  if (!mime) throw new ApiError(400, 'Format bukti tidak didukung.');
  return { bytes, mime };
}
