import { Request, Response, NextFunction } from 'express';
import jwt from 'jsonwebtoken';

/**
 * Parses Authorization header when present. Sets req.user/req.tenantId on
 * success; silently continues anonymous on missing/invalid token.
 * Used by POST /students/register which supports both authenticated
 * (owner/coordinator) and public (student self-registration) callers.
 */
export const optionalAuth = (req: Request, _res: Response, next: NextFunction) => {
  const authHeader = req.headers['authorization'];
  const token = authHeader && authHeader.split(' ')[1];
  if (!token) return next();

  try {
    const user = jwt.verify(token, process.env.JWT_SECRET!);
    req.user = user as any;
    req.tenantId = (user as any).tenant_id;
  } catch {
    // anonymous — ignore invalid token for public flow
  }
  next();
};
