import {
  BadRequestException,
  ConflictException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import { PaymentMethod, Prisma, SaleStatus } from '@prisma/client';
import { randomBytes } from 'crypto';
import { AuditService } from '../audit/audit.service';
import { PrismaService } from '../prisma/prisma.service';
import { StockService } from '../stock/stock.service';
import { CreateSaleDto } from './dto/sale.dto';

const SALE_INCLUDE = {
  user: {
    select: { id: true, username: true, fullName: true },
  },
  items: {
    include: {
      product: {
        select: {
          id: true,
          name: true,
          productCode: true,
          baseUnit: { select: { id: true, name: true, symbol: true } },
        },
      },
    },
    orderBy: { createdAt: 'asc' },
  },
} satisfies Prisma.SaleInclude;

@Injectable()
export class SalesService {
  constructor(
    private prisma: PrismaService,
    private audit: AuditService,
    private stockService: StockService,
  ) {}

  async create(dto: CreateSaleDto, userId: string, ip?: string, idempotencyKey?: string) {
    if (!dto.items || dto.items.length === 0) {
      throw new BadRequestException('Sale must contain at least one item');
    }

    const normalizedIdempotencyKey = idempotencyKey?.trim() || undefined;
    const idempotencyConfigKey = normalizedIdempotencyKey
      ? `idempotency:sale:${normalizedIdempotencyKey}`
      : undefined;

    if (idempotencyConfigKey) {
      const existingKey = await this.prisma.appConfig.findUnique({
        where: { key: idempotencyConfigKey },
      });
      if (existingKey) {
        const existingSale = await this.prisma.sale.findUnique({
          where: { id: existingKey.value },
          include: SALE_INCLUDE,
        });
        if (existingSale) {
          return existingSale;
        }
      }
    }

    const seenProductIds = new Set<string>();
    for (const item of dto.items) {
      if (seenProductIds.has(item.productId)) {
        throw new BadRequestException(
          `Duplicate product in sale items is not allowed: ${item.productId}`,
        );
      }
      seenProductIds.add(item.productId);
      if (!Number.isInteger(item.quantity) || item.quantity <= 0) {
        throw new BadRequestException('Quantity must be a positive integer');
      }
    }

    if (
      typeof dto.paidAmount !== 'number' ||
      dto.paidAmount < 0 ||
      !Number.isFinite(dto.paidAmount)
    ) {
      throw new BadRequestException('Paid amount must be a non-negative number');
    }

    const invoiceNumber = dto.invoiceNumber?.trim() || this.generateInvoiceNumber();
    const existingInvoice = await this.prisma.sale.findUnique({
      where: { invoiceNumber },
      select: { id: true },
    });
    if (existingInvoice) {
      throw new ConflictException(`Invoice number already exists: ${invoiceNumber}`);
    }

    const productIds = Array.from(seenProductIds);
    const paidCents = Math.round(dto.paidAmount * 100);

    let created;
    try {
      created = await this.stockService.runInTransactionWithRetry(async (tx) => {
        const products = await tx.product.findMany({
          where: { id: { in: productIds } },
        });
        const productMap = new Map(products.map((product) => [product.id, product]));

        let totalCents = 0;
        const itemRows = dto.items.map((item) => {
          const product = productMap.get(item.productId);
          if (!product) {
            throw new NotFoundException(`Product not found: ${item.productId}`);
          }
          if (!product.isActive) {
            throw new BadRequestException(`Product is inactive: ${product.name}`);
          }
          if (product.stock < item.quantity) {
            throw new BadRequestException(`Insufficient stock for product ${product.name}`);
          }

          const priceCents = Math.round(Number(product.sellingPrice) * 100);
          const subtotalCents = priceCents * item.quantity;
          totalCents += subtotalCents;

          return {
            productId: product.id,
            productName: product.name,
            productCode: product.productCode,
            quantity: item.quantity,
            sellingPrice: Number((priceCents / 100).toFixed(2)),
            subtotal: Number((subtotalCents / 100).toFixed(2)),
          };
        });

        let changeCents = 0;
        if (dto.paymentMethod === PaymentMethod.CASH) {
          if (paidCents < totalCents) {
            throw new BadRequestException('Paid amount is less than total amount');
          }
          changeCents = paidCents - totalCents;
        } else if (paidCents !== totalCents) {
          throw new BadRequestException('Paid amount must equal total amount for non-cash payment');
        }

        for (const item of dto.items) {
          await this.stockService.stockOutInTransaction(
            tx,
            {
              productId: item.productId,
              quantity: item.quantity,
              reason: `Penjualan (${invoiceNumber})`,
              reference: invoiceNumber,
            },
            userId,
          );
        }

        const createdSale = await tx.sale.create({
          data: {
            invoiceNumber,
            totalAmount: Number((totalCents / 100).toFixed(2)),
            paidAmount: Number((paidCents / 100).toFixed(2)),
            changeAmount: Number((changeCents / 100).toFixed(2)),
            paymentMethod: dto.paymentMethod,
            status: SaleStatus.COMPLETED,
            customerName: dto.customerName?.trim() || null,
            notes: dto.notes?.trim() || null,
            userId,
            items: {
              create: itemRows,
            },
          },
          include: SALE_INCLUDE,
        });

        if (idempotencyConfigKey) {
          await tx.appConfig.create({
            data: {
              key: idempotencyConfigKey,
              value: createdSale.id,
            },
          });
        }

        return createdSale;
      });
    } catch (error) {
      if (idempotencyConfigKey && this.isUniqueConstraintError(error)) {
        const existingKey = await this.prisma.appConfig.findUnique({
          where: { key: idempotencyConfigKey },
        });
        if (existingKey) {
          const existingSale = await this.prisma.sale.findUnique({
            where: { id: existingKey.value },
            include: SALE_INCLUDE,
          });
          if (existingSale) {
            return existingSale;
          }
        }
      }
      if (this.isUniqueConstraintError(error)) {
        throw new ConflictException(`Invoice number already exists: ${invoiceNumber}`);
      }
      throw error;
    }

    await this.audit.log(userId, 'CREATE_SALE', 'Sale', created.id, null, created, ip);

    return created;
  }

  async voidSale(id: string, reason: string | undefined, userId: string, ip?: string) {
    const cleanReason = reason?.trim() || 'Pembatalan transaksi oleh Owner';

    const { previous, updated } = await this.stockService.runInTransactionWithRetry(async (tx) => {
      const existing = await tx.sale.findUnique({
        where: { id },
        include: SALE_INCLUDE,
      });

      if (!existing) {
        throw new NotFoundException(`Sale not found: ${id}`);
      }

      if (existing.status !== SaleStatus.COMPLETED) {
        throw new BadRequestException(
          `Transaksi dengan status ${existing.status} tidak dapat dibatalkan.`,
        );
      }

      for (const item of existing.items) {
        await this.stockService.stockInInTransaction(
          tx,
          {
            productId: item.productId,
            quantity: item.quantity,
            reason: `Pembatalan penjualan (${existing.invoiceNumber}): ${cleanReason}`,
            reference: existing.invoiceNumber,
          },
          userId,
        );
      }

      const voidNote = `[VOID] ${cleanReason}`;
      const nextNotes = existing.notes ? `${existing.notes}\n${voidNote}` : voidNote;

      const updatedSale = await tx.sale.update({
        where: { id },
        data: {
          status: SaleStatus.CANCELLED,
          notes: nextNotes,
        },
        include: SALE_INCLUDE,
      });

      return { previous: existing, updated: updatedSale };
    });

    await this.audit.log(
      userId,
      'VOID_SALE',
      'Sale',
      id,
      { status: previous.status, notes: previous.notes },
      { status: updated.status, notes: updated.notes, reason: cleanReason },
      ip,
    );

    return updated;
  }

  async findAll(
    page = 1,
    limit = 10,
    paymentMethod?: string,
    status?: string,
    search?: string,
    startDate?: string,
    endDate?: string,
    userId?: string,
  ) {
    const skip = (page - 1) * limit;
    const where: Prisma.SaleWhereInput = {};

    if (paymentMethod) {
      where.paymentMethod = this.parsePaymentMethod(paymentMethod);
    }
    if (status) {
      where.status = this.parseStatus(status);
    }
    if (userId) {
      where.userId = userId;
    }
    const dateRange = this.parseDateRange(startDate, endDate);
    if (dateRange) {
      where.createdAt = dateRange;
    }
    if (search) {
      where.OR = [
        { invoiceNumber: { contains: search, mode: 'insensitive' } },
        { customerName: { contains: search, mode: 'insensitive' } },
        { notes: { contains: search, mode: 'insensitive' } },
      ];
    }

    const [data, total] = await Promise.all([
      this.prisma.sale.findMany({
        where,
        skip,
        take: limit,
        include: SALE_INCLUDE,
        orderBy: { createdAt: 'desc' },
      }),
      this.prisma.sale.count({ where }),
    ]);

    return { data, total, page, limit };
  }

  async getReportSummary(
    startDate?: string,
    endDate?: string,
    groupBy: 'day' | 'week' | 'month' = 'day',
  ) {
    const dateRange = this.parseDateRange(startDate, endDate);
    const where: Prisma.SaleWhereInput = {
      status: SaleStatus.COMPLETED,
      ...(dateRange ? { createdAt: dateRange } : {}),
    };

    const [aggregate, paymentGroups, topItems, salesForTrend] = await Promise.all([
      this.prisma.sale.aggregate({
        where,
        _sum: { totalAmount: true },
        _count: { id: true },
      }),
      this.prisma.sale.groupBy({
        by: ['paymentMethod'],
        where,
        _sum: { totalAmount: true },
        _count: { id: true },
      }),
      this.prisma.saleItem.groupBy({
        by: ['productId', 'productName', 'productCode'],
        where: { sale: where },
        _sum: { quantity: true, subtotal: true },
        orderBy: { _sum: { quantity: 'desc' } },
        take: 10,
      }),
      this.prisma.sale.findMany({
        where,
        select: { createdAt: true, totalAmount: true },
        orderBy: { createdAt: 'asc' },
      }),
    ]);

    const totalRevenueCents = Math.round(Number(aggregate._sum.totalAmount ?? 0) * 100);
    const transactionCount = aggregate._count.id;
    const averageTransactionCents =
      transactionCount > 0 ? Math.round(totalRevenueCents / transactionCount) : 0;

    const trendMap = new Map<string, { count: number; totalCents: number }>();
    for (const row of salesForTrend) {
      const key = this.formatTrendKey(row.createdAt, groupBy);
      const current = trendMap.get(key) ?? { count: 0, totalCents: 0 };
      current.count += 1;
      current.totalCents += Math.round(Number(row.totalAmount) * 100);
      trendMap.set(key, current);
    }

    return {
      totalRevenue: Number((totalRevenueCents / 100).toFixed(2)),
      transactionCount,
      averageTransaction: Number((averageTransactionCents / 100).toFixed(2)),
      paymentMethodBreakdown: paymentGroups.map((group) => ({
        paymentMethod: group.paymentMethod,
        count: group._count.id,
        totalAmount: Number(Number(group._sum.totalAmount ?? 0).toFixed(2)),
      })),
      topProducts: topItems.map((item) => ({
        productId: item.productId,
        productName: item.productName,
        productCode: item.productCode,
        totalQuantity: item._sum.quantity ?? 0,
        totalRevenue: Number(Number(item._sum.subtotal ?? 0).toFixed(2)),
      })),
      trend: Array.from(trendMap.entries()).map(([period, val]) => ({
        period,
        count: val.count,
        totalAmount: Number((val.totalCents / 100).toFixed(2)),
      })),
    };
  }

  async findOne(id: string) {
    const sale = await this.prisma.sale.findUnique({
      where: { id },
      include: SALE_INCLUDE,
    });

    if (!sale) {
      throw new NotFoundException('Sale not found');
    }

    return sale;
  }

  private parsePaymentMethod(value: string): PaymentMethod {
    if (!Object.values(PaymentMethod).includes(value as PaymentMethod)) {
      throw new BadRequestException(`Invalid payment method: ${value}`);
    }
    return value as PaymentMethod;
  }

  private parseStatus(value: string): SaleStatus {
    if (!Object.values(SaleStatus).includes(value as SaleStatus)) {
      throw new BadRequestException(`Invalid sale status: ${value}`);
    }
    return value as SaleStatus;
  }

  private parseDateRange(startDate?: string, endDate?: string): Prisma.DateTimeFilter | undefined {
    if (!startDate && !endDate) return undefined;
    const filter: Prisma.DateTimeFilter = {};
    let start: Date | undefined;
    let end: Date | undefined;

    if (startDate) {
      start = new Date(startDate);
      if (Number.isNaN(start.getTime())) {
        throw new BadRequestException('Invalid startDate format');
      }
      filter.gte = start;
    }
    if (endDate) {
      end = new Date(endDate);
      if (Number.isNaN(end.getTime())) {
        throw new BadRequestException('Invalid endDate format');
      }
      filter.lte = end;
    }
    if (start && end && start > end) {
      throw new BadRequestException('startDate must not be after endDate');
    }
    return filter;
  }

  private formatTrendKey(date: Date, groupBy: 'day' | 'week' | 'month'): string {
    const year = date.getUTCFullYear();
    const month = String(date.getUTCMonth() + 1).padStart(2, '0');
    const day = String(date.getUTCDate()).padStart(2, '0');
    if (groupBy === 'month') {
      return `${year}-${month}`;
    }
    if (groupBy === 'week') {
      const d = new Date(Date.UTC(year, date.getUTCMonth(), date.getUTCDate()));
      const dayNum = d.getUTCDay() || 7;
      d.setUTCDate(d.getUTCDate() + 4 - dayNum);
      const yearStart = new Date(Date.UTC(d.getUTCFullYear(), 0, 1));
      const weekNo = Math.ceil(((d.getTime() - yearStart.getTime()) / 86400000 + 1) / 7);
      return `${d.getUTCFullYear()}-W${String(weekNo).padStart(2, '0')}`;
    }
    return `${year}-${month}-${day}`;
  }

  private generateInvoiceNumber(): string {
    const now = new Date();
    const datePart = [
      now.getUTCFullYear(),
      String(now.getUTCMonth() + 1).padStart(2, '0'),
      String(now.getUTCDate()).padStart(2, '0'),
    ].join('');
    const suffix = randomBytes(3).toString('hex').toUpperCase();
    return `INV-${datePart}-${suffix}`;
  }

  private isUniqueConstraintError(error: unknown): boolean {
    return (
      typeof error === 'object' &&
      error !== null &&
      'code' in error &&
      (error as { code?: string }).code === 'P2002'
    );
  }
}
