import {
  BadRequestException,
  ConflictException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import { Prisma } from '@prisma/client';
import { AuditService } from '../audit/audit.service';
import { PrismaService } from '../prisma/prisma.service';
import { CreateBatchDto, UpdateBatchDto } from './dto/batches.dto';

export type BatchExpiryStatus = 'EXPIRED' | 'EXPIRING_SOON' | 'SAFE';

const BATCH_INCLUDE = {
  product: {
    select: {
      id: true,
      name: true,
      productCode: true,
      stock: true,
      baseUnit: { select: { id: true, name: true, symbol: true } },
    },
  },
} satisfies Prisma.ProductBatchInclude;

@Injectable()
export class BatchesService {
  constructor(
    private prisma: PrismaService,
    private audit: AuditService,
  ) {}

  private computeExpiryMeta(expiryDate: Date, daysAhead: number) {
    const now = new Date();
    const todayUtc = Date.UTC(now.getUTCFullYear(), now.getUTCMonth(), now.getUTCDate());
    const expUtc = Date.UTC(
      expiryDate.getUTCFullYear(),
      expiryDate.getUTCMonth(),
      expiryDate.getUTCDate(),
    );
    const daysUntilExpiry = Math.ceil((expUtc - todayUtc) / 86400000);

    let expiryStatus: BatchExpiryStatus = 'SAFE';
    if (daysUntilExpiry < 0) {
      expiryStatus = 'EXPIRED';
    } else if (daysUntilExpiry <= daysAhead) {
      expiryStatus = 'EXPIRING_SOON';
    }

    return { daysUntilExpiry, expiryStatus };
  }

  private mapBatch(batch: any, daysAhead: number) {
    const { daysUntilExpiry, expiryStatus } = this.computeExpiryMeta(
      new Date(batch.expiryDate),
      daysAhead,
    );
    return {
      ...batch,
      purchasePrice: batch.purchasePrice !== null ? Number(batch.purchasePrice) : null,
      daysUntilExpiry,
      expiryStatus,
    };
  }

  async findAll(params: {
    page?: number;
    limit?: number;
    productId?: string;
    search?: string;
    status?: string;
    daysAhead?: number;
  }) {
    const page = Math.max(1, Number(params.page) || 1);
    const limit = Math.min(100, Math.max(1, Number(params.limit) || 20));
    const daysAhead = Math.min(365, Math.max(1, Number(params.daysAhead) || 30));
    const skip = (page - 1) * limit;

    const now = new Date();
    const startOfToday = new Date(
      Date.UTC(now.getUTCFullYear(), now.getUTCMonth(), now.getUTCDate()),
    );
    const threshold = new Date(startOfToday.getTime() + daysAhead * 86400000);

    const where: Prisma.ProductBatchWhereInput = {};

    if (params.productId?.trim()) {
      where.productId = params.productId.trim();
    }

    if (params.search?.trim()) {
      const search = params.search.trim();
      where.OR = [
        { batchNumber: { contains: search, mode: 'insensitive' } },
        { product: { name: { contains: search, mode: 'insensitive' } } },
        { product: { productCode: { contains: search, mode: 'insensitive' } } },
      ];
    }

    switch (params.status) {
      case 'expired':
        where.isActive = true;
        where.remainingQuantity = { gt: 0 };
        where.expiryDate = { lt: startOfToday };
        break;
      case 'expiring_soon':
        where.isActive = true;
        where.remainingQuantity = { gt: 0 };
        where.expiryDate = { gte: startOfToday, lte: threshold };
        break;
      case 'active':
        where.isActive = true;
        where.remainingQuantity = { gt: 0 };
        break;
      default:
        break;
    }

    const [rows, total] = await Promise.all([
      this.prisma.productBatch.findMany({
        where,
        include: BATCH_INCLUDE,
        orderBy: [{ expiryDate: 'asc' }, { createdAt: 'desc' }],
        skip,
        take: limit,
      }),
      this.prisma.productBatch.count({ where }),
    ]);

    return {
      data: rows.map((row) => this.mapBatch(row, daysAhead)),
      meta: {
        total,
        page,
        limit,
        totalPages: total === 0 ? 1 : Math.ceil(total / limit),
        daysAhead,
      },
    };
  }

  async getAlertsSummary(daysAheadInput?: number) {
    const daysAhead = Math.min(365, Math.max(1, Number(daysAheadInput) || 30));
    const now = new Date();
    const startOfToday = new Date(
      Date.UTC(now.getUTCFullYear(), now.getUTCMonth(), now.getUTCDate()),
    );
    const threshold = new Date(startOfToday.getTime() + daysAhead * 86400000);

    const activeWhere: Prisma.ProductBatchWhereInput = {
      isActive: true,
      remainingQuantity: { gt: 0 },
    };

    const [totalActiveBatches, expiredCount, expiringSoonCount, upcomingAlerts] = await Promise.all(
      [
        this.prisma.productBatch.count({ where: activeWhere }),
        this.prisma.productBatch.count({
          where: { ...activeWhere, expiryDate: { lt: startOfToday } },
        }),
        this.prisma.productBatch.count({
          where: { ...activeWhere, expiryDate: { gte: startOfToday, lte: threshold } },
        }),
        this.prisma.productBatch.findMany({
          where: { ...activeWhere, expiryDate: { lte: threshold } },
          include: BATCH_INCLUDE,
          orderBy: { expiryDate: 'asc' },
          take: 10,
        }),
      ],
    );

    return {
      daysAhead,
      totalActiveBatches,
      expiredCount,
      expiringSoonCount,
      alerts: upcomingAlerts.map((row) => this.mapBatch(row, daysAhead)),
    };
  }

  async create(dto: CreateBatchDto, userId: string, ip?: string) {
    const product = await this.prisma.product.findUnique({
      where: { id: dto.productId },
      select: { id: true, name: true, isActive: true },
    });
    if (!product) {
      throw new NotFoundException('Produk tidak ditemukan.');
    }

    const batchNumber = dto.batchNumber.trim().toUpperCase();
    const existing = await this.prisma.productBatch.findUnique({
      where: {
        productId_batchNumber: {
          productId: dto.productId,
          batchNumber,
        },
      },
      select: { id: true },
    });
    if (existing) {
      throw new ConflictException(
        `Nomor batch "${batchNumber}" sudah terdaftar untuk produk ${product.name}.`,
      );
    }

    const expiryDate = new Date(dto.expiryDate);
    if (Number.isNaN(expiryDate.getTime())) {
      throw new BadRequestException('Format tanggal kedaluwarsa tidak valid.');
    }

    const created = await this.prisma.productBatch.create({
      data: {
        productId: dto.productId,
        batchNumber,
        expiryDate,
        initialQuantity: dto.initialQuantity,
        remainingQuantity: dto.initialQuantity,
        purchasePrice: dto.purchasePrice ?? null,
        notes: dto.notes?.trim() || null,
        isActive: true,
      },
      include: BATCH_INCLUDE,
    });

    const mapped = this.mapBatch(created, 30);
    await this.audit.log(userId, 'CREATE_BATCH', 'ProductBatch', created.id, null, mapped, ip);
    return mapped;
  }

  async update(id: string, dto: UpdateBatchDto, userId: string, ip?: string) {
    const existing = await this.prisma.productBatch.findUnique({
      where: { id },
      include: BATCH_INCLUDE,
    });
    if (!existing) {
      throw new NotFoundException('Data batch tidak ditemukan.');
    }

    const data: Prisma.ProductBatchUpdateInput = {};
    if (dto.expiryDate !== undefined) {
      const parsed = new Date(dto.expiryDate);
      if (Number.isNaN(parsed.getTime())) {
        throw new BadRequestException('Format tanggal kedaluwarsa tidak valid.');
      }
      data.expiryDate = parsed;
    }
    if (dto.remainingQuantity !== undefined) {
      data.remainingQuantity = dto.remainingQuantity;
    }
    if (dto.purchasePrice !== undefined) {
      data.purchasePrice = dto.purchasePrice;
    }
    if (dto.notes !== undefined) {
      data.notes = dto.notes.trim() || null;
    }
    if (dto.isActive !== undefined) {
      data.isActive = dto.isActive;
    }

    if (Object.keys(data).length === 0) {
      return this.mapBatch(existing, 30);
    }

    const updated = await this.prisma.productBatch.update({
      where: { id },
      data,
      include: BATCH_INCLUDE,
    });

    const mappedPrev = this.mapBatch(existing, 30);
    const mappedNext = this.mapBatch(updated, 30);
    await this.audit.log(userId, 'UPDATE_BATCH', 'ProductBatch', id, mappedPrev, mappedNext, ip);
    return mappedNext;
  }
}
