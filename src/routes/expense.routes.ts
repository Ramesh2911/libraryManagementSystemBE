import { Router } from 'express';
import {
  createExpense,
  listExpenses,
  expenseSummary,
  getExpense,
  updateExpense,
  deleteExpense,
  uploadExpenseReceipt,
} from '../controllers/expense.controller';
import { authenticateToken, requireRole, requireModule } from '../middleware/auth.middleware';

const router = Router();

router.use(authenticateToken);
router.use(requireRole(['OWNER', 'COORDINATOR']));
router.use(requireModule('expenses'));

// static sub-path first, then /:id detail routes
router.get('/summary', expenseSummary);
router.post('/', createExpense);
router.get('/', listExpenses);
router.get('/:id', getExpense);
router.patch('/:id', updateExpense);
router.delete('/:id', deleteExpense);
router.post('/:id/receipt', uploadExpenseReceipt);

export default router;
