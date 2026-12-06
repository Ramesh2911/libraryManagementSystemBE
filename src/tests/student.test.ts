import { Request, Response } from 'express';
import bcrypt from 'bcryptjs';
import { registerStudent, getStudents, updateStudent, deleteStudent } from '../controllers/student.controller';
import { getTenantPrisma, prisma } from '../config/prisma';
import { verifyOtp } from '../services/otp.service';
import { getVerification, consumeVerification } from '../services/studentVerification.service';
import { generateTokens, storeSession } from '../controllers/auth.controller';
import { createInAppNotification } from '../services/inAppNotification.service';

jest.mock('../config/prisma');
jest.mock('bcryptjs');
jest.mock('../services/otp.service');
jest.mock('../services/studentVerification.service');
jest.mock('../services/inAppNotification.service');
jest.mock('../controllers/auth.controller');

describe('Student Controller', () => {
  let mockRequest: Partial<Request>;
  let mockResponse: Partial<Response>;
  let jsonMock: jest.Mock;
  let statusMock: jest.Mock;
  let mockPrismaTenant: any;

  beforeEach(() => {
    jest.clearAllMocks();
    jsonMock = jest.fn();
    statusMock = jest.fn().mockReturnValue({ json: jsonMock });
    mockRequest = {
      tenantId: 'tenant-123',
      user: { role: 'OWNER', sub: 'owner-1' }, // authenticated owner → legacy create path
    };
    mockResponse = {
      json: jsonMock,
      status: statusMock,
    };
    
    mockPrismaTenant = {
      student: {
        create: jest.fn(),
        findMany: jest.fn(),
        findFirst: jest.fn(),
        findUnique: jest.fn(),
        update: jest.fn(),
      }
    };
    (getTenantPrisma as jest.Mock).mockReturnValue(mockPrismaTenant);
    (createInAppNotification as jest.Mock).mockResolvedValue(undefined);
  });

  describe('registerStudent', () => {
    it('should create a new student successfully', async () => {
      mockRequest.body = {
        name: 'John Doe',
        mobile: '1234567890',
        password: 'password123'
      };

      mockPrismaTenant.student.findFirst.mockResolvedValue(null); // No existing mobile
      (bcrypt.hash as jest.Mock).mockResolvedValue('hashedPassword');

      const mockCreatedStudent = {
        student_id: 'student-1',
        name: 'John Doe',
        mobile: '1234567890',
        status: 'active'
      };

      mockPrismaTenant.student.create.mockResolvedValue(mockCreatedStudent);

      await registerStudent(mockRequest as Request, mockResponse as Response);

      expect(mockPrismaTenant.student.findFirst).toHaveBeenCalledWith({
        where: { mobile: '1234567890' }
      });
      expect(bcrypt.hash).toHaveBeenCalledWith('password123', 10);
      expect(mockPrismaTenant.student.create).toHaveBeenCalledWith(expect.objectContaining({
        data: expect.objectContaining({
          tenant_id: 'tenant-123',
          name: 'John Doe',
          mobile: '1234567890',
          password: 'hashedPassword'
        })
      }));
      expect(statusMock).toHaveBeenCalledWith(201);
      expect(jsonMock).toHaveBeenCalledWith({ message: 'Student registered successfully', student: mockCreatedStudent });
    });

    it('should return 400 if mobile already exists', async () => {
      mockRequest.body = {
        name: 'John Doe',
        mobile: '1234567890',
        password: 'password123'
      };

      mockPrismaTenant.student.findFirst.mockResolvedValue({ student_id: 'existing-id' });

      await registerStudent(mockRequest as Request, mockResponse as Response);

      expect(statusMock).toHaveBeenCalledWith(400);
      expect(jsonMock).toHaveBeenCalledWith({ error: 'Student with this mobile already exists' });
    });
  });

  describe('registerStudent — public self-registration', () => {
    beforeEach(() => {
      mockRequest.user = undefined; // anonymous
      mockRequest.tenantId = undefined;
      (bcrypt.hash as jest.Mock).mockResolvedValue('hashedPassword');
      (generateTokens as jest.Mock).mockReturnValue({ accessToken: 'at', refreshToken: 'rt' });
      (storeSession as jest.Mock).mockResolvedValue(undefined);
      (prisma.owner.findUnique as jest.Mock).mockResolvedValue({ tenant_id: 'tenant-123' });
    });

    const validBody = {
      name: 'Rahim Ahmed',
      mobile: '9812345678',
      whatsappNumber: '9812345678',
      gender: 'MALE',
      address: '12 Park Street',
      password: 'Student123',
      otp: '123456',
      tenantId: 'tenant-123',
    };

    it('creates student and returns tokens on valid OTP', async () => {
      mockRequest.body = validBody;
      (verifyOtp as jest.Mock).mockResolvedValue({ ok: true, message: 'OTP verified' });
      mockPrismaTenant.student.findFirst.mockResolvedValue(null);
      mockPrismaTenant.student.create.mockResolvedValue({
        student_id: 's1',
        name: 'Rahim Ahmed',
        mobile: '9812345678',
        whatsapp_number: '9812345678',
        email: null,
        gender: 'MALE',
        address: '12 Park Street',
        status: 'active',
      });

      await registerStudent(mockRequest as Request, mockResponse as Response);

      expect(verifyOtp).toHaveBeenCalledWith('9812345678', '123456');
      expect(mockPrismaTenant.student.create).toHaveBeenCalledWith(
        expect.objectContaining({
          data: expect.objectContaining({
            tenant_id: 'tenant-123',
            gender: 'MALE',
            whatsapp_number: '9812345678',
            password_setup_required: false,
          }),
        })
      );
      expect(statusMock).toHaveBeenCalledWith(201);
      const body = jsonMock.mock.calls[0][0];
      expect(body.data.student.status).toBe('ACTIVE');
      expect(body.data.tokens).toEqual({ accessToken: 'at', refreshToken: 'rt' });
    });

    it('rejects duplicate mobile with 409', async () => {
      mockRequest.body = validBody;
      (verifyOtp as jest.Mock).mockResolvedValue({ ok: true, message: 'OTP verified' });
      mockPrismaTenant.student.findFirst.mockResolvedValue({ student_id: 'dup' });

      await registerStudent(mockRequest as Request, mockResponse as Response);

      expect(statusMock).toHaveBeenCalledWith(409);
      const body = jsonMock.mock.calls[0][0];
      expect(body.code).toBe('DUPLICATE_MOBILE');
    });

    it('rejects invalid OTP with 422', async () => {
      mockRequest.body = validBody;
      (verifyOtp as jest.Mock).mockResolvedValue({ ok: false, message: 'Invalid OTP', code: 'OTP_INVALID' });

      await registerStudent(mockRequest as Request, mockResponse as Response);

      expect(statusMock).toHaveBeenCalledWith(422);
      const body = jsonMock.mock.calls[0][0];
      expect(body.code).toBe('OTP_INVALID');
    });

    it('accepts verified verificationToken instead of otp', async () => {
      mockRequest.body = { ...validBody, otp: undefined, verificationToken: 'tok123' };
      (getVerification as jest.Mock).mockResolvedValue({
        verificationId: 'v1',
        phone: '9812345678',
        verified: true,
        purpose: 'student_self_register',
      });
      mockPrismaTenant.student.findFirst.mockResolvedValue(null);
      mockPrismaTenant.student.create.mockResolvedValue({
        student_id: 's2',
        name: 'Rahim Ahmed',
        mobile: '9812345678',
        whatsapp_number: '9812345678',
        email: null,
        gender: 'MALE',
        address: '12 Park Street',
        status: 'active',
      });

      await registerStudent(mockRequest as Request, mockResponse as Response);

      expect(getVerification).toHaveBeenCalledWith('tok123');
      expect(consumeVerification).toHaveBeenCalledWith('tok123');
      expect(statusMock).toHaveBeenCalledWith(201);
    });

    it('requires tenantId when multiple libraries exist', async () => {
      mockRequest.body = { ...validBody, tenantId: undefined };
      (verifyOtp as jest.Mock).mockResolvedValue({ ok: true, message: 'OTP verified' });
      (prisma.owner.findMany as jest.Mock).mockResolvedValue([{ tenant_id: 'a' }, { tenant_id: 'b' }]);

      await registerStudent(mockRequest as Request, mockResponse as Response);

      expect(statusMock).toHaveBeenCalledWith(400);
      const body = jsonMock.mock.calls[0][0];
      expect(body.code).toBe('LIBRARY_REQUIRED');
    });
  });

  describe('deleteStudent', () => {
    it('should prevent deleting student with active seat', async () => {
      mockRequest.params = { id: 'student-1' };
      mockPrismaTenant.student.findUnique.mockResolvedValue({
        student_id: 'student-1',
        seatAssignments: [{ assignment_id: '1' }] // Active seat assignment
      });

      await deleteStudent(mockRequest as Request, mockResponse as Response);

      expect(statusMock).toHaveBeenCalledWith(400);
      expect(jsonMock).toHaveBeenCalledWith(expect.objectContaining({ error: 'Cannot delete student holding an active seat. Vacate the seat first.' }));
    });

    it('should cancel student if no active seat', async () => {
      mockRequest.params = { id: 'student-1' };
      mockPrismaTenant.student.findUnique.mockResolvedValue({
        student_id: 'student-1',
        seatAssignments: []
      });

      mockPrismaTenant.student.update.mockResolvedValue({
        student_id: 'student-1',
        status: 'cancelled'
      });

      await deleteStudent(mockRequest as Request, mockResponse as Response);

      expect(mockPrismaTenant.student.update).toHaveBeenCalledWith({
        where: { student_id: 'student-1' },
        data: { status: 'cancelled' },
        select: { student_id: true, name: true, status: true }
      });
      expect(jsonMock).toHaveBeenCalledWith(expect.objectContaining({ message: 'Student deleted (cancelled) successfully' }));
    });
  });
});
