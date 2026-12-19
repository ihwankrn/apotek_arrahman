import { Test, TestingModule } from '@nestjs/testing';
import { BadRequestException, ConflictException, NotFoundException } from '@nestjs/common';
import { PaymentMethod, SaleStatus } from '@prisma/client';
import { AuditService } from '../audit/audit.service';
import { PrismaService } from '../prisma/prisma.service';
import { StockService } from '../stock/stock.service';
import { SalesService } from './sales.service';

describe('SalesService', () => {
  let service: SalesService;

  const mockPrisma = {
    product: {
      findMany: jest.fn(),
    },
    sale: {
      findUnique: jest.fn(),
      findMany: jest.fn(),
      count: jest.fn(),
      create: jest.fn(),
      update: jest.fn(),
      aggregate: jest.fn(),
      groupBy: jest.fn(),
    },
    appConfig: {
      findUnique: jest.fn(),
      create: jest.fn(),
    },
    saleItem: {
      groupBy: jest.fn(),
    },
  };

  const mockAudit = {
    log: jest.fn(),
  };

  const mockStockService = {
    runInTransactionWithRetry: jest.fn((cb) => cb(mockPrisma)),
    stockInInTransaction: jest.fn(),
    stockOutInTransaction: jest.fn(),
  };

  beforeEach(async () => {
    const module: TestingModule = await Test.createTestingModule({
      providers: [
        SalesService,
        { provide: PrismaService, useValue: mockPrisma },
        { provide: AuditService, useValue: mockAudit },
        { provide: StockService, useValue: mockStockService },
      ],
    }).compile();

    service = module.get<SalesService>(SalesService);
  });

  afterEach(() => {
    jest.clearAllMocks();
  });

  describe('create', () => {
    it('should create a CASH sale, compute change, and deduct stock via StockService', async () => {
      mockPrisma.sale.findUnique.mockResolvedValue(null);
      mockPrisma.product.findMany.mockResolvedValue([
        {
          id: 'prod-1',
          name: 'Paracetamol 500 mg',
          productCode: 'PARA-1',
          sellingPrice: 7000,
          stock: 20,
          isActive: true,
        },
        {
          id: 'prod-2',
          name: 'Vitamin C',
          productCode: 'VITC-1',
          sellingPrice: 5000,
          stock: 10,
          isActive: true,
        },
      ]);
      const createdSale = {
        id: 'sale-1',
        invoiceNumber: 'INV-2026-001',
        totalAmount: 19000,
        paidAmount: 20000,
        changeAmount: 1000,
        paymentMethod: PaymentMethod.CASH,
        status: SaleStatus.COMPLETED,
      };
      mockPrisma.sale.create.mockResolvedValue(createdSale);

      const result = await service.create(
        {
          invoiceNumber: 'INV-2026-001',
          paymentMethod: PaymentMethod.CASH,
          paidAmount: 20000,
          customerName: 'Budi',
          items: [
            { productId: 'prod-1', quantity: 2 },
            { productId: 'prod-2', quantity: 1 },
          ],
        },
        'cashier-1',
        '127.0.0.1',
      );

      expect(result).toEqual(createdSale);
      expect(mockStockService.stockOutInTransaction).toHaveBeenCalledTimes(2);
      expect(mockStockService.stockOutInTransaction).toHaveBeenNthCalledWith(
        1,
        mockPrisma,
        {
          productId: 'prod-1',
          quantity: 2,
          reason: 'Penjualan (INV-2026-001)',
          reference: 'INV-2026-001',
        },
        'cashier-1',
      );
      expect(mockPrisma.sale.create).toHaveBeenCalledWith(
        expect.objectContaining({
          data: expect.objectContaining({
            invoiceNumber: 'INV-2026-001',
            totalAmount: 19000,
            paidAmount: 20000,
            changeAmount: 1000,
            paymentMethod: PaymentMethod.CASH,
            status: SaleStatus.COMPLETED,
            userId: 'cashier-1',
          }),
        }),
      );
      expect(mockAudit.log).toHaveBeenCalledWith(
        'cashier-1',
        'CREATE_SALE',
        'Sale',
        'sale-1',
        null,
        createdSale,
        '127.0.0.1',
      );
    });

    it('should create a non-cash (QRIS) sale with exact paidAmount and zero change', async () => {
      mockPrisma.sale.findUnique.mockResolvedValue(null);
      mockPrisma.product.findMany.mockResolvedValue([
        {
          id: 'prod-1',
          name: 'Paracetamol',
          productCode: 'PARA-1',
          sellingPrice: 7000,
          stock: 10,
          isActive: true,
        },
      ]);
      mockPrisma.sale.create.mockResolvedValue({
        id: 'sale-2',
        paymentMethod: PaymentMethod.QRIS,
        totalAmount: 14000,
        paidAmount: 14000,
        changeAmount: 0,
      });

      const result = await service.create(
        {
          paymentMethod: PaymentMethod.QRIS,
          paidAmount: 14000,
          items: [{ productId: 'prod-1', quantity: 2 }],
        },
        'cashier-1',
      );

      expect(result.changeAmount).toBe(0);
    });

    it('should reject insufficient stock and not create sale', async () => {
      mockPrisma.sale.findUnique.mockResolvedValue(null);
      mockPrisma.product.findMany.mockResolvedValue([
        {
          id: 'prod-1',
          name: 'Paracetamol',
          productCode: 'PARA-1',
          sellingPrice: 7000,
          stock: 1,
          isActive: true,
        },
      ]);

      await expect(
        service.create(
          {
            paymentMethod: PaymentMethod.CASH,
            paidAmount: 50000,
            items: [{ productId: 'prod-1', quantity: 5 }],
          },
          'cashier-1',
        ),
      ).rejects.toThrow(BadRequestException);
      expect(mockStockService.stockOutInTransaction).not.toHaveBeenCalled();
      expect(mockPrisma.sale.create).not.toHaveBeenCalled();
    });

    it('should reject inactive or missing product', async () => {
      mockPrisma.sale.findUnique.mockResolvedValue(null);
      mockPrisma.product.findMany.mockResolvedValue([]);

      await expect(
        service.create(
          {
            paymentMethod: PaymentMethod.CASH,
            paidAmount: 10000,
            items: [{ productId: 'missing', quantity: 1 }],
          },
          'cashier-1',
        ),
      ).rejects.toThrow(NotFoundException);

      mockPrisma.product.findMany.mockResolvedValue([
        {
          id: 'prod-1',
          name: 'Inactive Drug',
          productCode: 'INA-1',
          sellingPrice: 5000,
          stock: 10,
          isActive: false,
        },
      ]);

      await expect(
        service.create(
          {
            paymentMethod: PaymentMethod.CASH,
            paidAmount: 10000,
            items: [{ productId: 'prod-1', quantity: 1 }],
          },
          'cashier-1',
        ),
      ).rejects.toThrow(BadRequestException);
    });

    it('should reject insufficient cash payment and mismatched non-cash payment', async () => {
      mockPrisma.sale.findUnique.mockResolvedValue(null);
      mockPrisma.product.findMany.mockResolvedValue([
        {
          id: 'prod-1',
          name: 'Paracetamol',
          productCode: 'PARA-1',
          sellingPrice: 7000,
          stock: 10,
          isActive: true,
        },
      ]);

      await expect(
        service.create(
          {
            paymentMethod: PaymentMethod.CASH,
            paidAmount: 5000,
            items: [{ productId: 'prod-1', quantity: 1 }],
          },
          'cashier-1',
        ),
      ).rejects.toThrow(BadRequestException);

      await expect(
        service.create(
          {
            paymentMethod: PaymentMethod.QRIS,
            paidAmount: 10000,
            items: [{ productId: 'prod-1', quantity: 1 }],
          },
          'cashier-1',
        ),
      ).rejects.toThrow(BadRequestException);
    });

    it('should reject invalid quantity, empty items, duplicate products, and duplicate invoice', async () => {
      await expect(
        service.create(
          {
            paymentMethod: PaymentMethod.CASH,
            paidAmount: 0,
            items: [],
          },
          'cashier-1',
        ),
      ).rejects.toThrow(BadRequestException);

      await expect(
        service.create(
          {
            paymentMethod: PaymentMethod.CASH,
            paidAmount: 10000,
            items: [{ productId: 'prod-1', quantity: 0 }],
          },
          'cashier-1',
        ),
      ).rejects.toThrow(BadRequestException);

      await expect(
        service.create(
          {
            paymentMethod: PaymentMethod.CASH,
            paidAmount: 10000,
            items: [
              { productId: 'prod-1', quantity: 1 },
              { productId: 'prod-1', quantity: 2 },
            ],
          },
          'cashier-1',
        ),
      ).rejects.toThrow(BadRequestException);

      mockPrisma.sale.findUnique.mockResolvedValue({ id: 'existing-sale' });
      await expect(
        service.create(
          {
            invoiceNumber: 'INV-DUP',
            paymentMethod: PaymentMethod.CASH,
            paidAmount: 10000,
            items: [{ productId: 'prod-1', quantity: 1 }],
          },
          'cashier-1',
        ),
      ).rejects.toThrow(ConflictException);
    });

    it('should abort transaction and not audit when stockOutInTransaction fails mid-sale', async () => {
      mockPrisma.sale.findUnique.mockResolvedValue(null);
      mockPrisma.product.findMany.mockResolvedValue([
        {
          id: 'prod-1',
          name: 'Paracetamol',
          productCode: 'PARA-1',
          sellingPrice: 5000,
          stock: 10,
          isActive: true,
        },
        {
          id: 'prod-2',
          name: 'Vitamin C',
          productCode: 'VITC-1',
          sellingPrice: 5000,
          stock: 10,
          isActive: true,
        },
      ]);
      mockStockService.stockOutInTransaction
        .mockResolvedValueOnce({ id: 'mov-1' })
        .mockRejectedValueOnce(new ConflictException('Stock changed concurrently'));

      await expect(
        service.create(
          {
            paymentMethod: PaymentMethod.CASH,
            paidAmount: 10000,
            items: [
              { productId: 'prod-1', quantity: 1 },
              { productId: 'prod-2', quantity: 1 },
            ],
          },
          'cashier-1',
        ),
      ).rejects.toThrow(ConflictException);

      expect(mockPrisma.sale.create).not.toHaveBeenCalled();
      expect(mockAudit.log).not.toHaveBeenCalled();
    });

    it('should return existing sale without duplicating stock deduction when Idempotency-Key matches', async () => {
      const existingSale = { id: 'sale-existing', invoiceNumber: 'INV-EXIST' };
      mockPrisma.appConfig.findUnique.mockResolvedValue({
        key: 'idempotency:sale:key-123',
        value: 'sale-existing',
      });
      mockPrisma.sale.findUnique.mockResolvedValue(existingSale);

      const result = await service.create(
        {
          paymentMethod: PaymentMethod.CASH,
          paidAmount: 10000,
          items: [{ productId: 'prod-1', quantity: 1 }],
        },
        'cashier-1',
        '127.0.0.1',
        'key-123',
      );

      expect(result).toEqual(existingSale);
      expect(mockStockService.stockOutInTransaction).not.toHaveBeenCalled();
      expect(mockPrisma.sale.create).not.toHaveBeenCalled();
    });
  });

  describe('voidSale', () => {
    it('should void a COMPLETED sale, restore stock atomically, and audit', async () => {
      const completedSale = {
        id: 'sale-1',
        invoiceNumber: 'INV-2026-001',
        status: SaleStatus.COMPLETED,
        notes: 'Catatan awal',
        items: [
          { productId: 'prod-1', quantity: 2 },
          { productId: 'prod-2', quantity: 1 },
        ],
      };
      const cancelledSale = {
        ...completedSale,
        status: SaleStatus.CANCELLED,
        notes: 'Catatan awal\n[VOID] Salah input',
      };
      mockPrisma.sale.findUnique.mockResolvedValue(completedSale);
      mockStockService.stockInInTransaction.mockResolvedValue({ id: 'mov-in' });
      mockPrisma.sale.update.mockResolvedValue(cancelledSale);

      const result = await service.voidSale('sale-1', 'Salah input', 'owner-1', '127.0.0.1');

      expect(result.status).toBe(SaleStatus.CANCELLED);
      expect(mockStockService.stockInInTransaction).toHaveBeenCalledTimes(2);
      expect(mockAudit.log).toHaveBeenCalledWith(
        'owner-1',
        'VOID_SALE',
        'Sale',
        'sale-1',
        { status: SaleStatus.COMPLETED, notes: 'Catatan awal' },
        {
          status: SaleStatus.CANCELLED,
          notes: 'Catatan awal\n[VOID] Salah input',
          reason: 'Salah input',
        },
        '127.0.0.1',
      );
    });

    it('should reject voiding an already CANCELLED sale', async () => {
      mockPrisma.sale.findUnique.mockResolvedValue({
        id: 'sale-1',
        invoiceNumber: 'INV-2026-001',
        status: SaleStatus.CANCELLED,
        items: [],
      });

      await expect(service.voidSale('sale-1', 'Dup', 'owner-1')).rejects.toThrow(
        BadRequestException,
      );
      expect(mockStockService.stockInInTransaction).not.toHaveBeenCalled();
    });
  });

  describe('findAll and findOne', () => {
    it('should paginate and filter sales by paymentMethod, status, and search', async () => {
      mockPrisma.sale.findMany.mockResolvedValue([{ id: 'sale-1' }]);
      mockPrisma.sale.count.mockResolvedValue(1);

      const result = await service.findAll(2, 5, 'CASH', 'COMPLETED', 'INV-2026');

      expect(result).toEqual({
        data: [{ id: 'sale-1' }],
        total: 1,
        page: 2,
        limit: 5,
      });
      expect(mockPrisma.sale.findMany).toHaveBeenCalledWith(
        expect.objectContaining({
          skip: 5,
          take: 5,
          where: expect.objectContaining({
            paymentMethod: PaymentMethod.CASH,
            status: SaleStatus.COMPLETED,
            OR: expect.any(Array),
          }),
        }),
      );
    });

    it('should throw NotFoundException when sale does not exist', async () => {
      mockPrisma.sale.findUnique.mockResolvedValue(null);
      await expect(service.findOne('missing-sale')).rejects.toThrow(NotFoundException);
    });

    it('should reject invalid date range in findAll', async () => {
      await expect(
        service.findAll(1, 10, undefined, undefined, undefined, '2026-12-10', '2026-12-01'),
      ).rejects.toThrow(BadRequestException);
    });
  });

  describe('getReportSummary', () => {
    it('should aggregate revenue, payment breakdown, top products, and trend', async () => {
      mockPrisma.sale.aggregate.mockResolvedValue({
        _sum: { totalAmount: 35000 },
        _count: { id: 2 },
      });
      mockPrisma.sale.groupBy.mockResolvedValue([
        { paymentMethod: PaymentMethod.CASH, _count: { id: 1 }, _sum: { totalAmount: 20000 } },
        { paymentMethod: PaymentMethod.QRIS, _count: { id: 1 }, _sum: { totalAmount: 15000 } },
      ]);
      mockPrisma.saleItem.groupBy.mockResolvedValue([
        {
          productId: 'prod-1',
          productName: 'Paracetamol',
          productCode: 'PARA-1',
          _sum: { quantity: 5, subtotal: 35000 },
        },
      ]);
      mockPrisma.sale.findMany.mockResolvedValue([
        { createdAt: new Date('2026-12-01T10:00:00Z'), totalAmount: 20000 },
        { createdAt: new Date('2026-12-01T14:00:00Z'), totalAmount: 15000 },
      ]);

      const report = await service.getReportSummary(
        '2026-12-01T00:00:00Z',
        '2026-12-01T23:59:59Z',
        'day',
      );

      expect(report.totalRevenue).toBe(35000);
      expect(report.transactionCount).toBe(2);
      expect(report.averageTransaction).toBe(17500);
      expect(report.paymentMethodBreakdown).toHaveLength(2);
      expect(report.topProducts[0].totalQuantity).toBe(5);
      expect(report.trend).toEqual([{ period: '2026-12-01', count: 2, totalAmount: 35000 }]);
    });
  });
});
