import { BadRequestException, ConflictException, NotFoundException } from '@nestjs/common';
import * as bcrypt from 'bcrypt';
import { UsersService } from './users.service';

describe('UsersService', () => {
  const mockPrisma = {
    user: {
      findMany: jest.fn(),
      count: jest.fn(),
      findUnique: jest.fn(),
      create: jest.fn(),
      update: jest.fn(),
    },
    role: {
      findUnique: jest.fn(),
    },
    session: {
      deleteMany: jest.fn(),
    },
  };

  const mockAudit = {
    log: jest.fn(),
  };

  let service: UsersService;

  beforeEach(() => {
    jest.clearAllMocks();
    service = new UsersService(mockPrisma as any, mockAudit as any);
  });

  const sampleUser = {
    id: 'user-1',
    username: 'kasir',
    password: 'hashed-password',
    fullName: 'Kasir Utama',
    roleId: 2,
    role: { id: 2, name: 'PEGAWAI' },
    isActive: true,
    createdAt: new Date('2026-12-01T00:00:00.000Z'),
    updatedAt: new Date('2026-12-01T00:00:00.000Z'),
  };

  it('lists users with pagination and omits password', async () => {
    mockPrisma.user.findMany.mockResolvedValue([sampleUser]);
    mockPrisma.user.count.mockResolvedValue(1);

    const result = await service.findAll({ page: 1, limit: 10, role: 'PEGAWAI', search: 'kas' });

    expect(result.data).toHaveLength(1);
    expect(result.data[0]).not.toHaveProperty('password');
    expect(result.data[0].role).toBe('PEGAWAI');
    expect(result.meta).toEqual({ total: 1, page: 1, limit: 10, totalPages: 1 });
  });

  it('creates user with hashed password and logs audit entry', async () => {
    mockPrisma.user.findUnique.mockResolvedValue(null);
    mockPrisma.role.findUnique.mockResolvedValue({ id: 2, name: 'PEGAWAI' });
    mockPrisma.user.create.mockImplementation(async ({ data }) => ({
      ...sampleUser,
      ...data,
      id: 'user-new',
      role: { id: 2, name: 'PEGAWAI' },
    }));

    const result = await service.create(
      { username: 'Kasir2', password: 'secretPassword', fullName: 'Kasir Dua', role: 'PEGAWAI' },
      'owner-1',
      '127.0.0.1',
    );

    expect(result.username).toBe('kasir2');
    expect(result).not.toHaveProperty('password');
    const createdData = mockPrisma.user.create.mock.calls[0][0].data;
    expect(await bcrypt.compare('secretPassword', createdData.password)).toBe(true);
    expect(mockAudit.log).toHaveBeenCalledWith(
      'owner-1',
      'CREATE_USER',
      'User',
      'user-new',
      null,
      expect.objectContaining({ username: 'kasir2', role: 'PEGAWAI' }),
      '127.0.0.1',
    );
  });

  it('throws ConflictException when username already exists', async () => {
    mockPrisma.user.findUnique.mockResolvedValue(sampleUser);

    await expect(
      service.create(
        { username: 'kasir', password: 'secretPassword', fullName: 'Dup', role: 'PEGAWAI' },
        'owner-1',
      ),
    ).rejects.toBeInstanceOf(ConflictException);
  });

  it('prevents owner from demoting their own role', async () => {
    mockPrisma.user.findUnique.mockResolvedValue({
      ...sampleUser,
      id: 'owner-1',
      role: { id: 1, name: 'OWNER' },
    });

    await expect(service.update('owner-1', { role: 'PEGAWAI' }, 'owner-1')).rejects.toBeInstanceOf(
      BadRequestException,
    );
  });

  it('prevents owner from deactivating their own account', async () => {
    mockPrisma.user.findUnique.mockResolvedValue({
      ...sampleUser,
      id: 'owner-1',
      role: { id: 1, name: 'OWNER' },
    });

    await expect(
      service.updateStatus('owner-1', { isActive: false }, 'owner-1'),
    ).rejects.toBeInstanceOf(BadRequestException);
  });

  it('deactivates user and revokes active sessions', async () => {
    mockPrisma.user.findUnique.mockResolvedValue(sampleUser);
    mockPrisma.user.update.mockResolvedValue({ ...sampleUser, isActive: false });
    mockPrisma.session.deleteMany.mockResolvedValue({ count: 2 });

    const result = await service.updateStatus('user-1', { isActive: false }, 'owner-1');

    expect(result.isActive).toBe(false);
    expect(mockPrisma.session.deleteMany).toHaveBeenCalledWith({ where: { userId: 'user-1' } });
    expect(mockAudit.log).toHaveBeenCalledWith(
      'owner-1',
      'DEACTIVATE_USER',
      'User',
      'user-1',
      { isActive: true },
      { isActive: false },
      undefined,
    );
  });

  it('resets password, hashes it, revokes sessions, and logs audit', async () => {
    mockPrisma.user.findUnique.mockResolvedValue(sampleUser);
    mockPrisma.user.update.mockResolvedValue(sampleUser);

    const result = await service.resetPassword(
      'user-1',
      { newPassword: 'newPassword123' },
      'owner-1',
    );

    expect(result).toEqual({ message: 'Password berhasil direset.' });
    const updateData = mockPrisma.user.update.mock.calls[0][0].data;
    expect(await bcrypt.compare('newPassword123', updateData.password)).toBe(true);
    expect(mockPrisma.session.deleteMany).toHaveBeenCalledWith({ where: { userId: 'user-1' } });
    expect(mockAudit.log).toHaveBeenCalledWith(
      'owner-1',
      'RESET_PASSWORD',
      'User',
      'user-1',
      null,
      { username: 'kasir', passwordReset: true },
      undefined,
    );
  });

  it('throws NotFoundException when user does not exist', async () => {
    mockPrisma.user.findUnique.mockResolvedValue(null);

    await expect(service.findOne('missing')).rejects.toBeInstanceOf(NotFoundException);
  });
});
