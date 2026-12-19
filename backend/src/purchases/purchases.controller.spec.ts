import { Reflector } from '@nestjs/core';
import { Test, TestingModule } from '@nestjs/testing';
import { RoleGuard } from '../auth/guards/role.guard';
import { PurchasesController } from './purchases.controller';
import { PurchasesService } from './purchases.service';

describe('PurchasesController', () => {
  let controller: PurchasesController;
  let service: PurchasesService;

  const mockService = {
    create: jest.fn(),
    findAll: jest.fn(),
    findOne: jest.fn(),
    receive: jest.fn(),
    cancel: jest.fn(),
  };

  beforeEach(async () => {
    const module: TestingModule = await Test.createTestingModule({
      controllers: [PurchasesController],
      providers: [{ provide: PurchasesService, useValue: mockService }],
    }).compile();

    controller = module.get<PurchasesController>(PurchasesController);
    service = module.get<PurchasesService>(PurchasesService);
  });

  afterEach(() => {
    jest.clearAllMocks();
  });

  it('should delegate create to PurchasesService', async () => {
    const dto = {
      supplierId: 1,
      items: [{ productId: 'prod-1', quantity: 5, purchasePrice: 2000 }],
    };
    const req = { user: { id: 'user-1' }, ip: '127.0.0.1' };
    await controller.create(dto, req);
    expect(service.create).toHaveBeenCalledWith(dto, 'user-1', '127.0.0.1');
  });

  it('should delegate findAll with parsed query params', async () => {
    await controller.findAll('2', '15', 'DRAFT', '4', 'PO-1');
    expect(service.findAll).toHaveBeenCalledWith(2, 15, 'DRAFT', 4, 'PO-1');
  });

  it('should delegate findOne, receive, and cancel', async () => {
    const req = { user: { id: 'user-1' }, ip: '127.0.0.1' };
    await controller.findOne('purchase-1');
    expect(service.findOne).toHaveBeenCalledWith('purchase-1');

    await controller.receive('purchase-1', req);
    expect(service.receive).toHaveBeenCalledWith('purchase-1', 'user-1', '127.0.0.1');

    await controller.cancel('purchase-1', req);
    expect(service.cancel).toHaveBeenCalledWith('purchase-1', 'user-1', '127.0.0.1');
  });

  it('should restrict purchase endpoints to OWNER and MANAJEMEN_BARANG roles', () => {
    expect(Reflect.getMetadata('roles', PurchasesController.prototype.create)).toEqual([
      'OWNER',
      'MANAJEMEN_BARANG',
    ]);
    expect(Reflect.getMetadata('roles', PurchasesController.prototype.findAll)).toEqual([
      'OWNER',
      'MANAJEMEN_BARANG',
    ]);
    expect(Reflect.getMetadata('roles', PurchasesController.prototype.findOne)).toEqual([
      'OWNER',
      'MANAJEMEN_BARANG',
    ]);
    expect(Reflect.getMetadata('roles', PurchasesController.prototype.receive)).toEqual([
      'OWNER',
      'MANAJEMEN_BARANG',
    ]);
    expect(Reflect.getMetadata('roles', PurchasesController.prototype.cancel)).toEqual([
      'OWNER',
      'MANAJEMEN_BARANG',
    ]);

    const guard = new RoleGuard(new Reflector());
    const makeContext = (roleName: string) =>
      ({
        getHandler: () => PurchasesController.prototype.create,
        getClass: () => PurchasesController,
        switchToHttp: () => ({
          getRequest: () => ({ user: { role: roleName } }),
        }),
      }) as never;

    expect(guard.canActivate(makeContext('OWNER'))).toBe(true);
    expect(guard.canActivate(makeContext('MANAJEMEN_BARANG'))).toBe(true);
    expect(() => guard.canActivate(makeContext('PEGAWAI'))).toThrow('Insufficient permissions');
  });
});
