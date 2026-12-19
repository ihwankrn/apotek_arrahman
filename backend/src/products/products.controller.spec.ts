import { Test, TestingModule } from '@nestjs/testing';
import { ProductsController } from './products.controller';
import { ProductsService } from './products.service';
import { JwtAuthGuard } from '../auth/guards/jwt-auth.guard';
import { RoleGuard } from '../auth/guards/role.guard';

describe('ProductsController', () => {
  let controller: ProductsController;

  const mockService = {
    findAll: jest.fn(),
    findOne: jest.fn(),
    findByBarcode: jest.fn(),
    create: jest.fn(),
    update: jest.fn(),
    deactivate: jest.fn(),
  };

  beforeEach(async () => {
    const module: TestingModule = await Test.createTestingModule({
      controllers: [ProductsController],
      providers: [{ provide: ProductsService, useValue: mockService }],
    })
      .overrideGuard(JwtAuthGuard)
      .useValue({})
      .overrideGuard(RoleGuard)
      .useValue({})
      .compile();

    controller = module.get<ProductsController>(ProductsController);
  });

  afterEach(() => {
    jest.clearAllMocks();
  });

  describe('GET /products', () => {
    it('should return paginated products', async () => {
      const mockResult = { data: [{ id: '1', name: 'Paracetamol' }], total: 1, page: 1, limit: 10 };
      mockService.findAll.mockResolvedValue(mockResult);

      const result = await controller.findAll(1, 10, '', null, null);

      expect(result).toEqual(mockResult);
    });
  });

  describe('GET /products/:id', () => {
    it('should return a product', async () => {
      const mockProduct = { id: '1', name: 'Paracetamol' };
      mockService.findOne.mockResolvedValue(mockProduct);

      const result = await controller.findOne('1');

      expect(result).toEqual(mockProduct);
    });
  });

  describe('GET /products/barcode/:barcode', () => {
    it('should return product by barcode', async () => {
      const mockProduct = { id: '1', name: 'Paracetamol' };
      mockService.findByBarcode.mockResolvedValue(mockProduct);

      const result = await controller.findByBarcode('123456789');

      expect(result).toEqual(mockProduct);
    });
  });

  describe('POST /products', () => {
    it('should create a product', async () => {
      const createDto = {
        name: 'Paracetamol',
        productCode: 'PARA001',
        categoryId: 1,
        baseUnitId: 1,
        purchasePrice: 5000,
        sellingPrice: 7000,
      };
      const mockProduct = { id: '1', ...createDto, isActive: true };
      mockService.create.mockResolvedValue(mockProduct);

      const req = { user: { id: 'user-id' }, ip: '127.0.0.1' };
      const result = await controller.create(createDto, req);

      expect(result).toEqual(mockProduct);
    });
  });
});
