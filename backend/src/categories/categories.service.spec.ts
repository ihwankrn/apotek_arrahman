import { Test, TestingModule } from '@nestjs/testing';
import { CategoriesService } from './categories.service';
import { PrismaService } from '../prisma/prisma.service';
import { AuditService } from '../audit/audit.service';
import { ConflictException, NotFoundException } from '@nestjs/common';

describe('CategoriesService', () => {
  let service: CategoriesService;

  const mockPrisma = {
    category: {
      findMany: jest.fn(),
      findUnique: jest.fn(),
      create: jest.fn(),
      update: jest.fn(),
      count: jest.fn(),
    },
  };

  const mockAudit = {
    log: jest.fn(),
  };

  beforeEach(async () => {
    const module: TestingModule = await Test.createTestingModule({
      providers: [
        CategoriesService,
        { provide: PrismaService, useValue: mockPrisma },
        { provide: AuditService, useValue: mockAudit },
      ],
    }).compile();

    service = module.get<CategoriesService>(CategoriesService);
  });

  afterEach(() => {
    jest.clearAllMocks();
  });

  describe('findAll', () => {
    it('should return paginated categories', async () => {
      const mockCategories = [{ id: 1, name: 'Obat Bebas', isActive: true }];
      mockPrisma.category.findMany.mockResolvedValue(mockCategories);
      mockPrisma.category.count.mockResolvedValue(1);

      const result = await service.findAll(1, 10);

      expect(result).toEqual({ data: mockCategories, total: 1, page: 1, limit: 10 });
      expect(mockPrisma.category.findMany).toHaveBeenCalled();
      expect(mockPrisma.category.count).toHaveBeenCalled();
    });

    it('should search categories by name', async () => {
      const mockCategories = [{ id: 1, name: 'Obat Bebas', isActive: true }];
      mockPrisma.category.findMany.mockResolvedValue(mockCategories);
      mockPrisma.category.count.mockResolvedValue(1);

      const result = await service.findAll(1, 10, 'Obat');

      expect(result.data).toEqual(mockCategories);
      expect(mockPrisma.category.findMany).toHaveBeenCalledWith({
        where: { name: { contains: 'Obat', mode: 'insensitive' } },
        skip: 0,
        take: 10,
      });
    });
  });

  describe('findOne', () => {
    it('should return a category by id', async () => {
      const mockCategory = { id: 1, name: 'Obat Bebas', isActive: true };
      mockPrisma.category.findUnique.mockResolvedValue(mockCategory);

      const result = await service.findOne(1);

      expect(result).toEqual(mockCategory);
      expect(mockPrisma.category.findUnique).toHaveBeenCalledWith({ where: { id: 1 } });
    });

    it('should throw NotFoundException if category not found', async () => {
      mockPrisma.category.findUnique.mockResolvedValue(null);

      await expect(service.findOne(999)).rejects.toThrow(NotFoundException);
    });
  });

  describe('create', () => {
    it('should create a new category', async () => {
      const createDto = { name: 'Obat Bebas', description: 'Obat tanpa resep' };
      const mockCategory = {
        id: 1,
        ...createDto,
        isActive: true,
        createdAt: new Date(),
        updatedAt: new Date(),
      };

      mockPrisma.category.findUnique.mockResolvedValue(null);
      mockPrisma.category.create.mockResolvedValue(mockCategory);

      const result = await service.create(createDto, 'user-id', '127.0.0.1');

      expect(result).toEqual(mockCategory);
      expect(mockPrisma.category.create).toHaveBeenCalledWith({ data: createDto });
      expect(mockAudit.log).toHaveBeenCalledWith(
        'user-id',
        'CREATE_CATEGORY',
        'Category',
        '1',
        null,
        mockCategory,
        '127.0.0.1',
      );
    });

    it('should throw ConflictException if name already exists', async () => {
      const createDto = { name: 'Obat Bebas' };
      mockPrisma.category.findUnique.mockResolvedValue({ id: 1, name: 'Obat Bebas' });

      await expect(service.create(createDto, 'user-id')).rejects.toThrow(ConflictException);
    });
  });

  describe('update', () => {
    it('should update a category', async () => {
      const updateDto = { name: 'Obat Keras' };
      const oldCategory = { id: 1, name: 'Obat Bebas', isActive: true };
      const updatedCategory = { id: 1, name: 'Obat Keras', isActive: true };

      mockPrisma.category.findUnique.mockResolvedValue(oldCategory);
      mockPrisma.category.update.mockResolvedValue(updatedCategory);

      const result = await service.update(1, updateDto, 'user-id', '127.0.0.1');

      expect(result).toEqual(updatedCategory);
      expect(mockAudit.log).toHaveBeenCalledWith(
        'user-id',
        'UPDATE_CATEGORY',
        'Category',
        '1',
        oldCategory,
        updatedCategory,
        '127.0.0.1',
      );
    });
  });

  describe('deactivate', () => {
    it('should deactivate a category', async () => {
      const oldCategory = { id: 1, name: 'Obat Bebas', isActive: true };
      const deactivatedCategory = { id: 1, name: 'Obat Bebas', isActive: false };

      mockPrisma.category.findUnique.mockResolvedValue(oldCategory);
      mockPrisma.category.update.mockResolvedValue(deactivatedCategory);

      const result = await service.deactivate(1, 'user-id', '127.0.0.1');

      expect(result).toEqual(deactivatedCategory);
      expect(mockAudit.log).toHaveBeenCalledWith(
        'user-id',
        'DEACTIVATE_CATEGORY',
        'Category',
        '1',
        oldCategory,
        deactivatedCategory,
        '127.0.0.1',
      );
    });
  });
});
