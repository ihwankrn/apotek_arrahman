import { Test, TestingModule } from '@nestjs/testing';
import { ProductsService } from './products.service';
import { PrismaService } from '../prisma/prisma.service';
import { AuditService } from '../audit/audit.service';
import { ConflictException, NotFoundException } from '@nestjs/common';

describe('ProductsService', () => {
  let service: ProductsService;

  const mockPrisma = {
    product: {
      findMany: jest.fn(),
      findUnique: jest.fn(),
      create: jest.fn(),
      update: jest.fn(),
      count: jest.fn(),
    },
    productBarcode: {
      findUnique: jest.fn(),
      findMany: jest.fn(),
      createMany: jest.fn(),
      deleteMany: jest.fn(),
    },
    productUnit: {
      createMany: jest.fn(),
      deleteMany: jest.fn(),
    },
    stockMovement: {
      create: jest.fn(),
    },
    category: {
      findUnique: jest.fn(),
    },
    unit: {
      findUnique: jest.fn(),
    },
    supplier: {
      findUnique: jest.fn(),
    },
    $transaction: jest.fn((cb) => cb(mockPrisma)),
  };

  const mockAudit = {
    log: jest.fn(),
  };

  beforeEach(async () => {
    const module: TestingModule = await Test.createTestingModule({
      providers: [
        ProductsService,
        { provide: PrismaService, useValue: mockPrisma },
        { provide: AuditService, useValue: mockAudit },
      ],
    }).compile();

    service = module.get<ProductsService>(ProductsService);
  });

  afterEach(() => {
    jest.clearAllMocks();
  });

  describe('findAll', () => {
    it('should return paginated products', async () => {
      const mockProducts = [
        { id: '1', name: 'Paracetamol', productCode: 'PARA001', isActive: true },
      ];
      mockPrisma.product.findMany.mockResolvedValue(mockProducts);
      mockPrisma.product.count.mockResolvedValue(1);

      const result = await service.findAll(1, 10);

      expect(result).toEqual({ data: mockProducts, total: 1, page: 1, limit: 10 });
    });
  });

  describe('findOne', () => {
    it('should return a product by id', async () => {
      const mockProduct = { id: '1', name: 'Paracetamol', productCode: 'PARA001' };
      mockPrisma.product.findUnique.mockResolvedValue(mockProduct);

      const result = await service.findOne('1');

      expect(result).toEqual(mockProduct);
    });

    it('should throw NotFoundException if product not found', async () => {
      mockPrisma.product.findUnique.mockResolvedValue(null);

      await expect(service.findOne('999')).rejects.toThrow(NotFoundException);
    });
  });

  describe('create', () => {
    it('should create a product with transaction', async () => {
      const createDto = {
        name: 'Paracetamol',
        productCode: 'PARA001',
        categoryId: 1,
        baseUnitId: 1,
        purchasePrice: 5000,
        sellingPrice: 7000,
      };
      const createdProduct = { id: '1', ...createDto };

      mockPrisma.category.findUnique.mockResolvedValue({ id: 1, name: 'Obat Bebas' });
      mockPrisma.unit.findUnique.mockResolvedValue({ id: 1, name: 'Tablet' });
      mockPrisma.product.findUnique
        .mockResolvedValueOnce(null)
        .mockResolvedValueOnce(createdProduct);
      mockPrisma.product.create.mockResolvedValue(createdProduct);

      const result = await service.create(createDto, 'user-id', '127.0.0.1');

      expect(result).toEqual(createdProduct);
      expect(mockPrisma.category.findUnique).toHaveBeenCalled();
      expect(mockPrisma.unit.findUnique).toHaveBeenCalled();
      expect(mockAudit.log).toHaveBeenCalled();
    });

    it('should record an opening balance movement when initial stock is provided', async () => {
      const createDto = {
        name: 'Paracetamol',
        productCode: 'PARA001',
        categoryId: 1,
        baseUnitId: 1,
        purchasePrice: 5000,
        sellingPrice: 7000,
        stock: 12,
      };
      const createdProduct = { id: '1', ...createDto };

      mockPrisma.category.findUnique.mockResolvedValue({ id: 1, name: 'Obat Bebas' });
      mockPrisma.unit.findUnique.mockResolvedValue({ id: 1, name: 'Tablet' });
      mockPrisma.product.findUnique
        .mockResolvedValueOnce(null)
        .mockResolvedValueOnce(createdProduct);
      mockPrisma.product.create.mockResolvedValue(createdProduct);
      mockPrisma.stockMovement.create.mockResolvedValue({ id: 'movement-1' });

      await service.create(createDto, 'user-id');

      expect(mockPrisma.stockMovement.create).toHaveBeenCalledWith({
        data: {
          productId: '1',
          type: 'OPENING_BALANCE',
          quantity: 12,
          stockBefore: 0,
          stockAfter: 12,
          reason: 'Initial stock on product creation',
          userId: 'user-id',
        },
      });
    });

    it('should not record an opening balance movement when initial stock is zero', async () => {
      const createDto = {
        name: 'Paracetamol',
        productCode: 'PARA001',
        categoryId: 1,
        baseUnitId: 1,
        purchasePrice: 5000,
        sellingPrice: 7000,
      };
      const createdProduct = { id: '1', ...createDto };

      mockPrisma.category.findUnique.mockResolvedValue({ id: 1, name: 'Obat Bebas' });
      mockPrisma.unit.findUnique.mockResolvedValue({ id: 1, name: 'Tablet' });
      mockPrisma.product.findUnique
        .mockResolvedValueOnce(null)
        .mockResolvedValueOnce(createdProduct);
      mockPrisma.product.create.mockResolvedValue(createdProduct);

      await service.create(createDto, 'user-id');

      expect(mockPrisma.stockMovement.create).not.toHaveBeenCalled();
    });

    it('should throw ConflictException if productCode exists', async () => {
      const createDto = {
        name: 'Paracetamol',
        productCode: 'PARA001',
        categoryId: 1,
        baseUnitId: 1,
        purchasePrice: 5000,
        sellingPrice: 7000,
      };

      mockPrisma.category.findUnique.mockResolvedValue({ id: 1 });
      mockPrisma.unit.findUnique.mockResolvedValue({ id: 1 });
      mockPrisma.product.findUnique.mockResolvedValue({ id: '1', productCode: 'PARA001' });

      await expect(service.create(createDto, 'user-id')).rejects.toThrow(ConflictException);
    });
  });
});
