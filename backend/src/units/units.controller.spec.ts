import { Test, TestingModule } from '@nestjs/testing';
import { UnitsController } from './units.controller';
import { UnitsService } from './units.service';
import { JwtAuthGuard } from '../auth/guards/jwt-auth.guard';
import { RoleGuard } from '../auth/guards/role.guard';

describe('UnitsController', () => {
  let controller: UnitsController;

  const mockService = {
    findAll: jest.fn(),
    findOne: jest.fn(),
    create: jest.fn(),
    update: jest.fn(),
    deactivate: jest.fn(),
  };

  beforeEach(async () => {
    const module: TestingModule = await Test.createTestingModule({
      controllers: [UnitsController],
      providers: [{ provide: UnitsService, useValue: mockService }],
    })
      .overrideGuard(JwtAuthGuard)
      .useValue({})
      .overrideGuard(RoleGuard)
      .useValue({})
      .compile();

    controller = module.get<UnitsController>(UnitsController);
  });

  afterEach(() => {
    jest.clearAllMocks();
  });

  describe('GET /units', () => {
    it('should return paginated units', async () => {
      const mockResult = {
        data: [{ id: 1, name: 'Tablet', symbol: 'tab' }],
        total: 1,
        page: 1,
        limit: 10,
      };
      mockService.findAll.mockResolvedValue(mockResult);

      const result = await controller.findAll(1, 10, '');

      expect(result).toEqual(mockResult);
      expect(mockService.findAll).toHaveBeenCalledWith(1, 10, '');
    });
  });

  describe('GET /units/:id', () => {
    it('should return a unit', async () => {
      const mockUnit = { id: 1, name: 'Tablet', symbol: 'tab' };
      mockService.findOne.mockResolvedValue(mockUnit);

      const result = await controller.findOne('1');

      expect(result).toEqual(mockUnit);
      expect(mockService.findOne).toHaveBeenCalledWith(1);
    });
  });

  describe('POST /units', () => {
    it('should create a unit', async () => {
      const createDto = { name: 'Tablet', symbol: 'tab' };
      const mockUnit = { id: 1, ...createDto, isActive: true };
      mockService.create.mockResolvedValue(mockUnit);

      const req = { user: { id: 'user-id' }, ip: '127.0.0.1' };
      const result = await controller.create(createDto, req);

      expect(result).toEqual(mockUnit);
      expect(mockService.create).toHaveBeenCalledWith(createDto, 'user-id', '127.0.0.1');
    });
  });

  describe('PATCH /units/:id', () => {
    it('should update a unit', async () => {
      const updateDto = { name: 'Kapsula' };
      const mockUnit = { id: 1, name: 'Kapsula', symbol: 'tab' };
      mockService.update.mockResolvedValue(mockUnit);

      const req = { user: { id: 'user-id' }, ip: '127.0.0.1' };
      const result = await controller.update('1', updateDto, req);

      expect(result).toEqual(mockUnit);
      expect(mockService.update).toHaveBeenCalledWith(1, updateDto, 'user-id', '127.0.0.1');
    });
  });

  describe('DELETE /units/:id', () => {
    it('should deactivate a unit', async () => {
      const mockUnit = { id: 1, name: 'Tablet', symbol: 'tab', isActive: false };
      mockService.deactivate.mockResolvedValue(mockUnit);

      const req = { user: { id: 'user-id' }, ip: '127.0.0.1' };
      const result = await controller.deactivate('1', req);

      expect(result).toEqual(mockUnit);
      expect(mockService.deactivate).toHaveBeenCalledWith(1, 'user-id', '127.0.0.1');
    });
  });
});
