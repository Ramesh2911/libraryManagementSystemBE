import { Router } from 'express';
import {
  getVisitors,
  createVisitor,
  updateVisitorStatus,
  getVisitorDetail,
  updateVisitor,
  deleteVisitor,
} from '../controllers/visitor.controller';
import { authenticateToken, requireRole, requireModule } from '../middleware/auth.middleware';

const router = Router();

router.use(authenticateToken);
router.use(requireRole(['OWNER', 'COORDINATOR']));
router.use(requireModule('visitors'));

router.get('/', getVisitors);
router.post('/', createVisitor);
// static sub-path first, then /:id detail routes
router.patch('/:id/status', updateVisitorStatus);
router.get('/:id', getVisitorDetail);
router.patch('/:id', updateVisitor);
router.delete('/:id', deleteVisitor);

export default router;
