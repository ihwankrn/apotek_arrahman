import { Test, TestingModule } from '@nestjs/testing';
import { CategoriesController } from './categories.controller';
import { CategoriesService } from './categories.service';
import { JwtAuthGuard } from '../auth/guards/jwt-auth.guard';
import { RoleGuard } from '../auth/guards/role.guard';

describe('CategoriesController', () => {
  let controller: CategoriesController;

  const mockService = {
    findAll: jest.fn(),
    findOne: jest.fn(),
    create: jest.fn(),
    update: jest.fn(),
    deactivate: jest.fn(),
  };

  beforeEach(async () => {
    const module: TestingModule = await Test.createTestingModule({
      controllers: [CategoriesController],
      providers: [{ provide: CategoriesService, useValue: mockService }],
    })
      .overrideGuard(JwtAuthGuard)
      .useValue({})
      .overrideGuard(RoleGuard)
      .useValue({})
      .compile();

    controller = module.get<CategoriesController>(CategoriesController);
  });

  afterEach(() => {
    jest.clearAllMocks();
  });

  describe('GET /categories', () => {
    it('should return paginated categories', async () => {
      const mockResult = { data: [{ id: 1, name: 'Obat Bebas' }], total: 1, page: 1, limit: 10 };
      mockService.findAll.mockResolvedValue(mockResult);

      const result = await controller.findAll(1, 10, '');

      expect(result).toEqual(mockResult);
      expect(mockService.findAll).toHaveBeenCalledWith(1, 10, '');
    });
  });

  describe('GET /categories/:id', () => {
    it('should return a category', async () => {
      const mockCategory = { id: 1, name: 'Obat Bebas' };
      mockService.findOne.mockResolvedValue(mockCategory);

      const result = await controller.findOne('1');

      expect(result).toEqual(mockCategory);
      expect(mockService.findOne).toHaveBeenCalledWith(1);
    });
  });

  describe('POST /categories', () => {
    it('should create a category', async () => {
      const createDto = { name: 'Obat Bebas' };
      const mockCategory = { id: 1, ...createDto, isActive: true };
      mockService.create.mockResolvedValue(mockCategory);

      const req = { user: { id: 'user-id' }, ip: '127.0.0.1' };
      const result = await controller.create(createDto, req);

      expect(result).toEqual(mockCategory);
      expect(mockService.create).toHaveBeenCalledWith(createDto, 'user-id', '127.0.0.1');
    });
  });

  describe('PATCH /categories/:id', () => {
    it('should update a category', async () => {
      const updateDto = { name: 'Obat Keras' };
      const mockCategory = { id: 1, name: 'Obat Keras' };
      mockService.update.mockResolvedValue(mockCategory);

      const req = { user: { id: 'user-id' }, ip: '127.0.0.1' };
      const result = await controller.update('1', updateDto, req);

      expect(result).toEqual(mockCategory);
      expect(mockService.update).toHaveBeenCalledWith(1, updateDto, 'user-id', '127.0.0.1');
    });
  });

  describe('DELETE /categories/:id', () => {
    it('should deactivate a category', async () => {
      const mockCategory = { id: 1, name: 'Obat Bebas', isActive: false };
      mockService.deactivate.mockResolvedValue(mockCategory);

      const req = { user: { id: 'user-id' }, ip: '127.0.0.1' };
      const result = await controller.deactivate('1', req);

      expect(result).toEqual(mockCategory);
      expect(mockService.deactivate).toHaveBeenCalledWith(1, 'user-id', '127.0.0.1');
    });
  });
});
