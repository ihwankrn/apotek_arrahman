import { Test, TestingModule } from '@nestjs/testing';
import { SuppliersService } from './suppliers.service';
import { PrismaService } from '../prisma/prisma.service';
import { AuditService } from '../audit/audit.service';
import { ConflictException, NotFoundException } from '@nestjs/common';

describe('SuppliersService', () => {
  let service: SuppliersService;

  const mockPrisma = {
    supplier: {
      findMany: jest.fn(),
      findUnique: jest.fn(),
      create: jest.fn(),
      update: jest.fn(),
      count: jest.fn(),
    },
    product: {
      count: jest.fn(),
    },
  };

  const mockAudit = {
    log: jest.fn(),
  };

  beforeEach(async () => {
    const module: TestingModule = await Test.createTestingModule({
      providers: [
        SuppliersService,
        { provide: PrismaService, useValue: mockPrisma },
        { provide: AuditService, useValue: mockAudit },
      ],
    }).compile();

    service = module.get<SuppliersService>(SuppliersService);
  });

  afterEach(() => {
    jest.clearAllMocks();
  });

  describe('findAll', () => {
    it('should return paginated suppliers', async () => {
      const mockSuppliers = [
        { id: 1, name: 'PT Farmasi Jaya', email: 'contact@farmasi.com', isActive: true },
      ];
      mockPrisma.supplier.findMany.mockResolvedValue(mockSuppliers);
      mockPrisma.supplier.count.mockResolvedValue(1);

      const result = await service.findAll(1, 10);

      expect(result).toEqual({ data: mockSuppliers, total: 1, page: 1, limit: 10 });
    });

    it('should search suppliers by name or email', async () => {
      const mockSuppliers = [{ id: 1, name: 'PT Farmasi Jaya', email: 'contact@farmasi.com' }];
      mockPrisma.supplier.findMany.mockResolvedValue(mockSuppliers);
      mockPrisma.supplier.count.mockResolvedValue(1);

      const result = await service.findAll(1, 10, 'farmasi');

      expect(result.data).toEqual(mockSuppliers);
    });
  });

  describe('findOne', () => {
    it('should return a supplier by id', async () => {
      const mockSupplier = {
        id: 1,
        name: 'PT Farmasi Jaya',
        email: 'contact@farmasi.com',
        isActive: true,
      };
      mockPrisma.supplier.findUnique.mockResolvedValue(mockSupplier);

      const result = await service.findOne(1);

      expect(result).toEqual(mockSupplier);
    });

    it('should throw NotFoundException if supplier not found', async () => {
      mockPrisma.supplier.findUnique.mockResolvedValue(null);

      await expect(service.findOne(999)).rejects.toThrow(NotFoundException);
    });
  });

  describe('create', () => {
    it('should create a new supplier', async () => {
      const createDto = {
        name: 'PT Farmasi Jaya',
        email: 'contact@farmasi.com',
        phone: '021-123456',
      };
      const mockSupplier = {
        id: 1,
        ...createDto,
        isActive: true,
        address: null,
        contactPerson: null,
        notes: null,
        createdAt: new Date(),
        updatedAt: new Date(),
      };

      mockPrisma.supplier.create.mockResolvedValue(mockSupplier);

      const result = await service.create(createDto, 'user-id', '127.0.0.1');

      expect(result).toEqual(mockSupplier);
      expect(mockAudit.log).toHaveBeenCalledWith(
        'user-id',
        'CREATE_SUPPLIER',
        'Supplier',
        '1',
        null,
        mockSupplier,
        '127.0.0.1',
      );
    });
  });

  describe('update', () => {
    it('should update a supplier', async () => {
      const updateDto = { name: 'PT Farmasi Maju' };
      const oldSupplier = { id: 1, name: 'PT Farmasi Jaya', email: 'contact@farmasi.com' };
      const updatedSupplier = { id: 1, name: 'PT Farmasi Maju', email: 'contact@farmasi.com' };

      mockPrisma.supplier.findUnique.mockResolvedValue(oldSupplier);
      mockPrisma.supplier.update.mockResolvedValue(updatedSupplier);

      const result = await service.update(1, updateDto, 'user-id', '127.0.0.1');

      expect(result).toEqual(updatedSupplier);
      expect(mockAudit.log).toHaveBeenCalledWith(
        'user-id',
        'UPDATE_SUPPLIER',
        'Supplier',
        '1',
        oldSupplier,
        updatedSupplier,
        '127.0.0.1',
      );
    });
  });

  describe('deactivate', () => {
    it('should deactivate a supplier if not in use', async () => {
      const oldSupplier = { id: 1, name: 'PT Farmasi Jaya', isActive: true };
      const deactivatedSupplier = { id: 1, name: 'PT Farmasi Jaya', isActive: false };

      mockPrisma.supplier.findUnique.mockResolvedValue(oldSupplier);
      mockPrisma.product.count.mockResolvedValue(0);
      mockPrisma.supplier.update.mockResolvedValue(deactivatedSupplier);

      const result = await service.deactivate(1, 'user-id', '127.0.0.1');

      expect(result).toEqual(deactivatedSupplier);
      expect(mockAudit.log).toHaveBeenCalledWith(
        'user-id',
        'DEACTIVATE_SUPPLIER',
        'Supplier',
        '1',
        oldSupplier,
        deactivatedSupplier,
        '127.0.0.1',
      );
    });

    it('should throw ConflictException if supplier is in use', async () => {
      const oldSupplier = { id: 1, name: 'PT Farmasi Jaya', isActive: true };

      mockPrisma.supplier.findUnique.mockResolvedValue(oldSupplier);
      mockPrisma.product.count.mockResolvedValue(1);

      await expect(service.deactivate(1, 'user-id')).rejects.toThrow(ConflictException);
    });
  });
});
