import { Router } from 'express';
import {
  listStudentRequests,
  getStudentRequestDetails,
  approveStudentRequest,
  rejectStudentRequest,
  resolveStudentRequest,
  getStudentRequestHistory,
} from '../controllers/ownerStudentRequest.controller';
import { authenticateToken, requireRole, requireModule } from '../middleware/auth.middleware';

const router = Router();

router.use(authenticateToken);
router.use(requireRole(['OWNER', 'COORDINATOR']));
router.use(requireModule('students'));

router.get('/', listStudentRequests);
router.get('/:requestId/history', getStudentRequestHistory);
router.post('/:requestId/approve', approveStudentRequest);
router.post('/:requestId/reject', rejectStudentRequest);
router.post('/:requestId/resolve', resolveStudentRequest);
router.get('/:requestId', getStudentRequestDetails);

export default router;
