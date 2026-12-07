import { Request, Response } from 'express';
import {
  getFloorsForAdmission,
  getRoomTypesForFloor,
  getRoomsForFloorAndType,
  getSeatChart,
  getSeatDetails,
  getMembershipPlans,
} from '../controllers/admissionFlow.controller';
import { prisma } from '../config/prisma';

jest.mock('../config/redis', () => {
  const redis = {
    get: jest.fn(async () => null),
    set: jest.fn(async () => 'OK'),
    del: jest.fn(async () => 1),
  };
  return { __esModule: true, redis };
});

const LIBRARY = '11111111-2222-3333-4444-555555555555';
const FLOOR = '22222222-2222-3333-4444-555555555555';
const ROOM = '33333333-2222-3333-4444-555555555555';
const ROOM_TYPE = '66666666-2222-3333-4444-555555555555';
const SEAT = '44444444-2222-3333-4444-555555555555';

const slots = [
  { slot_id: 'slot-fd', library_id: LIBRARY, name: 'Full Day', code: 'FULL_DAY', start_time: '08:00', end_time: '21:00', status: 'active' },
  { slot_id: 'slot-am', library_id: LIBRARY, name: 'Morning', code: 'MORNING', start_time: '08:00', end_time: '13:00', status: 'active' },
  { slot_id: 'slot-pm', library_id: LIBRARY, name: 'Evening', code: 'EVENING', start_time: '14:00', end_time: '19:00', status: 'active' },
];

const seatRow = { seat_id: SEAT, room_id: ROOM, tenant_id: 't1', seat_number: 'A-1', status: 'ACTIVE' };

describe('Admission Flow reads (APIs 1-6)', () => {
  let mockRequest: Partial<Request>;
  let mockResponse: Partial<Response>;
  let jsonMock: jest.Mock;
  let statusMock: jest.Mock;

  beforeEach(() => {
    jsonMock = jest.fn();
    statusMock = jest.fn().mockReturnValue({ json: jsonMock });
    mockRequest = { tenantId: 't1', params: {}, query: {}, body: {} };
    mockResponse = { json: jsonMock, status: statusMock };
  });

  describe('getFloorsForAdmission (API 1)', () => {
    it('returns floors with floorId/floorName/floorNumber/status', async () => {
      (prisma.library.findUnique as jest.Mock).mockResolvedValue({ library_id: LIBRARY });
      (prisma.floor.findMany as jest.Mock).mockResolvedValue([
        { floor_id: FLOOR, name: 'Ground Floor', status: 'active' },
      ]);
      mockRequest.params = { libraryId: LIBRARY };

      await getFloorsForAdmission(mockRequest as Request, mockResponse as Response);

      expect(statusMock).toHaveBeenCalledWith(200);
      const items = jsonMock.mock.calls[0][0].data.items;
      expect(items[0]).toEqual({
        floorId: FLOOR,
        floorName: 'Ground Floor',
        floorNumber: 0,
        status: 'active',
      });
    });

    it('returns 404 for unknown library', async () => {
      (prisma.library.findUnique as jest.Mock).mockResolvedValue(null);
      mockRequest.params = { libraryId: LIBRARY };
      await getFloorsForAdmission(mockRequest as Request, mockResponse as Response);
      expect(statusMock).toHaveBeenCalledWith(404);
    });
  });

  describe('getRoomTypesForFloor (API 2)', () => {
    it('returns only room types that have rooms on the floor', async () => {
      (prisma.floor.findUnique as jest.Mock).mockResolvedValue({ floor_id: FLOOR, library_id: LIBRARY });
      (prisma.readingRoom.findMany as jest.Mock).mockResolvedValue([
        { room_id: 'r1', room_type_id: ROOM_TYPE, roomType: { room_type_id: ROOM_TYPE, name: 'AC' } },
        { room_id: 'r2', room_type_id: ROOM_TYPE, roomType: { room_type_id: ROOM_TYPE, name: 'AC' } },
        { room_id: 'r3', room_type_id: 'other', roomType: { room_type_id: 'other', name: 'Non-AC' } },
      ]);
      mockRequest.params = { libraryId: LIBRARY, floorId: FLOOR };

      await getRoomTypesForFloor(mockRequest as Request, mockResponse as Response);

      const items = jsonMock.mock.calls[0][0].data.items;
      expect(items).toHaveLength(2);
      expect(items[0]).toEqual({ roomTypeId: ROOM_TYPE, roomType: 'AC', displayName: 'AC', roomsCount: 2 });
      expect(items[1].roomsCount).toBe(1);
    });
  });

  describe('getRoomsForFloorAndType (API 3)', () => {
    it('returns rooms filtered by floor and room type with totalSeats', async () => {
      (prisma.floor.findUnique as jest.Mock).mockResolvedValue({ floor_id: FLOOR, library_id: LIBRARY });
      (prisma.readingRoom.findMany as jest.Mock).mockResolvedValue([
        {
          room_id: ROOM,
          name: 'Room 101',
          type: 'READING',
          room_type_id: ROOM_TYPE,
          roomType: { name: 'AC' },
          seats: [{ seat_id: 's1' }, { seat_id: 's2' }],
        },
      ]);
      mockRequest.params = { libraryId: LIBRARY, floorId: FLOOR };
      mockRequest.query = { roomTypeId: ROOM_TYPE };

      await getRoomsForFloorAndType(mockRequest as Request, mockResponse as Response);

      const items = jsonMock.mock.calls[0][0].data.items;
      expect(items[0]).toEqual({
        roomId: ROOM,
        roomName: 'Room 101',
        roomNumber: 'Room 101',
        roomTypeId: ROOM_TYPE,
        roomType: 'AC',
        totalSeats: 2,
      });
    });

    it('returns 400 when roomTypeId is missing', async () => {
      mockRequest.params = { libraryId: LIBRARY, floorId: FLOOR };
      mockRequest.query = {};
      await getRoomsForFloorAndType(mockRequest as Request, mockResponse as Response);
      expect(statusMock).toHaveBeenCalledWith(400);
    });
  });

  describe('getSeatChart (API 4)', () => {
    it('returns every seat with availability and session time slots', async () => {
      (prisma.readingRoom.findUnique as jest.Mock).mockResolvedValue({
        room_id: ROOM,
        library_id: LIBRARY,
        floor_id: FLOOR,
        room_type_id: ROOM_TYPE,
        roomType: { name: 'AC' },
      });
      (prisma.timeSlot.findMany as jest.Mock).mockResolvedValue(slots);
      (prisma.seat.findMany as jest.Mock).mockResolvedValue([seatRow]);
      (prisma.seatAssignment.findMany as jest.Mock).mockResolvedValue([]);
      mockRequest.params = { libraryId: LIBRARY, roomId: ROOM };
      mockRequest.query = { startDate: '2026-12-10', endDate: '2026-12-10' };

      await getSeatChart(mockRequest as Request, mockResponse as Response);

      expect(statusMock).toHaveBeenCalledWith(200);
      const data = jsonMock.mock.calls[0][0].data;
      expect(data.totalSeats).toBe(1);
      expect(data.roomType).toBe('AC');
      const seat = data.seats[0];
      expect(seat.status).toBe('AVAILABLE');
      expect(seat.canSelect).toBe(true);
      expect(seat.timeSlots.halfDay.morning).toEqual(
        expect.objectContaining({ status: 'AVAILABLE', startTime: '08:00', endTime: '13:00' })
      );
      expect(seat.timeSlots.fullDay.status).toBe('AVAILABLE');
    });

    it('marks a seat PARTIALLY_OCCUPIED when one half-day session is booked', async () => {
      (prisma.readingRoom.findUnique as jest.Mock).mockResolvedValue({
        room_id: ROOM,
        library_id: LIBRARY,
        floor_id: FLOOR,
        room_type_id: ROOM_TYPE,
        roomType: { name: 'AC' },
      });
      (prisma.timeSlot.findMany as jest.Mock).mockResolvedValue(slots);
      (prisma.seat.findMany as jest.Mock).mockResolvedValue([seatRow]);
      (prisma.seatAssignment.findMany as jest.Mock).mockResolvedValue([
        {
          assignment_id: 'as-1',
          status: 'ACTIVE',
          student_id: 'stu-1',
          seat_id: SEAT,
          start_at: new Date('2026-12-10T00:00:00Z'),
          end_at: new Date('2026-12-20T00:00:00Z'),
          timeSlot: { code: 'MORNING', name: 'Morning', start_time: '08:00', end_time: '13:00' },
          student: { student_id: 'stu-1', name: 'Existing Student' },
          admission: { feePlan: { name: 'Monthly Basic' } },
        },
      ]);
      mockRequest.params = { libraryId: LIBRARY, roomId: ROOM };
      mockRequest.query = { startDate: '2026-12-10', endDate: '2026-12-10' };

      await getSeatChart(mockRequest as Request, mockResponse as Response);

      const seat = jsonMock.mock.calls[0][0].data.seats[0];
      expect(seat.status).toBe('PARTIALLY_OCCUPIED');
      expect(seat.canSelect).toBe(true);
      expect(seat.timeSlots.fullDay.status).toBe('UNAVAILABLE');
      expect(seat.timeSlots.halfDay.morning.status).toBe('BOOKED');
      expect(seat.timeSlots.halfDay.morning.studentName).toBe('Existing Student');
      expect(seat.timeSlots.halfDay.evening.status).toBe('AVAILABLE');
    });

    it('returns 400 on invalid date query', async () => {
      mockRequest.params = { libraryId: LIBRARY, roomId: ROOM };
      mockRequest.query = { startDate: 'bad', endDate: '2026-12-10' };
      await getSeatChart(mockRequest as Request, mockResponse as Response);
      expect(statusMock).toHaveBeenCalledWith(400);
    });
  });

  describe('getSeatDetails (API 5)', () => {
    it('returns bookings and available sessions', async () => {
      (prisma.seat.findUnique as jest.Mock).mockResolvedValue({
        ...seatRow,
        room: {
          room_id: ROOM,
          name: 'Room 101',
          type: 'READING',
          library_id: LIBRARY,
          floor_id: FLOOR,
          room_type_id: ROOM_TYPE,
          roomType: { name: 'AC' },
        },
      });
      (prisma.timeSlot.findMany as jest.Mock).mockResolvedValue(slots);
      (prisma.seat.findMany as jest.Mock).mockResolvedValue([seatRow]);
      (prisma.seatAssignment.findMany as jest.Mock).mockResolvedValue([
        {
          assignment_id: 'as-1',
          status: 'ACTIVE',
          student_id: 'stu-1',
          seat_id: SEAT,
          admission_id: 'adm-1',
          start_at: new Date('2026-12-10T00:00:00Z'),
          end_at: new Date('2026-12-20T00:00:00Z'),
          timeSlot: { code: 'EVENING', name: 'Evening', start_time: '14:00', end_time: '19:00' },
          student: { student_id: 'stu-1', name: 'Existing Student' },
          admission: { feePlan: { name: 'Monthly Half Day' } },
        },
      ]);
      (prisma.payment.findMany as jest.Mock).mockResolvedValue([
        { payment_id: 'p1', admission_id: 'adm-1', status: 'SUCCESS' },
      ]);
      mockRequest.params = { libraryId: LIBRARY, seatId: SEAT };
      mockRequest.query = { startDate: '2026-12-10', endDate: '2026-12-10' };

      await getSeatDetails(mockRequest as Request, mockResponse as Response);

      expect(statusMock).toHaveBeenCalledWith(200);
      const data = jsonMock.mock.calls[0][0].data;
      expect(data.overallStatus).toBe('PARTIALLY_OCCUPIED');
      expect(data.bookings[0]).toEqual(
        expect.objectContaining({
          bookingId: 'as-1',
          studentName: 'Existing Student',
          membershipPlanName: 'Monthly Half Day',
          timeSlot: 'HALF_DAY',
          session: 'EVENING',
          paymentStatus: 'PAID',
        })
      );
      expect(data.availableSessions).toEqual([{ session: 'MORNING', startTime: '08:00', endTime: '13:00' }]);
    });
  });

  describe('getMembershipPlans (API 6)', () => {
    it('returns active plans with duration fallback and first installment default', async () => {
      (prisma.roomType.findUnique as jest.Mock).mockResolvedValue({ room_type_id: ROOM_TYPE, name: 'AC' });
      (prisma.roomTypePricing.findUnique as jest.Mock).mockResolvedValue(null);
      (prisma.feePlan.findMany as jest.Mock).mockResolvedValue([
        {
          plan_id: 'plan-1',
          library_id: LIBRARY,
          name: 'Half Day Monthly',
          billing_period: 'MONTHLY',
          amount: 1200,
          admission_fee: 100,
          room_type_id: null,
          shift_type: null,
          duration_days: null,
          security_deposit: null,
          deposit_refundable: true,
          advance_amount: null,
          first_installment: null,
          status: 'active',
          roomType: null,
        },
      ]);
      mockRequest.params = { libraryId: LIBRARY };
      mockRequest.query = { roomTypeId: ROOM_TYPE, shiftType: 'HALF_DAY', status: 'ACTIVE' };

      await getMembershipPlans(mockRequest as Request, mockResponse as Response);

      expect(statusMock).toHaveBeenCalledWith(200);
      const data = jsonMock.mock.calls[0][0].data;
      expect(data.roomType).toBe('AC');
      expect(data.shiftType).toBe('HALF_DAY');
      const plan = data.items[0];
      expect(plan).toEqual(
        expect.objectContaining({
          membershipPlanId: 'plan-1',
          durationDays: 30,
          durationLabel: 'Monthly (1 Month)',
          price: 1200,
          currency: 'INR',
          defaultFirstInstallment: 1200, // no configured value -> full amount
          registrationFee: 100,
          securityDeposit: 0,
          isDepositRefundable: true,
          status: 'ACTIVE',
        })
      );
    });

    it('returns 400 on invalid shiftType', async () => {
      mockRequest.params = { libraryId: LIBRARY };
      mockRequest.query = { roomTypeId: ROOM_TYPE, shiftType: 'SINGLE_DAY' };
      await getMembershipPlans(mockRequest as Request, mockResponse as Response);
      expect(statusMock).toHaveBeenCalledWith(400);
    });
  });
});
