import { AuditController } from './audit.controller';

describe('AuditController', () => {
  const mockService = {
    findAll: jest.fn(),
  };

  let controller: AuditController;

  beforeEach(() => {
    jest.clearAllMocks();
    controller = new AuditController(mockService as any);
  });

  it('restricts controller access to OWNER role', () => {
    const roles = Reflect.getMetadata('roles', AuditController);
    expect(roles).toEqual(['OWNER']);
  });

  it('delegates findAll with parsed query parameters', async () => {
    mockService.findAll.mockResolvedValue({
      data: [],
      meta: { total: 0, page: 1, limit: 20, totalPages: 1 },
    });

    await controller.findAll(
      '1',
      '25',
      'CREATE_USER',
      'User',
      'owner-1',
      'kasir',
      undefined,
      undefined,
    );

    expect(mockService.findAll).toHaveBeenCalledWith({
      page: 1,
      limit: 25,
      action: 'CREATE_USER',
      entity: 'User',
      userId: 'owner-1',
      search: 'kasir',
      startDate: undefined,
      endDate: undefined,
    });
  });
});
