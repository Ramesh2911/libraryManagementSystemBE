import { Router } from 'express';
import {
  sendStudentMobileOtp,
  verifyStudentMobileOtp,
  verifyStudentMobileOtpById,
  uploadStudentIdProofHandler,
  createOwnerStudent,
  sendPasswordSetupLink,
} from '../controllers/ownerStudent.controller';
import { authenticateToken, requireRole, requireModule } from '../middleware/auth.middleware';

const router = Router();

router.use(authenticateToken);
router.use(requireRole(['OWNER', 'COORDINATOR']));
router.use(requireModule('students'));

// Mobile verification (send + both verify variants)
router.post('/mobile-verifications', sendStudentMobileOtp);
router.post('/mobile-verifications/verify', verifyStudentMobileOtp);
router.post('/mobile-verifications/:verificationId/verify', verifyStudentMobileOtpById);

// Optional student ID proof upload
router.post('/uploads', uploadStudentIdProofHandler);

// Create student (verified mobile required)
router.post('/', createOwnerStudent);

// Password setup link (send / resend)
router.post('/:studentId/password-setup-link', sendPasswordSetupLink);

export default router;
