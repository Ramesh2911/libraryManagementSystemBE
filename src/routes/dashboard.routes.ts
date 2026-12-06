import { Router } from 'express';
import {
  getBusinessOverview,
  getRevenue,
  getSeatSummary,
} from '../controllers/dashboard.controller';
import {
  getDashboard,
  getDashboardSeats,
  getQuickActions,
} from '../controllers/ownerDashboard.controller';
import { getActiveOffers, recordOfferAction } from '../controllers/offer.controller';
import { authenticateToken, requireRole } from '../middleware/auth.middleware';

const router = Router();

router.use(authenticateToken);
router.use(requireRole(['OWNER', 'COORDINATOR']));

// Composed dashboard payload (doc 3.1/3.2)
router.get('/', getDashboard);

// Seat metrics (doc 6.1) — distinct from legacy /seats/summary
router.get('/seats', getDashboardSeats);

// Quick actions (doc 10)
router.get('/quick-actions', getQuickActions);

router.get('/business-overview', getBusinessOverview);
router.get('/revenue', getRevenue);

// Seat summary also exposed here for dashboard consumers that prefer this prefix
router.get('/seats/summary', getSeatSummary);

// Offer banner (dashboard mount)
router.get('/offers/active', getActiveOffers);
router.post('/offers/:id/action', recordOfferAction);

export default router;
