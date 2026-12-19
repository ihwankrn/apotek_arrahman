import { Test, TestingModule } from '@nestjs/testing';
import { SuppliersController } from './suppliers.controller';
import { SuppliersService } from './suppliers.service';
import { JwtAuthGuard } from '../auth/guards/jwt-auth.guard';
import { RoleGuard } from '../auth/guards/role.guard';

describe('SuppliersController', () => {
  let controller: SuppliersController;

  const mockService = {
    findAll: jest.fn(),
    findOne: jest.fn(),
    create: jest.fn(),
    update: jest.fn(),
    deactivate: jest.fn(),
  };

  beforeEach(async () => {
    const module: TestingModule = await Test.createTestingModule({
      controllers: [SuppliersController],
      providers: [{ provide: SuppliersService, useValue: mockService }],
    })
      .overrideGuard(JwtAuthGuard)
      .useValue({})
      .overrideGuard(RoleGuard)
      .useValue({})
      .compile();

    controller = module.get<SuppliersController>(SuppliersController);
  });

  afterEach(() => {
    jest.clearAllMocks();
  });

  describe('GET /suppliers', () => {
    it('should return paginated suppliers', async () => {
      const mockResult = {
        data: [{ id: 1, name: 'PT Farmasi Jaya' }],
        total: 1,
        page: 1,
        limit: 10,
      };
      mockService.findAll.mockResolvedValue(mockResult);

      const result = await controller.findAll(1, 10, '');

      expect(result).toEqual(mockResult);
    });
  });

  describe('GET /suppliers/:id', () => {
    it('should return a supplier', async () => {
      const mockSupplier = { id: 1, name: 'PT Farmasi Jaya' };
      mockService.findOne.mockResolvedValue(mockSupplier);

      const result = await controller.findOne('1');

      expect(result).toEqual(mockSupplier);
    });
  });

  describe('POST /suppliers', () => {
    it('should create a supplier', async () => {
      const createDto = { name: 'PT Farmasi Jaya', email: 'contact@farmasi.com' };
      const mockSupplier = { id: 1, ...createDto, isActive: true };
      mockService.create.mockResolvedValue(mockSupplier);

      const req = { user: { id: 'user-id' }, ip: '127.0.0.1' };
      const result = await controller.create(createDto, req);

      expect(result).toEqual(mockSupplier);
    });
  });

  describe('PATCH /suppliers/:id', () => {
    it('should update a supplier', async () => {
      const updateDto = { name: 'PT Farmasi Maju' };
      const mockSupplier = { id: 1, name: 'PT Farmasi Maju' };
      mockService.update.mockResolvedValue(mockSupplier);

      const req = { user: { id: 'user-id' }, ip: '127.0.0.1' };
      const result = await controller.update('1', updateDto, req);

      expect(result).toEqual(mockSupplier);
    });
  });

  describe('DELETE /suppliers/:id', () => {
    it('should deactivate a supplier', async () => {
      const mockSupplier = { id: 1, name: 'PT Farmasi Jaya', isActive: false };
      mockService.deactivate.mockResolvedValue(mockSupplier);

      const req = { user: { id: 'user-id' }, ip: '127.0.0.1' };
      const result = await controller.deactivate('1', req);

      expect(result).toEqual(mockSupplier);
    });
  });
});
