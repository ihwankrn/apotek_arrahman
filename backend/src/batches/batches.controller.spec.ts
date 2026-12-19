import { BatchesController } from './batches.controller';

describe('BatchesController', () => {
  const mockService = {
    findAll: jest.fn(),
    getAlertsSummary: jest.fn(),
    create: jest.fn(),
    update: jest.fn(),
  };

  let controller: BatchesController;

  beforeEach(() => {
    jest.clearAllMocks();
    controller = new BatchesController(mockService as any);
  });

  it('restricts create and update endpoints to OWNER and MANAJEMEN_BARANG', () => {
    expect(Reflect.getMetadata('roles', BatchesController.prototype.create)).toEqual([
      'OWNER',
      'MANAJEMEN_BARANG',
    ]);
    expect(Reflect.getMetadata('roles', BatchesController.prototype.update)).toEqual([
      'OWNER',
      'MANAJEMEN_BARANG',
    ]);
  });

  it('delegates findAll and getAlertsSummary with parsed query params', async () => {
    await controller.findAll('2', '10', 'prod-1', 'LOT', 'expiring_soon', '60');
    await controller.getAlertsSummary('45');

    expect(mockService.findAll).toHaveBeenCalledWith({
      page: 2,
      limit: 10,
      productId: 'prod-1',
      search: 'LOT',
      status: 'expiring_soon',
      daysAhead: 60,
    });
    expect(mockService.getAlertsSummary).toHaveBeenCalledWith(45);
  });
});
