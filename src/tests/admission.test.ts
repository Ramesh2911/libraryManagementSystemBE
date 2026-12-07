import { Request, Response } from 'express';
import {
  createAdmission,
  cancelAdmission,
  submitAdmissionPayment,
  getAdmissionById,
} from '../controllers/admission.controller';
import { prisma } from '../config/prisma';

jest.mock('../config/redis', () => {
  const redis = {
    get: jest.fn(async () => null),
    set: jest.fn(async () => 'OK'),
    del: jest.fn(async () => 1),
  };
  return { __esModule: true, redis };
});

const STUDENT = '550e8400-e29b-41d4-a716-446655440000';
const LIBRARY = '11111111-2222-3333-4444-555555555555';
const FLOOR = '22222222-2222-3333-4444-555555555555';
const ROOM = '33333333-2222-3333-4444-555555555555';
const SEAT = '44444444-2222-3333-4444-555555555555';
const PLAN = '55555555-2222-3333-4444-555555555555';

const planRow = {
  plan_id: PLAN,
  library_id: LIBRARY,
  tenant_id: 't1',
  name: 'Monthly Basic',
  billing_period: 'MONTHLY',
  amount: 1500,
  admission_fee: 0,
  room_type_id: null,
  shift_type: null,
  duration_days: null,
  security_deposit: null,
  deposit_refundable: true,
  advance_amount: null,
  first_installment: null,
  status: 'active',
};

const seatRow = {
  seat_id: SEAT,
  room_id: ROOM,
  tenant_id: 't1',
  seat_number: 'A-1',
  status: 'ACTIVE',
};

describe('Admission Controller (New Admission flow)', () => {
  let mockRequest: Partial<Request>;
  let mockResponse: Partial<Response>;
  let jsonMock: jest.Mock;
  let statusMock: jest.Mock;

  beforeEach(() => {
    jsonMock = jest.fn();
    statusMock = jest.fn().mockReturnValue({ json: jsonMock });
    mockRequest = {
      tenantId: 't1',
      user: { sub: 'actor-1', role: 'OWNER' },
      params: {},
      query: {},
      body: {},
    };
    mockResponse = { json: jsonMock, status: statusMock };
    (prisma as any).$transaction.mockImplementation(async (callback: any) => callback(prisma));
  });

  function mockHierarchy() {
    (prisma.student.findUnique as jest.Mock).mockResolvedValue({
      student_id: STUDENT,
      name: 'Test Student',
      status: 'active',
      admissions: [],
    });
    (prisma.library.findUnique as jest.Mock).mockResolvedValue({ library_id: LIBRARY, name: 'Lib' });
    (prisma.floor.findUnique as jest.Mock).mockResolvedValue({ floor_id: FLOOR, library_id: LIBRARY, name: 'Ground Floor' });
    (prisma.readingRoom.findUnique as jest.Mock).mockResolvedValue({
      room_id: ROOM,
      library_id: LIBRARY,
      floor_id: FLOOR,
      room_type_id: null,
      name: 'Room 101',
      type: 'READING',
      floor: { floor_id: FLOOR, name: 'Ground Floor' },
      roomType: null,
    });
    (prisma.seat.findUnique as jest.Mock).mockResolvedValue(seatRow);
    (prisma.seat.findMany as jest.Mock).mockResolvedValue([seatRow]);
    (prisma.feePlan.findUnique as jest.Mock).mockResolvedValue(planRow);
    (prisma.roomTypePricing.findUnique as jest.Mock).mockResolvedValue(null);
    (prisma.timeSlot.findMany as jest.Mock).mockResolvedValue([
      { slot_id: 'slot-fd', library_id: LIBRARY, name: 'Full Day', code: 'FULL_DAY', start_time: '08:00', end_time: '21:00', status: 'active' },
      { slot_id: 'slot-am', library_id: LIBRARY, name: 'Morning', code: 'MORNING', start_time: '08:00', end_time: '13:00', status: 'active' },
      { slot_id: 'slot-pm', library_id: LIBRARY, name: 'Evening', code: 'EVENING', start_time: '14:00', end_time: '19:00', status: 'active' },
    ]);
    (prisma.seatAssignment.findMany as jest.Mock).mockResolvedValue([]);
    (prisma.seatAssignment.findFirst as jest.Mock).mockResolvedValue(null);
    (prisma.admission.create as jest.Mock).mockResolvedValue({ admission_id: 'adm-1' });
    (prisma.seatAssignment.create as jest.Mock).mockResolvedValue({ assignment_id: 'as-1' });
  }

  describe('createAdmission (API 7)', () => {
    const body = {
      studentId: STUDENT,
      libraryId: LIBRARY,
      floorId: FLOOR,
      roomId: ROOM,
      seatId: SEAT,
      membershipPlanId: PLAN,
      timeSlot: 'FULL_DAY',
      startDate: '2026-12-10',
    };

    it('creates a PENDING_PAYMENT admission with server-side payment summary', async () => {
      mockHierarchy();
      mockRequest.body = body;

      await createAdmission(mockRequest as Request, mockResponse as Response);

      expect(statusMock).toHaveBeenCalledWith(201);
      const payload = jsonMock.mock.calls[0][0];
      expect(payload.data.admissionStatus).toBe('PENDING_PAYMENT');
      expect(payload.data.admissionId).toBe('adm-1');
      expect(payload.data.student).toEqual({ studentId: STUDENT, studentName: 'Test Student' });
      expect(payload.data.allocation.endDate).toBe('2027-01-08'); // inclusive 30-day plan
      expect(payload.data.paymentSummary).toEqual(
        expect.objectContaining({
          currency: 'INR',
          totalMembershipPrice: 1500,
          firstInstallment: 1500,
          totalPayableNow: 1500,
          remainingMembershipBalance: 0,
        })
      );
      expect(payload.data.seatHold.holdId).toBeTruthy();
      expect(prisma.admission.create).toHaveBeenCalled();
      expect(prisma.seatAssignment.create).toHaveBeenCalledWith(
        expect.objectContaining({ data: expect.objectContaining({ status: 'PENDING', slot_id: 'slot-fd' }) })
      );
    });

    it('returns 400 VALIDATION_ERROR on missing fields', async () => {
      mockRequest.body = { studentId: 'nope' };
      await createAdmission(mockRequest as Request, mockResponse as Response);
      expect(statusMock).toHaveBeenCalledWith(400);
      expect(jsonMock.mock.calls[0][0].code).toBe('VALIDATION_ERROR');
    });

    it('returns 404 STUDENT_NOT_FOUND when student is missing', async () => {
      mockHierarchy();
      (prisma.student.findUnique as jest.Mock).mockResolvedValue(null);
      mockRequest.body = body;
      await createAdmission(mockRequest as Request, mockResponse as Response);
      expect(statusMock).toHaveBeenCalledWith(404);
      expect(jsonMock.mock.calls[0][0].code).toBe('STUDENT_NOT_FOUND');
    });

    it('returns 409 SEAT_NOT_AVAILABLE when seat/session is blocked', async () => {
      mockHierarchy();
      (prisma.seatAssignment.findMany as jest.Mock).mockResolvedValue([
        {
          assignment_id: 'as-x',
          status: 'ACTIVE',
          student_id: 'other',
          seat_id: SEAT,
          start_at: new Date('2026-12-10T00:00:00Z'),
          end_at: new Date('2026-12-15T00:00:00Z'),
          timeSlot: { code: 'FULL_DAY', name: 'Full Day' },
          student: { student_id: 'other', name: 'Other' },
          admission: { feePlan: { name: 'Old Plan' } },
        },
      ]);
      mockRequest.body = body;
      await createAdmission(mockRequest as Request, mockResponse as Response);
      expect(statusMock).toHaveBeenCalledWith(409);
      expect(jsonMock.mock.calls[0][0].code).toBe('SEAT_NOT_AVAILABLE');
      expect(prisma.admission.create).not.toHaveBeenCalled();
    });

    it('returns 422 when HALF_DAY has no session', async () => {
      mockHierarchy();
      mockRequest.body = { ...body, timeSlot: 'HALF_DAY' };
      await createAdmission(mockRequest as Request, mockResponse as Response);
      expect(statusMock).toHaveBeenCalledWith(422);
      expect(jsonMock.mock.calls[0][0].code).toBe('BUSINESS_RULE_VIOLATION');
    });
  });

  describe('submitAdmissionPayment (API 8)', () => {
    const admissionRow = {
      admission_id: 'adm-1',
      student_id: STUDENT,
      status: 'PENDING_PAYMENT',
      student: { student_id: STUDENT, name: 'Test Student' },
      feePlan: planRow,
      payments: [],
      seatAssignments: [{ seat_id: SEAT }],
    };

    function mockPricingAndReceipt() {
      (prisma.seatAssignment.findFirst as jest.Mock).mockResolvedValue({
        seat: { room: { room_type_id: null, library_id: LIBRARY } },
      });
      (prisma.payment.count as jest.Mock).mockResolvedValue(0);
      (prisma.admission.update as jest.Mock).mockResolvedValue({ status: 'ACTIVE' });
      (prisma.seatAssignment.updateMany as jest.Mock).mockResolvedValue({ count: 1 });
      (prisma.payment.create as jest.Mock).mockResolvedValue({
        payment_id: 'pay-1',
        amount: 1500,
        receipt_number: 'SL-2026-000001',
        createdAt: new Date('2026-12-07T10:00:00Z'),
      });
    }

    it('records full CASH payment, activates admission and returns receipt', async () => {
      (prisma.admission.findUnique as jest.Mock).mockResolvedValue(admissionRow);
      mockPricingAndReceipt();
      mockRequest.params = { id: 'adm-1' };
      mockRequest.body = { paymentMethod: 'CASH', amountReceived: 1500, currency: 'INR' };

      await submitAdmissionPayment(mockRequest as Request, mockResponse as Response);

      expect(statusMock).toHaveBeenCalledWith(201);
      const data = jsonMock.mock.calls[0][0].data;
      expect(data.paymentStatus).toBe('PAID');
      expect(data.admissionStatus).toBe('ACTIVE');
      expect(data.receiptNumber).toBe('SL-2026-000001');
      expect(data.remainingAmount).toBe(0);
      expect(prisma.admission.update).toHaveBeenCalled();
      expect(prisma.seatAssignment.updateMany).toHaveBeenCalled();
    });

    it('rejects ONLINE payments as not available yet', async () => {
      mockRequest.params = { id: 'adm-1' };
      mockRequest.body = { paymentMethod: 'ONLINE', amount: 1500 };
      await submitAdmissionPayment(mockRequest as Request, mockResponse as Response);
      expect(statusMock).toHaveBeenCalledWith(400);
      expect(jsonMock.mock.calls[0][0].code).toBe('ONLINE_PAYMENT_NOT_AVAILABLE');
    });

    it('rejects amounts above the outstanding balance', async () => {
      (prisma.admission.findUnique as jest.Mock).mockResolvedValue(admissionRow);
      mockPricingAndReceipt();
      mockRequest.params = { id: 'adm-1' };
      mockRequest.body = { paymentMethod: 'CASH', amountReceived: 99999 };
      await submitAdmissionPayment(mockRequest as Request, mockResponse as Response);
      expect(statusMock).toHaveBeenCalledWith(400);
      expect(prisma.payment.create).not.toHaveBeenCalled();
    });

    it('returns the same payment for an idempotency key replay', async () => {
      (prisma.admission.findUnique as jest.Mock).mockResolvedValue(admissionRow);
      (prisma.payment.findUnique as jest.Mock).mockResolvedValue({
        payment_id: 'pay-1',
        amount: 1500,
        status: 'SUCCESS',
        receipt_number: 'SL-2026-000001',
        createdAt: new Date('2026-12-07T10:00:00Z'),
      });
      mockRequest.params = { id: 'adm-1' };
      mockRequest.body = { paymentMethod: 'CASH', amountReceived: 1500, idempotencyKey: 'key-1' };

      await submitAdmissionPayment(mockRequest as Request, mockResponse as Response);

      expect(statusMock).toHaveBeenCalledWith(200);
      expect(jsonMock.mock.calls[0][0].data.paymentId).toBe('pay-1');
      expect(prisma.payment.create).not.toHaveBeenCalled();
    });
  });

  describe('getAdmissionById (API 9)', () => {
    it('returns the authoritative admission + payment state', async () => {
      (prisma.admission.findUnique as jest.Mock).mockResolvedValue({
        admission_id: 'adm-1',
        student_id: STUDENT,
        status: 'ACTIVE',
        start_date: new Date('2026-12-10T00:00:00Z'),
        end_date: new Date('2027-01-08T00:00:00Z'),
        student: { student_id: STUDENT, name: 'Test Student' },
        feePlan: planRow,
        payments: [
          {
            payment_id: 'pay-1',
            method: 'CASH',
            status: 'SUCCESS',
            amount: 1500,
            receipt_number: 'SL-2026-000001',
            createdAt: new Date('2026-12-07T10:00:00Z'),
          },
        ],
        seatAssignments: [
          {
            timeSlot: { code: 'FULL_DAY', name: 'Full Day' },
            seat: {
              seat_number: 'A-1',
              room: {
                name: 'Room 101',
                type: 'READING',
                library_id: LIBRARY,
                room_type_id: null,
                library: { name: 'SmartLibrary Main' },
                floor: { name: 'Ground Floor' },
                roomType: null,
              },
            },
          },
        ],
      });
      (prisma.roomTypePricing.findUnique as jest.Mock).mockResolvedValue(null);
      mockRequest.params = { id: 'adm-1' };

      await getAdmissionById(mockRequest as Request, mockResponse as Response);

      expect(statusMock).toHaveBeenCalledWith(200);
      const data = jsonMock.mock.calls[0][0].data;
      expect(data.admissionStatus).toBe('ACTIVE');
      expect(data.seatNumber).toBe('A-1');
      expect(data.timeSlot).toBe('FULL_DAY');
      expect(data.payment.paymentStatus).toBe('PAID');
      expect(data.payment.receiptNumber).toBe('SL-2026-000001');
      expect(data.libraryName).toBe('SmartLibrary Main');
    });

    it('returns 404 when admission is missing', async () => {
      (prisma.admission.findUnique as jest.Mock).mockResolvedValue(null);
      mockRequest.params = { id: 'missing' };
      await getAdmissionById(mockRequest as Request, mockResponse as Response);
      expect(statusMock).toHaveBeenCalledWith(404);
      expect(jsonMock.mock.calls[0][0].code).toBe('ADMISSION_NOT_FOUND');
    });
  });

  describe('cancelAdmission', () => {
    it('cancels an ACTIVE admission and closes assignments', async () => {
      mockRequest.params = { id: 'adm-1' };
      mockRequest.body = { cancellation_reason: 'Completed course' };
      (prisma.admission.findUnique as jest.Mock).mockResolvedValue({ admission_id: 'adm-1', status: 'ACTIVE' });
      (prisma.admission.update as jest.Mock).mockResolvedValue({ admission_id: 'adm-1', status: 'CANCELLED' });
      (prisma.seatAssignment.findMany as jest.Mock).mockResolvedValue([{ assignment_id: 'as-1' }]);
      (prisma.seatAssignment.update as jest.Mock).mockResolvedValue({});
      (prisma.feeObligation.updateMany as jest.Mock).mockResolvedValue({ count: 0 });

      await cancelAdmission(mockRequest as Request, mockResponse as Response);

      expect(jsonMock).toHaveBeenCalledWith(expect.objectContaining({ message: 'Admission cancelled successfully' }));
      expect(statusMock).not.toHaveBeenCalledWith(500);
    });
  });
});
