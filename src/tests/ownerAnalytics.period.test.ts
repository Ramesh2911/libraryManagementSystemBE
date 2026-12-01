import {
  resolvePeriod,
  PeriodError,
  isoDateIST,
  parseDateOnlyIST,
  money,
  percent,
  changePercent,
  parseBranchIds,
} from '../utils/period';

describe('period utils', () => {
  describe('resolvePeriod', () => {
    it('defaults to this_month with meta fields', () => {
      const rp = resolvePeriod({});
      expect(rp.period).toBe('this_month');
      expect(rp.fromDate).toMatch(/^\d{4}-\d{2}-\d{2}$/);
      expect(rp.toDate).toMatch(/^\d{4}-\d{2}-\d{2}$/);
      expect(rp.timezone).toBe('Asia/Kolkata');
      expect(rp.currency).toBe('INR');
      expect(rp.generatedAt).toMatch(/^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}\+05:30$/);
      expect(rp.start.getTime()).toBeLessThan(rp.end.getTime());
      expect(rp.prevStart.getTime()).toBeLessThanOrEqual(rp.prevEnd.getTime());
      expect(rp.prevEnd.getTime()).toBe(rp.start.getTime());
    });

    it('parses custom range', () => {
      const rp = resolvePeriod({
        period: 'custom',
        fromDate: '2026-10-01',
        toDate: '2026-10-31',
      });
      expect(rp.period).toBe('custom');
      expect(rp.fromDate).toBe('2026-10-01');
      expect(rp.toDate).toBe('2026-10-31');
      // previous period = same span before start
      expect(rp.prevEnd).toEqual(rp.start);
    });

    it('rejects fromDate > toDate', () => {
      expect(() =>
        resolvePeriod({ period: 'custom', fromDate: '2026-10-31', toDate: '2026-10-01' })
      ).toThrow(PeriodError);
    });

    it('requires both dates for custom', () => {
      expect(() => resolvePeriod({ period: 'custom', fromDate: '2026-10-01' })).toThrow(
        PeriodError
      );
    });

    it('rejects unknown period', () => {
      expect(() => resolvePeriod({ period: 'yesterday' as any })).toThrow(PeriodError);
    });

    it('handles today / this_week / last_month / this_year', () => {
      for (const period of ['today', 'this_week', 'last_month', 'this_year'] as const) {
        const rp = resolvePeriod({ period });
        expect(rp.period).toBe(period);
        expect(rp.start.getTime()).toBeLessThan(rp.end.getTime());
      }
    });
  });

  describe('date helpers', () => {
    it('isoDateIST formats consistently', () => {
      const d = parseDateOnlyIST('2026-10-26');
      expect(isoDateIST(d)).toBe('2026-10-26');
    });

    it('parseDateOnlyIST rejects bad format', () => {
      expect(() => parseDateOnlyIST('26-10-2026')).toThrow(PeriodError);
    });
  });

  describe('numeric helpers', () => {
    it('money rounds to 2dp', () => {
      expect(money(10.005)).toBe(10.01);
      expect(money(null)).toBe(0);
    });

    it('percent handles zero denominator', () => {
      expect(percent(5, 0)).toBeNull();
      expect(percent(1, 3)).toBe(33.33);
    });

    it('changePercent handles zero prev', () => {
      expect(changePercent(100, 0)).toBeNull();
      expect(changePercent(110, 100)).toBe(10);
      expect(changePercent(90, 100)).toBe(-10);
    });
  });

  it('parseBranchIds', () => {
    expect(parseBranchIds(undefined)).toBeUndefined();
    expect(parseBranchIds('a, b ,c')).toEqual(['a', 'b', 'c']);
    expect(parseBranchIds('')).toBeUndefined();
  });
});
