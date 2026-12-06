import { Router } from 'express';
import {
  listHubs,
  switchHub,
  getHubFloors,
  getHubFloorZones,
} from '../controllers/ownerDashboard.controller';
import { authenticateToken, requireRole } from '../middleware/auth.middleware';

const router = Router();

router.use(authenticateToken);
router.use(requireRole(['OWNER', 'COORDINATOR']));

// PUT /owner/hubs/switch before /:hubId params
router.put('/switch', switchHub);
router.get('/', listHubs);
router.get('/:hubId/floors', getHubFloors);
router.get('/:hubId/floors/:floorId/zones', getHubFloorZones);

export default router;
