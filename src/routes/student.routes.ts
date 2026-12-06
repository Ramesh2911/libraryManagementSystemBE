import { Router } from 'express';
import { 
  registerStudent, 
  getStudents, 
  updateStudent, 
  deleteStudent 
} from '../controllers/student.controller';
import { authenticateToken, requireRole, requireModule } from '../middleware/auth.middleware';
import { optionalAuth } from '../middleware/optionalAuth';

const router = Router();

// Public self-registration OR authenticated owner/coordinator create
router.post('/register', optionalAuth, registerStudent);

router.use(authenticateToken);

router.get('/', requireRole(['OWNER', 'COORDINATOR']), requireModule('students'), getStudents);
router.patch('/:id', requireRole(['OWNER', 'COORDINATOR']), requireModule('students'), updateStudent);
router.delete('/:id', requireRole(['OWNER']), deleteStudent);

export default router;
