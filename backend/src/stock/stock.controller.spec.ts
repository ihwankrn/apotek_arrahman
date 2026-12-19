import 'reflect-metadata';
import { Test, TestingModule } from '@nestjs/testing';
import { StockController } from './stock.controller';
import { StockService } from './stock.service';

describe('StockController', () => {
  let controller: StockController;

  const mockService = {
    stockIn: jest.fn(),
    stockOut: jest.fn(),
    adjust: jest.fn(),
    initializeOpeningBalances: jest.fn(),
    findMovements: jest.fn(),
    findProductMovements: jest.fn(),
  };

  const request = { user: { id: 'user-1' }, ip: '127.0.0.1' };

  beforeEach(async () => {
    const module: TestingModule = await Test.createTestingModule({
      controllers: [StockController],
      providers: [{ provide: StockService, useValue: mockService }],
    }).compile();

    controller = module.get<StockController>(StockController);
  });

  afterEach(() => {
    jest.clearAllMocks();
  });

  it('should delegate stock in using the authenticated user', async () => {
    const dto = { productId: 'product-1', quantity: 2 };
    mockService.stockIn.mockResolvedValue({ id: 'movement-1' });

    await expect(controller.stockIn(dto, request)).resolves.toEqual({ id: 'movement-1' });
    expect(mockService.stockIn).toHaveBeenCalledWith(dto, 'user-1', '127.0.0.1');
  });

  it('should delegate stock out using the authenticated user', async () => {
    const dto = { productId: 'product-1', quantity: 1 };
    mockService.stockOut.mockResolvedValue({ id: 'movement-2' });

    await controller.stockOut(dto, request);

    expect(mockService.stockOut).toHaveBeenCalledWith(dto, 'user-1', '127.0.0.1');
  });

  it('should delegate stock adjustment using the authenticated user', async () => {
    const dto = { productId: 'product-1', actualStock: 8 };
    mockService.adjust.mockResolvedValue({ difference: -2, movement: {} });

    await controller.adjust(dto, request);

    expect(mockService.adjust).toHaveBeenCalledWith(dto, 'user-1', '127.0.0.1');
  });

  it('should delegate opening balance initialization', async () => {
    mockService.initializeOpeningBalances.mockResolvedValue({ initialized: 0 });

    await controller.initializeOpeningBalances(request);

    expect(mockService.initializeOpeningBalances).toHaveBeenCalledWith('user-1', '127.0.0.1');
  });

  it('should normalize pagination query parameters', async () => {
    mockService.findMovements.mockResolvedValue({ data: [], total: 0, page: 1, limit: 10 });

    await controller.findMovements('1', '10', 'product-1', 'STOCK_IN', 'DO-001');

    expect(mockService.findMovements).toHaveBeenCalledWith(
      1,
      10,
      'product-1',
      'STOCK_IN',
      'DO-001',
    );
  });

  it('should delegate product movement history', async () => {
    mockService.findProductMovements.mockResolvedValue({ data: [], total: 0, page: 1, limit: 10 });

    await controller.findProductMovements('product-1', '1', '10', 'STOCK_OUT');

    expect(mockService.findProductMovements).toHaveBeenCalledWith('product-1', 1, 10, 'STOCK_OUT');
  });

  it('should restrict stock mutations to inventory roles', () => {
    expect(Reflect.getMetadata('roles', StockController.prototype.stockIn)).toEqual([
      'OWNER',
      'MANAJEMEN_BARANG',
    ]);
    expect(Reflect.getMetadata('roles', StockController.prototype.stockOut)).toEqual([
      'OWNER',
      'MANAJEMEN_BARANG',
    ]);
    expect(Reflect.getMetadata('roles', StockController.prototype.adjust)).toEqual([
      'OWNER',
      'MANAJEMEN_BARANG',
    ]);
    expect(
      Reflect.getMetadata('roles', StockController.prototype.initializeOpeningBalances),
    ).toEqual(['OWNER']);
  });

  it('should allow any authenticated user to read movement history', () => {
    expect(Reflect.getMetadata('roles', StockController.prototype.findMovements)).toBeUndefined();
    expect(
      Reflect.getMetadata('roles', StockController.prototype.findProductMovements),
    ).toBeUndefined();
  });
});
