import { UsersController } from './users.controller';

describe('UsersController', () => {
  const mockService = {
    findAll: jest.fn(),
    findOne: jest.fn(),
    create: jest.fn(),
    update: jest.fn(),
    updateStatus: jest.fn(),
    resetPassword: jest.fn(),
  };

  let controller: UsersController;

  beforeEach(() => {
    jest.clearAllMocks();
    controller = new UsersController(mockService as any);
  });

  it('restricts controller access to OWNER role', () => {
    const roles = Reflect.getMetadata('roles', UsersController);
    expect(roles).toEqual(['OWNER']);
  });

  it('delegates findAll with parsed query params', async () => {
    mockService.findAll.mockResolvedValue({
      data: [],
      meta: { total: 0, page: 1, limit: 20, totalPages: 1 },
    });

    await controller.findAll('2', '15', 'kasir', 'PEGAWAI', 'true');

    expect(mockService.findAll).toHaveBeenCalledWith({
      page: 2,
      limit: 15,
      search: 'kasir',
      role: 'PEGAWAI',
      isActive: true,
    });
  });

  it('delegates create, update, updateStatus, and resetPassword with actor metadata', async () => {
    const req = { user: { id: 'owner-1' }, ip: '127.0.0.1' };
    await controller.create(
      { username: 'staff1', password: 'password123', fullName: 'Staff 1', role: 'PEGAWAI' },
      req,
    );
    await controller.update('u-1', { fullName: 'Staff Updated' }, req);
    await controller.updateStatus('u-1', { isActive: false }, req);
    await controller.resetPassword('u-1', { newPassword: 'newPassword123' }, req);

    expect(mockService.create).toHaveBeenCalledWith(
      { username: 'staff1', password: 'password123', fullName: 'Staff 1', role: 'PEGAWAI' },
      'owner-1',
      '127.0.0.1',
    );
    expect(mockService.update).toHaveBeenCalledWith(
      'u-1',
      { fullName: 'Staff Updated' },
      'owner-1',
      '127.0.0.1',
    );
    expect(mockService.updateStatus).toHaveBeenCalledWith(
      'u-1',
      { isActive: false },
      'owner-1',
      '127.0.0.1',
    );
    expect(mockService.resetPassword).toHaveBeenCalledWith(
      'u-1',
      { newPassword: 'newPassword123' },
      'owner-1',
      '127.0.0.1',
    );
  });
});
