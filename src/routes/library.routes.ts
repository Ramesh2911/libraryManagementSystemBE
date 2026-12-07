import { Router } from 'express';
import {
  getLibraries,
  deleteLibrary,
} from '../controllers/library.controller';
import {
  getLibraryById,
  createLibraryExtended,
  updateLibrary,
  getOperation,
  putOperation,
  getPricing,
  putPricing,
  getSetupSummary,
  postSetupComplete,
} from '../controllers/librarySetup.controller';
import { authenticateToken, requireRole, requireModule } from '../middleware/auth.middleware';
import {
  getFloorsForAdmission,
  getRoomTypesForFloor,
  getRoomsForFloorAndType,
  getSeatChart,
  getSeatDetails,
  getMembershipPlans,
} from '../controllers/admissionFlow.controller';

const router = Router();

// Only OWNER and COORDINATOR can manage libraries
router.use(authenticateToken);

// New Admission flow reads (doc: SmartLibrary New Admission API) — admissions
// module scope, registered before the setup-scoped middleware below.
router.get('/:libraryId/floors', requireRole(['OWNER', 'COORDINATOR']), requireModule('admissions'), getFloorsForAdmission);
router.get('/:libraryId/floors/:floorId/room-types', requireRole(['OWNER', 'COORDINATOR']), requireModule('admissions'), getRoomTypesForFloor);
router.get('/:libraryId/floors/:floorId/rooms', requireRole(['OWNER', 'COORDINATOR']), requireModule('admissions'), getRoomsForFloorAndType);
router.get('/:libraryId/rooms/:roomId/seat-chart', requireRole(['OWNER', 'COORDINATOR']), requireModule('admissions'), getSeatChart);
router.get('/:libraryId/seats/:seatId/details', requireRole(['OWNER', 'COORDINATOR']), requireModule('admissions'), getSeatDetails);
router.get('/:libraryId/membership-plans', requireRole(['OWNER', 'COORDINATOR']), requireModule('admissions'), getMembershipPlans);

router.use(requireRole(['OWNER', 'COORDINATOR']));
router.use(requireModule('setup'));

// Setup-scoped sub-resources (register before /:id to avoid conflicts is not needed - different paths)
router.get('/:id/operation', getOperation);
router.put('/:id/operation', putOperation);
router.get('/:id/room-type-pricing', getPricing);
router.put('/:id/room-type-pricing', putPricing);
router.get('/:id/setup', getSetupSummary);
router.post('/:id/setup/complete', postSetupComplete);

// Library CRUD
router.get('/', getLibraries);
router.post('/', createLibraryExtended);
router.get('/:id', getLibraryById);
router.patch('/:id', updateLibrary);
router.delete('/:id', deleteLibrary);

export default router;
