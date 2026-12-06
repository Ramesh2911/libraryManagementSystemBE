import { Router } from 'express';
import {
  getAnalyticsOverview,
  getReadingRoomsOverview,
  getBranchList,
  exportBalanceSheet,
  exportAnalytics,
} from '../controllers/ownerAnalytics.controller';
import { authenticateToken, requireRole, requireModule } from '../middleware/auth.middleware';

const router = Router();

router.use(authenticateToken);
router.use(requireRole(['OWNER', 'COORDINATOR']));
router.use(requireModule('analytics'));

// Analytics
router.get('/analytics', getAnalyticsOverview); // doc path alias for /analytics/overview
router.get('/analytics/overview', getAnalyticsOverview);
router.get('/analytics/export', exportAnalytics);

// All Reading Rooms
router.get('/reading-rooms/overview', getReadingRoomsOverview);
router.get('/reading-rooms/balance-sheet/export', exportBalanceSheet);
router.get('/reading-rooms', getBranchList);

export default router;
