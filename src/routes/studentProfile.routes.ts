import { Router } from 'express';
import {
  getStudentProfile,
  updateStudentProfile,
  updateStudentPreferences,
  registerStudentProfileHandler,
} from '../controllers/studentProfile.controller';
import { authenticateToken, requireRole } from '../middleware/auth.middleware';

const router = Router();

router.use(authenticateToken);
router.use(requireRole(['STUDENT']));

// 1) POST /student/register-profile — first-time onboarding (multipart)
router.post('/register-profile', registerStudentProfileHandler);

// 2) GET /student/profile
router.get('/profile', getStudentProfile);

// 3) PUT /student/profile
router.put('/profile', updateStudentProfile);

// 4) PATCH /student/preferences
router.patch('/preferences', updateStudentPreferences);

export default router;
