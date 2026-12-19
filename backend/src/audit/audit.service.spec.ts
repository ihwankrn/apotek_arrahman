import { BadRequestException } from '@nestjs/common';
import { AuditService } from './audit.service';

describe('AuditService', () => {
  const mockPrisma = {
    auditLog: {
      create: jest.fn(),
      findMany: jest.fn(),
      count: jest.fn(),
    },
  };

  let service: AuditService;

  beforeEach(() => {
    jest.clearAllMocks();
    service = new AuditService(mockPrisma as any);
  });

  it('returns paginated audit logs with user summary', async () => {
    mockPrisma.auditLog.findMany.mockResolvedValue([
      {
        id: 'log-1',
        userId: 'owner-1',
        user: {
          id: 'owner-1',
          username: 'owner',
          fullName: 'Pemilik',
          role: { name: 'OWNER' },
        },
        action: 'CREATE_USER',
        entity: 'User',
        entityId: 'u-1',
        oldData: null,
        newData: { username: 'kasir2' },
        ipAddress: '127.0.0.1',
        createdAt: new Date('2026-12-19T10:00:00.000Z'),
      },
    ]);
    mockPrisma.auditLog.count.mockResolvedValue(1);

    const result = await service.findAll({
      page: 1,
      limit: 20,
      action: 'CREATE_USER',
      entity: 'User',
      search: 'kasir',
    });

    expect(result.data).toHaveLength(1);
    expect(result.data[0].user?.role).toBe('OWNER');
    expect(result.meta).toEqual({ total: 1, page: 1, limit: 20, totalPages: 1 });
  });

  it('rejects invalid date range', async () => {
    await expect(
      service.findAll({
        startDate: '2026-12-20T00:00:00.000Z',
        endDate: '2026-12-10T00:00:00.000Z',
      }),
    ).rejects.toBeInstanceOf(BadRequestException);
  });

  it('rejects invalid date string', async () => {
    await expect(service.findAll({ startDate: 'not-a-date' })).rejects.toBeInstanceOf(
      BadRequestException,
    );
  });
});
