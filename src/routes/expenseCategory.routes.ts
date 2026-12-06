import { Router } from 'express';
import {
  getExpenseCategories,
  createExpenseCategory,
  deleteExpenseCategory,
} from '../controllers/expenseCategory.controller';
import { authenticateToken, requireRole, requireModule } from '../middleware/auth.middleware';

const router = Router();

router.use(authenticateToken);
router.use(requireRole(['OWNER', 'COORDINATOR']));
router.use(requireModule('expenses'));

router.get('/', getExpenseCategories);
router.post('/', createExpenseCategory);
router.delete('/:id', deleteExpenseCategory);

export default router;
