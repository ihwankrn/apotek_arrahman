import { Test, TestingModule } from '@nestjs/testing';
import { BadRequestException, ConflictException, NotFoundException } from '@nestjs/common';
import { PurchaseStatus } from '@prisma/client';
import { AuditService } from '../audit/audit.service';
import { PrismaService } from '../prisma/prisma.service';
import { StockService } from '../stock/stock.service';
import { PurchasesService } from './purchases.service';

describe('PurchasesService', () => {
  let service: PurchasesService;

  const mockPrisma = {
    supplier: {
      findUnique: jest.fn(),
    },
    product: {
      findMany: jest.fn(),
    },
    purchase: {
      findUnique: jest.fn(),
      findMany: jest.fn(),
      count: jest.fn(),
      create: jest.fn(),
      updateMany: jest.fn(),
    },
  };

  const mockAudit = {
    log: jest.fn(),
  };

  const mockStockService = {
    runInTransactionWithRetry: jest.fn((cb) => cb(mockPrisma)),
    stockInInTransaction: jest.fn(),
  };

  beforeEach(async () => {
    const module: TestingModule = await Test.createTestingModule({
      providers: [
        PurchasesService,
        { provide: PrismaService, useValue: mockPrisma },
        { provide: AuditService, useValue: mockAudit },
        { provide: StockService, useValue: mockStockService },
      ],
    }).compile();

    service = module.get<PurchasesService>(PurchasesService);
  });

  afterEach(() => {
    jest.clearAllMocks();
  });

  describe('create', () => {
    it('should create a DRAFT purchase with multiple items and backend-calculated totals', async () => {
      mockPrisma.supplier.findUnique.mockResolvedValue({
        id: 1,
        name: 'PT Farmasi',
        isActive: true,
      });
      mockPrisma.product.findMany.mockResolvedValue([
        { id: 'prod-1', name: 'Paracetamol', productCode: 'PARA-1', isActive: true },
        { id: 'prod-2', name: 'Amoxicillin', productCode: 'AMOX-1', isActive: true },
      ]);
      mockPrisma.purchase.findUnique.mockResolvedValue(null);
      const createdPurchase = {
        id: 'purchase-1',
        purchaseNumber: 'PO-2026-001',
        supplierId: 1,
        status: PurchaseStatus.DRAFT,
        totalAmount: 55000,
      };
      mockPrisma.purchase.create.mockResolvedValue(createdPurchase);

      const result = await service.create(
        {
          purchaseNumber: 'PO-2026-001',
          supplierId: 1,
          notes: 'Order bulanan',
          items: [
            { productId: 'prod-1', quantity: 10, purchasePrice: 2500.5 },
            { productId: 'prod-2', quantity: 5, purchasePrice: 6000 },
          ],
        },
        'user-1',
        '127.0.0.1',
      );

      expect(result).toEqual(createdPurchase);
      expect(mockStockService.stockInInTransaction).not.toHaveBeenCalled();
      expect(mockPrisma.purchase.create).toHaveBeenCalledWith(
        expect.objectContaining({
          data: expect.objectContaining({
            purchaseNumber: 'PO-2026-001',
            supplierId: 1,
            status: PurchaseStatus.DRAFT,
            totalAmount: 55005,
            createdById: 'user-1',
            items: {
              create: [
                {
                  productId: 'prod-1',
                  productName: 'Paracetamol',
                  productCode: 'PARA-1',
                  quantity: 10,
                  purchasePrice: 2500.5,
                  subtotal: 25005,
                },
                {
                  productId: 'prod-2',
                  productName: 'Amoxicillin',
                  productCode: 'AMOX-1',
                  quantity: 5,
                  purchasePrice: 6000,
                  subtotal: 30000,
                },
              ],
            },
          }),
        }),
      );
      expect(mockAudit.log).toHaveBeenCalledWith(
        'user-1',
        'CREATE_PURCHASE',
        'Purchase',
        'purchase-1',
        null,
        createdPurchase,
        '127.0.0.1',
      );
    });

    it('should reject duplicate purchaseNumber', async () => {
      mockPrisma.supplier.findUnique.mockResolvedValue({ id: 1, isActive: true });
      mockPrisma.product.findMany.mockResolvedValue([
        { id: 'prod-1', name: 'Paracetamol', productCode: 'PARA-1', isActive: true },
      ]);
      mockPrisma.purchase.findUnique.mockResolvedValue({ id: 'existing-id' });

      await expect(
        service.create(
          {
            purchaseNumber: 'PO-DUP',
            supplierId: 1,
            items: [{ productId: 'prod-1', quantity: 2, purchasePrice: 1000 }],
          },
          'user-1',
        ),
      ).rejects.toThrow(ConflictException);
    });

    it('should reject duplicate products in items', async () => {
      await expect(
        service.create(
          {
            supplierId: 1,
            items: [
              { productId: 'prod-1', quantity: 2, purchasePrice: 1000 },
              { productId: 'prod-1', quantity: 3, purchasePrice: 1000 },
            ],
          },
          'user-1',
        ),
      ).rejects.toThrow(BadRequestException);
    });

    it('should reject invalid quantity and negative purchase price', async () => {
      await expect(
        service.create(
          {
            supplierId: 1,
            items: [{ productId: 'prod-1', quantity: 0, purchasePrice: 1000 }],
          },
          'user-1',
        ),
      ).rejects.toThrow(BadRequestException);

      await expect(
        service.create(
          {
            supplierId: 1,
            items: [{ productId: 'prod-1', quantity: 1, purchasePrice: -50 }],
          },
          'user-1',
        ),
      ).rejects.toThrow(BadRequestException);
    });

    it('should reject missing or inactive supplier', async () => {
      mockPrisma.supplier.findUnique.mockResolvedValue(null);
      await expect(
        service.create(
          {
            supplierId: 999,
            items: [{ productId: 'prod-1', quantity: 1, purchasePrice: 1000 }],
          },
          'user-1',
        ),
      ).rejects.toThrow(NotFoundException);

      mockPrisma.supplier.findUnique.mockResolvedValue({ id: 1, isActive: false });
      await expect(
        service.create(
          {
            supplierId: 1,
            items: [{ productId: 'prod-1', quantity: 1, purchasePrice: 1000 }],
          },
          'user-1',
        ),
      ).rejects.toThrow(BadRequestException);
    });

    it('should reject missing or inactive product', async () => {
      mockPrisma.supplier.findUnique.mockResolvedValue({ id: 1, isActive: true });
      mockPrisma.product.findMany.mockResolvedValue([]);

      await expect(
        service.create(
          {
            supplierId: 1,
            items: [{ productId: 'missing-prod', quantity: 1, purchasePrice: 1000 }],
          },
          'user-1',
        ),
      ).rejects.toThrow(NotFoundException);

      mockPrisma.product.findMany.mockResolvedValue([
        { id: 'prod-1', name: 'Inactive Drug', productCode: 'INA-1', isActive: false },
      ]);
      await expect(
        service.create(
          {
            supplierId: 1,
            items: [{ productId: 'prod-1', quantity: 1, purchasePrice: 1000 }],
          },
          'user-1',
        ),
      ).rejects.toThrow(BadRequestException);
    });
  });

  describe('findAll and findOne', () => {
    it('should paginate and filter purchases by status, supplierId, and search', async () => {
      mockPrisma.purchase.findMany.mockResolvedValue([{ id: 'p-1' }]);
      mockPrisma.purchase.count.mockResolvedValue(1);

      const result = await service.findAll(2, 5, 'DRAFT', 3, 'PO-2026');

      expect(result).toEqual({
        data: [{ id: 'p-1' }],
        total: 1,
        page: 2,
        limit: 5,
      });
      expect(mockPrisma.purchase.findMany).toHaveBeenCalledWith(
        expect.objectContaining({
          skip: 5,
          take: 5,
          where: expect.objectContaining({
            status: PurchaseStatus.DRAFT,
            supplierId: 3,
            OR: expect.any(Array),
          }),
        }),
      );
    });

    it('should throw NotFoundException when purchase does not exist', async () => {
      mockPrisma.purchase.findUnique.mockResolvedValue(null);
      await expect(service.findOne('missing-id')).rejects.toThrow(NotFoundException);
    });
  });

  describe('receive', () => {
    it('should atomically receive DRAFT purchase and record STOCK_IN movements with purchaseNumber reference', async () => {
      const draftPurchase = {
        id: 'purchase-1',
        purchaseNumber: 'PO-2026-001',
        status: PurchaseStatus.DRAFT,
        items: [
          { id: 'item-1', productId: 'prod-1', quantity: 10 },
          { id: 'item-2', productId: 'prod-2', quantity: 5 },
        ],
      };
      const receivedPurchase = {
        ...draftPurchase,
        status: PurchaseStatus.RECEIVED,
        receivedById: 'user-1',
      };
      mockPrisma.purchase.findUnique
        .mockResolvedValueOnce(draftPurchase)
        .mockResolvedValueOnce(receivedPurchase);
      mockPrisma.purchase.updateMany.mockResolvedValue({ count: 1 });
      mockStockService.stockInInTransaction
        .mockResolvedValueOnce({ id: 'mov-1', productId: 'prod-1', quantity: 10 })
        .mockResolvedValueOnce({ id: 'mov-2', productId: 'prod-2', quantity: 5 });

      const result = await service.receive('purchase-1', 'user-1', '127.0.0.1');

      expect(result.purchase).toEqual(receivedPurchase);
      expect(result.movements).toHaveLength(2);
      expect(mockStockService.stockInInTransaction).toHaveBeenNthCalledWith(
        1,
        mockPrisma,
        {
          productId: 'prod-1',
          quantity: 10,
          reason: 'Purchase receipt (PO-2026-001)',
          reference: 'PO-2026-001',
        },
        'user-1',
      );
      expect(mockStockService.stockInInTransaction).toHaveBeenNthCalledWith(
        2,
        mockPrisma,
        {
          productId: 'prod-2',
          quantity: 5,
          reason: 'Purchase receipt (PO-2026-001)',
          reference: 'PO-2026-001',
        },
        'user-1',
      );
      expect(mockAudit.log).toHaveBeenCalledWith(
        'user-1',
        'RECEIVE_PURCHASE',
        'Purchase',
        'purchase-1',
        { status: PurchaseStatus.DRAFT },
        { status: PurchaseStatus.RECEIVED, movementIds: ['mov-1', 'mov-2'] },
        '127.0.0.1',
      );
    });

    it('should reject repeated receiving of a RECEIVED purchase', async () => {
      mockPrisma.purchase.findUnique.mockResolvedValue({
        id: 'purchase-1',
        status: PurchaseStatus.RECEIVED,
        items: [],
      });

      await expect(service.receive('purchase-1', 'user-1')).rejects.toThrow(BadRequestException);
      expect(mockStockService.stockInInTransaction).not.toHaveBeenCalled();
    });

    it('should reject receiving a CANCELLED purchase', async () => {
      mockPrisma.purchase.findUnique.mockResolvedValue({
        id: 'purchase-1',
        status: PurchaseStatus.CANCELLED,
        items: [],
      });

      await expect(service.receive('purchase-1', 'user-1')).rejects.toThrow(BadRequestException);
      expect(mockStockService.stockInInTransaction).not.toHaveBeenCalled();
    });

    it('should propagate error and not audit when transaction fails mid-receipt', async () => {
      mockPrisma.purchase.findUnique.mockResolvedValue({
        id: 'purchase-1',
        purchaseNumber: 'PO-2026-001',
        status: PurchaseStatus.DRAFT,
        items: [
          { id: 'item-1', productId: 'prod-1', quantity: 10 },
          { id: 'item-2', productId: 'prod-2', quantity: 5 },
        ],
      });
      mockPrisma.purchase.updateMany.mockResolvedValue({ count: 1 });
      mockStockService.stockInInTransaction
        .mockResolvedValueOnce({ id: 'mov-1' })
        .mockRejectedValueOnce(new BadRequestException('Product is inactive'));

      await expect(service.receive('purchase-1', 'user-1')).rejects.toThrow(BadRequestException);
      expect(mockAudit.log).not.toHaveBeenCalled();
    });
  });

  describe('cancel', () => {
    it('should cancel a DRAFT purchase without touching stock', async () => {
      const draft = { id: 'purchase-1', status: PurchaseStatus.DRAFT };
      const cancelled = { id: 'purchase-1', status: PurchaseStatus.CANCELLED };
      mockPrisma.purchase.findUnique.mockResolvedValueOnce(draft).mockResolvedValueOnce(cancelled);
      mockPrisma.purchase.updateMany.mockResolvedValue({ count: 1 });

      const result = await service.cancel('purchase-1', 'user-1', '127.0.0.1');

      expect(result).toEqual(cancelled);
      expect(mockStockService.stockInInTransaction).not.toHaveBeenCalled();
      expect(mockAudit.log).toHaveBeenCalledWith(
        'user-1',
        'CANCEL_PURCHASE',
        'Purchase',
        'purchase-1',
        { status: PurchaseStatus.DRAFT },
        { status: PurchaseStatus.CANCELLED },
        '127.0.0.1',
      );
    });

    it('should reject cancelling a RECEIVED purchase', async () => {
      mockPrisma.purchase.findUnique.mockResolvedValue({
        id: 'purchase-1',
        status: PurchaseStatus.RECEIVED,
      });

      await expect(service.cancel('purchase-1', 'user-1')).rejects.toThrow(BadRequestException);
    });
  });
});
