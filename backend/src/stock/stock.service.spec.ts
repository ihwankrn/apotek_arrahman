import { Test, TestingModule } from '@nestjs/testing';
import { BadRequestException, ConflictException, NotFoundException } from '@nestjs/common';
import { StockService } from './stock.service';
import { PrismaService } from '../prisma/prisma.service';
import { AuditService } from '../audit/audit.service';

describe('StockService', () => {
  let service: StockService;

  const mockPrisma = {
    product: {
      findUnique: jest.fn(),
      findMany: jest.fn(),
      updateMany: jest.fn(),
    },
    stockMovement: {
      create: jest.fn(),
      findMany: jest.fn(),
      findFirst: jest.fn(),
      count: jest.fn(),
    },
    $transaction: jest.fn((cb) => cb(mockPrisma)),
  };

  const mockAudit = {
    log: jest.fn(),
  };

  beforeEach(async () => {
    const module: TestingModule = await Test.createTestingModule({
      providers: [
        StockService,
        { provide: PrismaService, useValue: mockPrisma },
        { provide: AuditService, useValue: mockAudit },
      ],
    }).compile();

    service = module.get<StockService>(StockService);
  });

  afterEach(() => {
    jest.clearAllMocks();
  });

  describe('stockIn', () => {
    it('should increase stock and record a movement', async () => {
      const movement = {
        id: 'movement-1',
        productId: 'product-1',
        type: 'STOCK_IN',
        quantity: 3,
        stockBefore: 5,
        stockAfter: 8,
      };
      mockPrisma.product.findUnique.mockResolvedValue({
        id: 'product-1',
        name: 'Paracetamol',
        stock: 5,
        isActive: true,
      });
      mockPrisma.product.updateMany.mockResolvedValue({ count: 1 });
      mockPrisma.stockMovement.create.mockResolvedValue(movement);

      const result = await service.stockIn(
        { productId: 'product-1', quantity: 3, reference: 'DO-001' },
        'user-1',
        '127.0.0.1',
      );

      expect(result).toEqual(movement);
      expect(mockPrisma.product.updateMany).toHaveBeenCalledWith({
        where: { id: 'product-1', stock: 5 },
        data: { stock: 8 },
      });
      expect(mockPrisma.stockMovement.create).toHaveBeenCalledWith(
        expect.objectContaining({
          data: expect.objectContaining({
            productId: 'product-1',
            type: 'STOCK_IN',
            quantity: 3,
            stockBefore: 5,
            stockAfter: 8,
            reference: 'DO-001',
            userId: 'user-1',
          }),
        }),
      );
      expect(mockAudit.log).toHaveBeenCalledWith(
        'user-1',
        'STOCK_IN',
        'StockMovement',
        'movement-1',
        null,
        movement,
        '127.0.0.1',
      );
    });

    it('should reject a non-positive quantity before touching the database', async () => {
      await expect(
        service.stockIn({ productId: 'product-1', quantity: 0 }, 'user-1'),
      ).rejects.toThrow(BadRequestException);
      await expect(
        service.stockIn({ productId: 'product-1', quantity: -2 }, 'user-1'),
      ).rejects.toThrow(BadRequestException);

      expect(mockPrisma.$transaction).not.toHaveBeenCalled();
    });

    it('should throw NotFoundException when the product does not exist', async () => {
      mockPrisma.product.findUnique.mockResolvedValue(null);

      await expect(
        service.stockIn({ productId: 'missing', quantity: 1 }, 'user-1'),
      ).rejects.toThrow(NotFoundException);
      expect(mockPrisma.stockMovement.create).not.toHaveBeenCalled();
    });

    it('should reject stock changes for inactive products', async () => {
      mockPrisma.product.findUnique.mockResolvedValue({
        id: 'product-1',
        stock: 5,
        isActive: false,
      });

      await expect(
        service.stockIn({ productId: 'product-1', quantity: 1 }, 'user-1'),
      ).rejects.toThrow(BadRequestException);
      expect(mockPrisma.product.updateMany).not.toHaveBeenCalled();
    });
  });

  describe('stockOut', () => {
    it('should decrease stock and record a movement', async () => {
      const movement = {
        id: 'movement-2',
        productId: 'product-1',
        type: 'STOCK_OUT',
        quantity: 2,
        stockBefore: 5,
        stockAfter: 3,
      };
      mockPrisma.product.findUnique.mockResolvedValue({
        id: 'product-1',
        stock: 5,
        isActive: true,
      });
      mockPrisma.product.updateMany.mockResolvedValue({ count: 1 });
      mockPrisma.stockMovement.create.mockResolvedValue(movement);

      const result = await service.stockOut({ productId: 'product-1', quantity: 2 }, 'user-1');

      expect(result).toEqual(movement);
      expect(mockPrisma.product.updateMany).toHaveBeenCalledWith({
        where: { id: 'product-1', stock: 5 },
        data: { stock: 3 },
      });
      expect(mockPrisma.stockMovement.create).toHaveBeenCalledWith(
        expect.objectContaining({
          data: expect.objectContaining({ type: 'STOCK_OUT', stockBefore: 5, stockAfter: 3 }),
        }),
      );
    });

    it('should reject operations that would make stock negative', async () => {
      mockPrisma.product.findUnique.mockResolvedValue({
        id: 'product-1',
        stock: 1,
        isActive: true,
      });

      await expect(
        service.stockOut({ productId: 'product-1', quantity: 5 }, 'user-1'),
      ).rejects.toThrow(BadRequestException);
      expect(mockPrisma.product.updateMany).not.toHaveBeenCalled();
      expect(mockPrisma.stockMovement.create).not.toHaveBeenCalled();
    });
  });

  describe('adjust', () => {
    it('should correct stock downwards and record the difference', async () => {
      const movement = {
        id: 'movement-3',
        productId: 'product-1',
        type: 'STOCK_ADJUSTMENT',
        quantity: 3,
        stockBefore: 10,
        stockAfter: 7,
      };
      mockPrisma.product.findUnique.mockResolvedValue({
        id: 'product-1',
        stock: 10,
        isActive: true,
      });
      mockPrisma.product.updateMany.mockResolvedValue({ count: 1 });
      mockPrisma.stockMovement.create.mockResolvedValue(movement);

      const result = await service.adjust(
        { productId: 'product-1', actualStock: 7, reason: 'Stock opname' },
        'user-1',
      );

      expect(result).toEqual({ difference: -3, movement });
      expect(mockPrisma.product.updateMany).toHaveBeenCalledWith({
        where: { id: 'product-1', stock: 10 },
        data: { stock: 7 },
      });
      expect(mockPrisma.stockMovement.create).toHaveBeenCalledWith(
        expect.objectContaining({
          data: expect.objectContaining({
            type: 'STOCK_ADJUSTMENT',
            quantity: 3,
            stockBefore: 10,
            stockAfter: 7,
            reason: 'Stock opname',
          }),
        }),
      );
    });

    it('should correct stock upwards and record the difference', async () => {
      const movement = {
        id: 'movement-4',
        type: 'STOCK_ADJUSTMENT',
        quantity: 5,
        stockBefore: 10,
        stockAfter: 15,
      };
      mockPrisma.product.findUnique.mockResolvedValue({
        id: 'product-1',
        stock: 10,
        isActive: true,
      });
      mockPrisma.product.updateMany.mockResolvedValue({ count: 1 });
      mockPrisma.stockMovement.create.mockResolvedValue(movement);

      const result = await service.adjust({ productId: 'product-1', actualStock: 15 }, 'user-1');

      expect(result).toEqual({ difference: 5, movement });
      expect(mockPrisma.product.updateMany).toHaveBeenCalledWith({
        where: { id: 'product-1', stock: 10 },
        data: { stock: 15 },
      });
    });

    it('should reject a negative actual stock value', async () => {
      await expect(
        service.adjust({ productId: 'product-1', actualStock: -1 }, 'user-1'),
      ).rejects.toThrow(BadRequestException);
      expect(mockPrisma.$transaction).not.toHaveBeenCalled();
    });
  });

  describe('atomicity and concurrency', () => {
    it('should not create a movement when the stock update fails', async () => {
      mockPrisma.product.findUnique.mockResolvedValue({
        id: 'product-1',
        stock: 5,
        isActive: true,
      });
      mockPrisma.product.updateMany.mockResolvedValue({ count: 0 });

      await expect(
        service.stockIn({ productId: 'product-1', quantity: 1 }, 'user-1'),
      ).rejects.toThrow(ConflictException);

      expect(mockPrisma.stockMovement.create).not.toHaveBeenCalled();
    });

    it('should retry when stock is modified concurrently and then succeed', async () => {
      const movement = {
        id: 'movement-5',
        type: 'STOCK_IN',
        quantity: 1,
        stockBefore: 5,
        stockAfter: 6,
      };
      mockPrisma.product.findUnique.mockResolvedValue({
        id: 'product-1',
        stock: 5,
        isActive: true,
      });
      mockPrisma.product.updateMany
        .mockResolvedValueOnce({ count: 0 })
        .mockResolvedValueOnce({ count: 1 });
      mockPrisma.stockMovement.create.mockResolvedValue(movement);

      const result = await service.stockIn({ productId: 'product-1', quantity: 1 }, 'user-1');

      expect(result).toEqual(movement);
      expect(mockPrisma.product.updateMany).toHaveBeenCalledTimes(2);
      expect(mockPrisma.stockMovement.create).toHaveBeenCalledTimes(1);
    });

    it('should give up after repeated concurrent modifications', async () => {
      mockPrisma.product.findUnique.mockResolvedValue({
        id: 'product-1',
        stock: 5,
        isActive: true,
      });
      mockPrisma.product.updateMany.mockResolvedValue({ count: 0 });

      await expect(
        service.stockIn({ productId: 'product-1', quantity: 1 }, 'user-1'),
      ).rejects.toThrow(ConflictException);

      expect(mockPrisma.product.updateMany).toHaveBeenCalledTimes(3);
      expect(mockPrisma.stockMovement.create).not.toHaveBeenCalled();
    });
  });

  describe('initializeOpeningBalances', () => {
    it('should create opening balances for products that have stock but no history', async () => {
      const movement = {
        id: 'movement-6',
        productId: 'product-2',
        type: 'OPENING_BALANCE',
        quantity: 4,
        stockBefore: 0,
        stockAfter: 4,
      };
      mockPrisma.product.findMany.mockResolvedValue([
        { id: 'product-1', name: 'Product 1', stock: 10 },
        { id: 'product-2', name: 'Product 2', stock: 4 },
      ]);
      mockPrisma.stockMovement.findMany.mockResolvedValue([{ productId: 'product-1' }]);
      mockPrisma.stockMovement.findFirst.mockResolvedValue(null);
      mockPrisma.stockMovement.create.mockResolvedValue(movement);

      const result = await service.initializeOpeningBalances('user-1');

      expect(result.initialized).toBe(1);
      expect(result.skipped).toBe(1);
      expect(result.movements).toEqual([movement]);
      expect(mockPrisma.stockMovement.create).toHaveBeenCalledWith(
        expect.objectContaining({
          data: expect.objectContaining({
            productId: 'product-2',
            type: 'OPENING_BALANCE',
            quantity: 4,
            stockBefore: 0,
            stockAfter: 4,
            userId: 'user-1',
          }),
        }),
      );
    });

    it('should be idempotent when a movement already exists for a product', async () => {
      mockPrisma.product.findMany.mockResolvedValue([
        { id: 'product-1', name: 'Product 1', stock: 10 },
      ]);
      mockPrisma.stockMovement.findMany.mockResolvedValue([]);
      mockPrisma.stockMovement.findFirst.mockResolvedValue({ id: 'existing' });

      const result = await service.initializeOpeningBalances('user-1');

      expect(result.initialized).toBe(0);
      expect(result.skipped).toBe(1);
      expect(mockPrisma.stockMovement.create).not.toHaveBeenCalled();
    });

    it('should do nothing when no product has stock', async () => {
      mockPrisma.product.findMany.mockResolvedValue([]);

      const result = await service.initializeOpeningBalances('user-1');

      expect(result).toEqual({ initialized: 0, skipped: 0, movements: [] });
      expect(mockPrisma.product.findMany).toHaveBeenCalledWith(
        expect.objectContaining({ where: { stock: { gt: 0 } } }),
      );
      expect(mockPrisma.stockMovement.findMany).not.toHaveBeenCalled();
    });
  });

  describe('findMovements', () => {
    it('should return paginated movements with filters', async () => {
      const movements = [{ id: 'movement-1' }];
      mockPrisma.stockMovement.findMany.mockResolvedValue(movements);
      mockPrisma.stockMovement.count.mockResolvedValue(1);

      const result = await service.findMovements(1, 10, 'product-1', 'STOCK_IN', 'DO-001');

      expect(result).toEqual({ data: movements, total: 1, page: 1, limit: 10 });
      expect(mockPrisma.stockMovement.findMany).toHaveBeenCalledWith(
        expect.objectContaining({
          where: expect.objectContaining({
            productId: 'product-1',
            type: 'STOCK_IN',
            OR: expect.any(Array),
          }),
          skip: 0,
          take: 10,
        }),
      );
    });

    it('should reject an unknown movement type', async () => {
      await expect(service.findMovements(1, 10, undefined, 'UNKNOWN')).rejects.toThrow(
        BadRequestException,
      );
    });
  });

  describe('findProductMovements', () => {
    it('should throw NotFoundException when the product does not exist', async () => {
      mockPrisma.product.findUnique.mockResolvedValue(null);

      await expect(service.findProductMovements('missing')).rejects.toThrow(NotFoundException);
    });
  });
});
