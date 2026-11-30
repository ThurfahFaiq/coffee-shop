import { Router } from 'express';
import { getCurrentUser, register, login } from '../controllers/authController';
import { verifyToken } from '../middlewares/authMiddleware';

const router = Router();

// Endpoint: POST /api/auth/register
router.post('/register', register);

// Endpoint: POST /api/auth/login
router.post('/login', login);
router.get('/me', verifyToken, getCurrentUser);

export default router;