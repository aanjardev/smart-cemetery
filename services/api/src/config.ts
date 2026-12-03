export function readConfig(env: NodeJS.ProcessEnv = process.env) {
  const port = Number(env.PORT ?? 3000);
  if (!Number.isInteger(port) || port < 1 || port > 65535) {
    throw new Error('PORT harus berupa integer 1–65535.');
  }
  const databaseUrl = env.DATABASE_URL;
  if (!databaseUrl) throw new Error('DATABASE_URL wajib diisi.');
  const url = new URL(databaseUrl);
  if (!['postgres:', 'postgresql:'].includes(url.protocol)) {
    throw new Error('DATABASE_URL harus menggunakan PostgreSQL.');
  }
  const configured = [env.JWT_ISSUER, env.JWT_SECRET].filter(Boolean).length;
  if (configured === 1) throw new Error('JWT_ISSUER dan JWT_SECRET wajib diisi bersama.');
  const auth = configured === 2 ? {
    issuer: env.JWT_ISSUER!, audience: env.JWT_AUDIENCE ?? 'authenticated', secret: env.JWT_SECRET!,
  } : undefined;
  if (auth && (auth.secret.length < 32 || !['http:', 'https:'].includes(new URL(auth.issuer).protocol))) {
    throw new Error('Konfigurasi JWT lokal tidak valid.');
  }
  return { port, databaseUrl, auth };
}
