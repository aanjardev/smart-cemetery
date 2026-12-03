import type { RequestHandler } from 'express';
import type pg from 'pg';
import { jwtVerify } from 'jose';
import { ApiError } from './public-service.ts';

export type Identity = { id: string; authUserId: string; email: string; fullName: string; role: 'user' | 'officer' | 'admin' };
export type AuthConfig = { issuer: string; audience: string; secret: string };
const uuid = /^[0-9a-f]{8}-[0-9a-f]{4}-[1-8][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i;

export async function verifyIdentity(token: string, config: AuthConfig) {
  try {
    const { payload } = await jwtVerify(token, new TextEncoder().encode(config.secret), {
      algorithms: ['HS256'], issuer: config.issuer, audience: config.audience,
      requiredClaims: ['exp', 'iat', 'sub', 'email', 'role'],
    });
    if (!payload.sub || !uuid.test(payload.sub) || payload.role !== 'authenticated' ||
        typeof payload.email !== 'string' || payload.email.length > 254 || !/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(payload.email)) throw new Error();
    return { id: payload.sub, email: payload.email };
  } catch {
    throw new ApiError(401, 'UNAUTHORIZED', 'Session tidak valid atau sudah kedaluwarsa. Silakan login kembali.');
  }
}

export function authenticate(pool: pg.Pool, config?: AuthConfig): RequestHandler {
  return async (req, res, next) => {
    try {
      if (!config) throw new ApiError(503, 'TEMPORARILY_UNAVAILABLE', 'Autentikasi lokal belum dikonfigurasi.');
      const match = /^Bearer ([^\s]+)$/.exec(req.headers.authorization ?? '');
      if (!match || match[1]!.length > 8192) throw new ApiError(401, 'UNAUTHORIZED', 'Login diperlukan.');
      const auth = await verifyIdentity(match[1]!, config);
      // Only signed identity fields are used; user_metadata never grants a role.
      try {
        await pool.query(`INSERT INTO users(auth_user_id,email,full_name,role)
          VALUES ($1,$2,$2,'user') ON CONFLICT(auth_user_id) DO NOTHING`, [auth.id, auth.email]);
      } catch (error) {
        if ((error as { code?: string }).code === '23505') throw new ApiError(403, 'FORBIDDEN', 'Email profile telah digunakan. Hubungi admin lokal.');
        throw error;
      }
      const result = await pool.query(`SELECT id, auth_user_id AS "authUserId", email,
        full_name AS "fullName", role, is_active AS active FROM users WHERE auth_user_id=$1`, [auth.id]);
      const profile = result.rows[0];
      if (!profile?.active) throw new ApiError(403, 'FORBIDDEN', 'Profile tidak aktif.');
      const { active: _, ...identity } = profile;
      res.locals.identity = identity as Identity;
      next();
    } catch (error) { next(error); }
  };
}

export function requireRole(identity: Identity, ...roles: Identity['role'][]) {
  if (!roles.includes(identity.role)) throw new ApiError(403, 'FORBIDDEN', 'Role tidak memiliki akses.');
}

export async function requireAssignment(db: Pick<pg.Pool, 'query'>, identity: Identity, cemeteryId: string) {
  requireRole(identity, 'officer', 'admin');
  const result = await db.query(`SELECT 1 FROM cemetery_assignments a JOIN cemeteries c ON c.id=a.cemetery_id
    WHERE a.user_id=$1 AND a.cemetery_id=$2 AND a.is_active AND c.is_active`, [identity.id, cemeteryId]);
  if (!result.rowCount) throw new ApiError(403, 'FORBIDDEN', 'TPU di luar penugasan aktif.');
}
