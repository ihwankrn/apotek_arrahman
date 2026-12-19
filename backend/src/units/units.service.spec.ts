import { Test, TestingModule } from '@nestjs/testing';
import { UnitsService } from './units.service';
import { PrismaService } from '../prisma/prisma.service';
import { AuditService } from '../audit/audit.service';
import { ConflictException, NotFoundException } from '@nestjs/common';

describe('UnitsService', () => {
  let service: UnitsService;

  const mockPrisma = {
    unit: {
      findMany: jest.fn(),
      findUnique: jest.fn(),
      findFirst: jest.fn(),
      create: jest.fn(),
      update: jest.fn(),
      count: jest.fn(),
    },
    product: {
      count: jest.fn(),
    },
    productUnit: {
      count: jest.fn(),
    },
  };

  const mockAudit = {
    log: jest.fn(),
  };

  beforeEach(async () => {
    const module: TestingModule = await Test.createTestingModule({
      providers: [
        UnitsService,
        { provide: PrismaService, useValue: mockPrisma },
        { provide: AuditService, useValue: mockAudit },
      ],
    }).compile();

    service = module.get<UnitsService>(UnitsService);
  });

  afterEach(() => {
    jest.clearAllMocks();
  });

  describe('findAll', () => {
    it('should return paginated units', async () => {
      const mockUnits = [{ id: 1, name: 'Tablet', symbol: 'tab', isActive: true }];
      mockPrisma.unit.findMany.mockResolvedValue(mockUnits);
      mockPrisma.unit.count.mockResolvedValue(1);

      const result = await service.findAll(1, 10);

      expect(result).toEqual({ data: mockUnits, total: 1, page: 1, limit: 10 });
      expect(mockPrisma.unit.findMany).toHaveBeenCalled();
      expect(mockPrisma.unit.count).toHaveBeenCalled();
    });

    it('should search units by name or symbol', async () => {
      const mockUnits = [{ id: 1, name: 'Tablet', symbol: 'tab', isActive: true }];
      mockPrisma.unit.findMany.mockResolvedValue(mockUnits);
      mockPrisma.unit.count.mockResolvedValue(1);

      const result = await service.findAll(1, 10, 'tab');

      expect(result.data).toEqual(mockUnits);
    });
  });

  describe('findOne', () => {
    it('should return a unit by id', async () => {
      const mockUnit = { id: 1, name: 'Tablet', symbol: 'tab', isActive: true };
      mockPrisma.unit.findUnique.mockResolvedValue(mockUnit);

      const result = await service.findOne(1);

      expect(result).toEqual(mockUnit);
    });

    it('should throw NotFoundException if unit not found', async () => {
      mockPrisma.unit.findUnique.mockResolvedValue(null);

      await expect(service.findOne(999)).rejects.toThrow(NotFoundException);
    });
  });

  describe('create', () => {
    it('should create a new unit', async () => {
      const createDto = { name: 'Tablet', symbol: 'tab' };
      const mockUnit = {
        id: 1,
        ...createDto,
        isActive: true,
        createdAt: new Date(),
        updatedAt: new Date(),
      };

      mockPrisma.unit.findFirst.mockResolvedValue(null);
      mockPrisma.unit.create.mockResolvedValue(mockUnit);

      const result = await service.create(createDto, 'user-id', '127.0.0.1');

      expect(result).toEqual(mockUnit);
      expect(mockPrisma.unit.create).toHaveBeenCalledWith({ data: createDto });
      expect(mockAudit.log).toHaveBeenCalledWith(
        'user-id',
        'CREATE_UNIT',
        'Unit',
        '1',
        null,
        mockUnit,
        '127.0.0.1',
      );
    });

    it('should throw ConflictException if name already exists', async () => {
      const createDto = { name: 'Tablet', symbol: 'tab' };
      mockPrisma.unit.findFirst.mockResolvedValue({ id: 1, name: 'Tablet', symbol: 'tab2' });

      await expect(service.create(createDto, 'user-id')).rejects.toThrow(ConflictException);
    });

    it('should throw ConflictException if symbol already exists', async () => {
      const createDto = { name: 'Tablet', symbol: 'tab' };
      mockPrisma.unit.findFirst.mockResolvedValue({ id: 1, name: 'TabletX', symbol: 'tab' });

      await expect(service.create(createDto, 'user-id')).rejects.toThrow(ConflictException);
    });
  });

  describe('update', () => {
    it('should update a unit', async () => {
      const updateDto = { name: 'Kapsula', symbol: 'kap' };
      const oldUnit = { id: 1, name: 'Tablet', symbol: 'tab', isActive: true };
      const updatedUnit = { id: 1, name: 'Kapsula', symbol: 'kap', isActive: true };

      mockPrisma.unit.findUnique.mockResolvedValue(oldUnit);
      mockPrisma.unit.findFirst.mockResolvedValue(null);
      mockPrisma.unit.update.mockResolvedValue(updatedUnit);

      const result = await service.update(1, updateDto, 'user-id', '127.0.0.1');

      expect(result).toEqual(updatedUnit);
      expect(mockAudit.log).toHaveBeenCalledWith(
        'user-id',
        'UPDATE_UNIT',
        'Unit',
        '1',
        oldUnit,
        updatedUnit,
        '127.0.0.1',
      );
    });
  });

  describe('deactivate', () => {
    it('should deactivate a unit if not in use', async () => {
      const oldUnit = { id: 1, name: 'Tablet', symbol: 'tab', isActive: true };
      const deactivatedUnit = { id: 1, name: 'Tablet', symbol: 'tab', isActive: false };

      mockPrisma.unit.findUnique.mockResolvedValue(oldUnit);
      mockPrisma.product.count.mockResolvedValue(0);
      mockPrisma.productUnit.count.mockResolvedValue(0);
      mockPrisma.unit.update.mockResolvedValue(deactivatedUnit);

      const result = await service.deactivate(1, 'user-id', '127.0.0.1');

      expect(result).toEqual(deactivatedUnit);
      expect(mockAudit.log).toHaveBeenCalledWith(
        'user-id',
        'DEACTIVATE_UNIT',
        'Unit',
        '1',
        oldUnit,
        deactivatedUnit,
        '127.0.0.1',
      );
    });

    it('should throw ConflictException if unit is in use', async () => {
      const oldUnit = { id: 1, name: 'Tablet', symbol: 'tab', isActive: true };

      mockPrisma.unit.findUnique.mockResolvedValue(oldUnit);
      mockPrisma.product.count.mockResolvedValue(1);

      await expect(service.deactivate(1, 'user-id')).rejects.toThrow(ConflictException);
    });
  });
});
