import { Reflector } from '@nestjs/core';
import { Test, TestingModule } from '@nestjs/testing';
import { PaymentMethod } from '@prisma/client';
import { RoleGuard } from '../auth/guards/role.guard';
import { SalesController } from './sales.controller';
import { SalesService } from './sales.service';

describe('SalesController', () => {
  let controller: SalesController;
  let service: SalesService;

  const mockService = {
    create: jest.fn(),
    findAll: jest.fn(),
    findOne: jest.fn(),
    getReportSummary: jest.fn(),
  };

  beforeEach(async () => {
    const module: TestingModule = await Test.createTestingModule({
      controllers: [SalesController],
      providers: [{ provide: SalesService, useValue: mockService }],
    }).compile();

    controller = module.get<SalesController>(SalesController);
    service = module.get<SalesService>(SalesService);
  });

  afterEach(() => {
    jest.clearAllMocks();
  });

  it('should delegate create to SalesService', async () => {
    const dto = {
      paymentMethod: PaymentMethod.CASH,
      paidAmount: 20000,
      items: [{ productId: 'prod-1', quantity: 2 }],
    };
    const req = { user: { id: 'cashier-1' }, ip: '127.0.0.1' };

    await controller.create(dto, req);
    expect(service.create).toHaveBeenCalledWith(dto, 'cashier-1', '127.0.0.1');
  });

  it('should delegate findAll with parsed query params', async () => {
    await controller.findAll(
      '2',
      '15',
      'CASH',
      'COMPLETED',
      'INV-1',
      '2026-12-01',
      '2026-12-02',
      'user-1',
    );
    expect(service.findAll).toHaveBeenCalledWith(
      2,
      15,
      'CASH',
      'COMPLETED',
      'INV-1',
      '2026-12-01',
      '2026-12-02',
      'user-1',
    );
  });

  it('should delegate getReportSummary and restrict it to OWNER', () => {
    controller.getReportSummary('2026-12-01', '2026-12-02', 'week');
    expect(service.getReportSummary).toHaveBeenCalledWith('2026-12-01', '2026-12-02', 'week');
    expect(Reflect.getMetadata('roles', SalesController.prototype.getReportSummary)).toEqual([
      'OWNER',
    ]);
  });

  it('should delegate findOne', async () => {
    await controller.findOne('sale-1');
    expect(service.findOne).toHaveBeenCalledWith('sale-1');
  });

  it('should restrict create to OWNER and PEGAWAI, and allow read for OWNER, PEGAWAI, MANAJEMEN_BARANG', () => {
    expect(Reflect.getMetadata('roles', SalesController.prototype.create)).toEqual([
      'OWNER',
      'PEGAWAI',
    ]);
    expect(Reflect.getMetadata('roles', SalesController.prototype.findAll)).toEqual([
      'OWNER',
      'PEGAWAI',
      'MANAJEMEN_BARANG',
    ]);
    expect(Reflect.getMetadata('roles', SalesController.prototype.findOne)).toEqual([
      'OWNER',
      'PEGAWAI',
      'MANAJEMEN_BARANG',
    ]);

    const guard = new RoleGuard(new Reflector());
    const makeCreateContext = (roleName: string) =>
      ({
        getHandler: () => SalesController.prototype.create,
        getClass: () => SalesController,
        switchToHttp: () => ({
          getRequest: () => ({ user: { role: roleName } }),
        }),
      }) as never;

    expect(guard.canActivate(makeCreateContext('OWNER'))).toBe(true);
    expect(guard.canActivate(makeCreateContext('PEGAWAI'))).toBe(true);
    expect(() => guard.canActivate(makeCreateContext('MANAJEMEN_BARANG'))).toThrow(
      'Insufficient permissions',
    );
  });
});
