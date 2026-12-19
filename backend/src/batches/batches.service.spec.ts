import { ConflictException, NotFoundException } from '@nestjs/common';
import { BatchesService } from './batches.service';

describe('BatchesService', () => {
  const mockPrisma = {
    product: {
      findUnique: jest.fn(),
    },
    productBatch: {
      findMany: jest.fn(),
      findUnique: jest.fn(),
      count: jest.fn(),
      create: jest.fn(),
      update: jest.fn(),
    },
  };

  const mockAudit = {
    log: jest.fn(),
  };

  let service: BatchesService;

  beforeEach(() => {
    jest.clearAllMocks();
    service = new BatchesService(mockPrisma as any, mockAudit as any);
  });

  const sampleProduct = {
    id: 'prod-1',
    name: 'Paracetamol 500mg',
    productCode: 'PARA-500',
    stock: 100,
    isActive: true,
    baseUnit: { id: 1, name: 'Strip', symbol: 'str' },
  };

  it('lists batches and classifies expiry status accurately', async () => {
    const yesterday = new Date(Date.now() - 86400000 * 2);
    const nextWeek = new Date(Date.now() + 86400000 * 7);
    const nextYear = new Date(Date.now() + 86400000 * 365);

    mockPrisma.productBatch.findMany.mockResolvedValue([
      {
        id: 'b-1',
        productId: 'prod-1',
        batchNumber: 'B-OLD',
        expiryDate: yesterday,
        initialQuantity: 20,
        remainingQuantity: 5,
        purchasePrice: '2000',
        isActive: true,
        product: sampleProduct,
      },
      {
        id: 'b-2',
        productId: 'prod-1',
        batchNumber: 'B-SOON',
        expiryDate: nextWeek,
        initialQuantity: 30,
        remainingQuantity: 30,
        purchasePrice: '2100',
        isActive: true,
        product: sampleProduct,
      },
      {
        id: 'b-3',
        productId: 'prod-1',
        batchNumber: 'B-SAFE',
        expiryDate: nextYear,
        initialQuantity: 50,
        remainingQuantity: 50,
        purchasePrice: null,
        isActive: true,
        product: sampleProduct,
      },
    ]);
    mockPrisma.productBatch.count.mockResolvedValue(3);

    const result = await service.findAll({ page: 1, limit: 20, daysAhead: 30 });

    expect(result.data).toHaveLength(3);
    expect(result.data[0].expiryStatus).toBe('EXPIRED');
    expect(result.data[1].expiryStatus).toBe('EXPIRING_SOON');
    expect(result.data[2].expiryStatus).toBe('SAFE');
    expect(result.data[0].purchasePrice).toBe(2000);
    expect(result.data[2].purchasePrice).toBeNull();
    expect(result.meta).toEqual({
      total: 3,
      page: 1,
      limit: 20,
      totalPages: 1,
      daysAhead: 30,
    });
  });

  it('creates a batch, normalizes batchNumber, and writes audit log', async () => {
    mockPrisma.product.findUnique.mockResolvedValue(sampleProduct);
    mockPrisma.productBatch.findUnique.mockResolvedValue(null);
    mockPrisma.productBatch.create.mockImplementation(async ({ data }) => ({
      ...data,
      id: 'b-new',
      product: sampleProduct,
    }));

    const result = await service.create(
      {
        productId: 'prod-1',
        batchNumber: 'lot-2026-a',
        expiryDate: '2027-06-30',
        initialQuantity: 40,
        purchasePrice: 2500,
      },
      'user-1',
      '127.0.0.1',
    );

    expect(result.batchNumber).toBe('LOT-2026-A');
    expect(result.remainingQuantity).toBe(40);
    expect(mockAudit.log).toHaveBeenCalledWith(
      'user-1',
      'CREATE_BATCH',
      'ProductBatch',
      'b-new',
      null,
      expect.objectContaining({ batchNumber: 'LOT-2026-A' }),
      '127.0.0.1',
    );
  });

  it('rejects duplicate batch number for same product', async () => {
    mockPrisma.product.findUnique.mockResolvedValue(sampleProduct);
    mockPrisma.productBatch.findUnique.mockResolvedValue({ id: 'b-dup' });

    await expect(
      service.create(
        {
          productId: 'prod-1',
          batchNumber: 'LOT-001',
          expiryDate: '2027-06-30',
          initialQuantity: 10,
        },
        'user-1',
      ),
    ).rejects.toBeInstanceOf(ConflictException);
  });

  it('throws NotFoundException when product does not exist', async () => {
    mockPrisma.product.findUnique.mockResolvedValue(null);

    await expect(
      service.create(
        {
          productId: 'missing',
          batchNumber: 'LOT-001',
          expiryDate: '2027-06-30',
          initialQuantity: 10,
        },
        'user-1',
      ),
    ).rejects.toBeInstanceOf(NotFoundException);
  });

  it('returns expiry alerts summary counts', async () => {
    mockPrisma.productBatch.count
      .mockResolvedValueOnce(10)
      .mockResolvedValueOnce(2)
      .mockResolvedValueOnce(3);
    mockPrisma.productBatch.findMany.mockResolvedValue([]);

    const summary = await service.getAlertsSummary(30);

    expect(summary).toEqual({
      daysAhead: 30,
      totalActiveBatches: 10,
      expiredCount: 2,
      expiringSoonCount: 3,
      alerts: [],
    });
  });

  it('updates batch and logs audit entry', async () => {
    const existing = {
      id: 'b-1',
      productId: 'prod-1',
      batchNumber: 'LOT-1',
      expiryDate: new Date('2027-01-01'),
      initialQuantity: 20,
      remainingQuantity: 15,
      purchasePrice: 2000,
      notes: null,
      isActive: true,
      product: sampleProduct,
    };
    mockPrisma.productBatch.findUnique.mockResolvedValue(existing);
    mockPrisma.productBatch.update.mockResolvedValue({
      ...existing,
      remainingQuantity: 10,
      notes: 'Terjual 5',
    });

    const updated = await service.update(
      'b-1',
      { remainingQuantity: 10, notes: 'Terjual 5' },
      'user-1',
    );

    expect(updated.remainingQuantity).toBe(10);
    expect(mockAudit.log).toHaveBeenCalledWith(
      'user-1',
      'UPDATE_BATCH',
      'ProductBatch',
      'b-1',
      expect.any(Object),
      expect.objectContaining({ remainingQuantity: 10, notes: 'Terjual 5' }),
      undefined,
    );
  });
});
