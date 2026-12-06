import { Router } from 'express';
import {
  confirmPayment,
  getPaymentStatus,
  getPaymentReceipt,
} from '../controllers/ownerPayment.controller';
import { authenticateToken, requireRole, requireModule } from '../middleware/auth.middleware';

const router = Router();

router.use(authenticateToken);
router.use(requireRole(['OWNER', 'COORDINATOR']));
router.use(requireModule('payments'));

router.post('/:paymentId/confirm', confirmPayment);
router.get('/:paymentId/receipt', getPaymentReceipt);
router.get('/:paymentId', getPaymentStatus);

export default router;
