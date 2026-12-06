import { Router } from 'express';
import {
  getAdmissionConfiguration,
  getAdmissionRooms,
  getAdmissionSeatAvailability,
  quoteAdmissionFee,
  createOwnerAdmission,
  getAdmissionDetails,
} from '../controllers/ownerAdmission.controller';
import { createAdmissionPayment } from '../controllers/ownerPayment.controller';
import { authenticateToken, requireRole, requireModule } from '../middleware/auth.middleware';

const router = Router();

router.use(authenticateToken);
router.use(requireRole(['OWNER', 'COORDINATOR']));
router.use(requireModule('admissions'));

// New Admission screen
router.get('/configuration', getAdmissionConfiguration);
router.get('/rooms', getAdmissionRooms);
router.get('/seats', getAdmissionSeatAvailability);
router.post('/fee-quote', quoteAdmissionFee);

// Draft + seat reservation (idempotent), then details
router.post('/', createOwnerAdmission);
router.post('/:admissionId/payments', createAdmissionPayment);
router.get('/:admissionId', getAdmissionDetails);

export default router;
