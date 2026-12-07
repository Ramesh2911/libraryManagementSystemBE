import { Router } from 'express';
import {
  createAdmission,
  cancelAdmission,
  submitAdmissionPayment,
  getAdmissionById,
} from '../controllers/admission.controller';
import { authenticateToken, requireRole, requireModule } from '../middleware/auth.middleware';

const router = Router();

router.use(authenticateToken);

// New Admission flow (doc: SmartLibrary New Admission API)
router.post('/', requireRole(['OWNER', 'COORDINATOR']), requireModule('admissions'), createAdmission);
router.get('/:id', requireRole(['OWNER', 'COORDINATOR']), requireModule('admissions'), getAdmissionById);
router.post('/:id/payments', requireRole(['OWNER', 'COORDINATOR']), requireModule('admissions'), submitAdmissionPayment);
router.post('/:id/cancel', requireRole(['OWNER', 'COORDINATOR']), requireModule('admissions'), cancelAdmission);

export default router;
