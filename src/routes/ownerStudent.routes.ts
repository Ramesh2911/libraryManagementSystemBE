import { Router } from 'express';
import {
  sendStudentMobileOtp,
  verifyStudentMobileOtp,
  verifyStudentMobileOtpById,
  uploadStudentIdProofHandler,
  createOwnerStudent,
  sendPasswordSetupLink,
} from '../controllers/ownerStudent.controller';
import {
  listStudents,
  searchStudentSuggestions,
  exportStudents,
  getStudentFormConfig,
  getStudentProfile,
  getStudentPayments,
  getStudentHistory,
  updateStudentDetails,
  transferStudentSeat,
  changeStudentLifecycle,
} from '../controllers/ownerStudentList.controller';
import { authenticateToken, requireRole, requireModule } from '../middleware/auth.middleware';

const router = Router();

router.use(authenticateToken);
router.use(requireRole(['OWNER', 'COORDINATOR']));
router.use(requireModule('students'));

// Static paths first (must precede /:studentId)
router.get('/search-suggestions', searchStudentSuggestions);
router.get('/export', exportStudents);
router.get('/form-config', getStudentFormConfig);

// All Students screen + Student Profile tabs
router.get('/', listStudents);
router.get('/:studentId', getStudentProfile);
router.get('/:studentId/payments', getStudentPayments);
router.get('/:studentId/history', getStudentHistory);
router.patch('/:studentId', updateStudentDetails);
router.post('/:studentId/seat-transfers', transferStudentSeat);
router.patch('/:studentId/lifecycle', changeStudentLifecycle);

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
