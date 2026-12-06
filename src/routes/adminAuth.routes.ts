import { Router } from 'express';
import { superAdminLogin } from '../controllers/auth.controller';

const router = Router();

// Path alias: POST /admin/auth/login (same handler as POST /auth/admin/login)
router.post('/login', superAdminLogin);

export default router;
