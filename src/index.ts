import express, { Request, Response } from 'express';
import cors from 'cors';
import helmet from 'helmet';
import rateLimit from 'express-rate-limit';
import dotenv from 'dotenv';
import fs from 'fs';
import path from 'path';
import { redis } from './config/redis';

dotenv.config();

const app = express();
const port = process.env.PORT || 3000;

// Render proxies all traffic (1 hop) — trust it so express-rate-limit
// sees the real client IP and does not throw ERR_ERL_UNEXPECTED_X_FORWARDED_FOR
app.set('trust proxy', 1);

// Global Middleware
app.use(helmet());
app.use(cors());
app.use(express.json());

// Rate Limiting
const limiter = rateLimit({
  windowMs: 15 * 60 * 1000, // 15 minutes
  max: 100, // limit each IP to 100 requests per windowMs
});
app.use(limiter);

import authRoutes from './routes/auth.routes';
import libraryRoutes from './routes/library.routes';
import feePlanRoutes from './routes/feePlan.routes';
import floorRoutes from './routes/floor.routes';
import roomTypeRoutes from './routes/roomType.routes';
import timeSlotRoutes from './routes/timeSlot.routes';
import readingRoomRoutes from './routes/readingRoom.routes';
import seatRoutes from './routes/seat.routes';
import studentRoutes from './routes/student.routes';
import admissionRoutes from './routes/admission.routes';
import paymentRoutes from './routes/payment.routes';
import depositRoutes from './routes/deposit.routes';
import attendanceRoutes from './routes/attendance.routes';
import lockerRoutes from './routes/locker.routes';
import visitorRoutes from './routes/visitor.routes';
import coordinatorRoutes from './routes/coordinator.routes';
import aiRoutes from './routes/ai.routes';
import adminRoutes from './routes/admin.routes';
import ownerSetupRoutes from './routes/ownerSetup.routes';
import dashboardRoutes from './routes/dashboard.routes';
import ownerAnalyticsRoutes from './routes/ownerAnalytics.routes';
import ownerStudentRoutes from './routes/ownerStudent.routes';
import ownerAdmissionRoutes from './routes/ownerAdmission.routes';
import ownerPaymentRoutes from './routes/ownerPayment.routes';
import ownerStudentRequestRoutes from './routes/ownerStudentRequest.routes';
import studentProfileRoutes from './routes/studentProfile.routes';
import adminAuthRoutes from './routes/adminAuth.routes';
import ownerHubsRoutes from './routes/ownerHubs.routes';
import offerRoutes from './routes/offer.routes';
import notificationRoutes from './routes/notification.routes';
import expenseRoutes from './routes/expense.routes';
import expenseCategoryRoutes from './routes/expenseCategory.routes';
import { swaggerUi, openapiSpec, swaggerUiOptions } from './swagger';
import './jobs/cron'; // Start cron jobs

// Uploaded files (student ID proof etc.)
app.use('/uploads', express.static(path.join(__dirname, '..', 'uploads')));

// v1 canonical mounts + legacy /api/* (backward compatible)
const mounts: Array<[string, import('express').Router]> = [
  ['/auth', authRoutes],
  ['/libraries', libraryRoutes],
  ['/fee-plans', feePlanRoutes],
  ['/floors', floorRoutes],
  ['/room-types', roomTypeRoutes],
  ['/time-slots', timeSlotRoutes],
  ['/reading-rooms', readingRoomRoutes],
  ['/seats', seatRoutes],
  ['/students', studentRoutes],
  ['/student', studentProfileRoutes], // doc path: /student/profile, /student/preferences, /student/register-profile
  ['/admin/auth', adminAuthRoutes], // doc path alias: /admin/auth/login (before /admin)
  ['/admissions', admissionRoutes],
  ['/payments', paymentRoutes],
  ['/deposits', depositRoutes],
  ['/attendance', attendanceRoutes],
  ['/lockers', lockerRoutes],
  ['/visitors', visitorRoutes],
  ['/coordinators', coordinatorRoutes],
  ['/ai', aiRoutes],
  ['/admin', adminRoutes],
  ['/owner/setup', ownerSetupRoutes],
  ['/owner/dashboard', dashboardRoutes],
  ['/owner/students', ownerStudentRoutes], // must mount before generic /owner
  ['/owner/admissions', ownerAdmissionRoutes], // must mount before generic /owner
  ['/owner/payments', ownerPaymentRoutes], // must mount before generic /owner
  ['/owner/student-requests', ownerStudentRequestRoutes], // must mount before generic /owner
  ['/owner/coordinators', coordinatorRoutes], // doc path alias: POST /owner/coordinators
  ['/owner/hubs', ownerHubsRoutes], // must mount before generic /owner
  ['/owner', ownerAnalyticsRoutes], // /owner/analytics/* + /owner/reading-rooms*
  ['/offers', offerRoutes],
  ['/notifications', notificationRoutes],
  ['/owner/notifications', notificationRoutes], // openapi stub aliases
  ['/expenses', expenseRoutes], // expense_management_api.md
  ['/expense-categories', expenseCategoryRoutes],
];
for (const [path, router] of mounts) {
  app.use(`/api/v1${path}`, router);
  app.use(`/api${path}`, router); // legacy
}

// Swagger UI
app.use('/api-docs', swaggerUi.serve, swaggerUi.setup(openapiSpec, swaggerUiOptions));
app.get('/openapi.yaml', (_req: Request, res: Response) => {
  res.type('yaml').send(fs.readFileSync(path.join(__dirname, '..', 'openapi.yaml'), 'utf8'));
});

// Health Check endpoint
app.get('/health', (req: Request, res: Response) => {
  res.json({
    status: 'ok',
    timestamp: new Date().toISOString(),
    redis: redis.status
  });
});

app.listen(port, () => {
  console.log(` Server running on port ${port}`);
});
