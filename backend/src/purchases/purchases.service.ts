import {
  BadRequestException,
  ConflictException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import { Prisma, PurchaseStatus } from '@prisma/client';
import { randomBytes } from 'crypto';
import { AuditService } from '../audit/audit.service';
import { PrismaService } from '../prisma/prisma.service';
import { StockService } from '../stock/stock.service';
import { CreatePurchaseDto } from './dto/purchase.dto';

const PURCHASE_INCLUDE = {
  supplier: {
    select: { id: true, name: true, phone: true, email: true, isActive: true },
  },
  createdBy: {
    select: { id: true, username: true, fullName: true },
  },
  receivedBy: {
    select: { id: true, username: true, fullName: true },
  },
  items: {
    include: {
      product: {
        select: {
          id: true,
          name: true,
          productCode: true,
          stock: true,
          isActive: true,
          baseUnit: { select: { id: true, name: true, symbol: true } },
        },
      },
    },
    orderBy: { createdAt: 'asc' },
  },
} satisfies Prisma.PurchaseInclude;

@Injectable()
export class PurchasesService {
  constructor(
    private prisma: PrismaService,
    private audit: AuditService,
    private stockService: StockService,
  ) {}

  async create(dto: CreatePurchaseDto, userId: string, ip?: string) {
    if (!dto.items || dto.items.length === 0) {
      throw new BadRequestException('Purchase must contain at least one item');
    }

    const seenProductIds = new Set<string>();
    for (const item of dto.items) {
      if (seenProductIds.has(item.productId)) {
        throw new BadRequestException(
          `Duplicate product in purchase items is not allowed: ${item.productId}`,
        );
      }
      seenProductIds.add(item.productId);
      if (!Number.isInteger(item.quantity) || item.quantity <= 0) {
        throw new BadRequestException('Quantity must be a positive integer');
      }
      if (
        typeof item.purchasePrice !== 'number' ||
        item.purchasePrice < 0 ||
        !Number.isFinite(item.purchasePrice)
      ) {
        throw new BadRequestException('Purchase price must be a non-negative number');
      }
    }

    const supplier = await this.prisma.supplier.findUnique({
      where: { id: dto.supplierId },
    });
    if (!supplier) {
      throw new NotFoundException('Supplier not found');
    }
    if (!supplier.isActive) {
      throw new BadRequestException('Supplier is inactive');
    }

    const productIds = Array.from(seenProductIds);
    const products = await this.prisma.product.findMany({
      where: { id: { in: productIds } },
    });
    const productMap = new Map(products.map((product) => [product.id, product]));

    for (const productId of productIds) {
      const product = productMap.get(productId);
      if (!product) {
        throw new NotFoundException(`Product not found: ${productId}`);
      }
      if (!product.isActive) {
        throw new BadRequestException(`Product is inactive: ${product.name}`);
      }
    }

    const purchaseNumber = dto.purchaseNumber?.trim() || this.generatePurchaseNumber();
    const existingNumber = await this.prisma.purchase.findUnique({
      where: { purchaseNumber },
      select: { id: true },
    });
    if (existingNumber) {
      throw new ConflictException(`Purchase number already exists: ${purchaseNumber}`);
    }

    let totalCents = 0;
    const itemRows = dto.items.map((item) => {
      const product = productMap.get(item.productId)!;
      const priceCents = Math.round(item.purchasePrice * 100);
      const subtotalCents = priceCents * item.quantity;
      totalCents += subtotalCents;
      return {
        productId: product.id,
        productName: product.name,
        productCode: product.productCode,
        quantity: item.quantity,
        purchasePrice: Number((priceCents / 100).toFixed(2)),
        subtotal: Number((subtotalCents / 100).toFixed(2)),
      };
    });

    const totalAmount = Number((totalCents / 100).toFixed(2));

    let created;
    try {
      created = await this.prisma.purchase.create({
        data: {
          purchaseNumber,
          supplierId: supplier.id,
          status: PurchaseStatus.DRAFT,
          totalAmount,
          notes: dto.notes?.trim() || null,
          createdById: userId,
          items: {
            create: itemRows,
          },
        },
        include: PURCHASE_INCLUDE,
      });
    } catch (error) {
      if (this.isUniqueConstraintError(error)) {
        throw new ConflictException(`Purchase number already exists: ${purchaseNumber}`);
      }
      throw error;
    }

    await this.audit.log(userId, 'CREATE_PURCHASE', 'Purchase', created.id, null, created, ip);

    return created;
  }

  async findAll(page = 1, limit = 10, status?: string, supplierId?: number, search?: string) {
    const skip = (page - 1) * limit;
    const where: Prisma.PurchaseWhereInput = {};

    if (status) {
      where.status = this.parseStatus(status);
    }
    if (supplierId) {
      where.supplierId = supplierId;
    }
    if (search) {
      where.OR = [
        { purchaseNumber: { contains: search, mode: 'insensitive' } },
        { notes: { contains: search, mode: 'insensitive' } },
        { supplier: { name: { contains: search, mode: 'insensitive' } } },
      ];
    }

    const [data, total] = await Promise.all([
      this.prisma.purchase.findMany({
        where,
        skip,
        take: limit,
        include: PURCHASE_INCLUDE,
        orderBy: { createdAt: 'desc' },
      }),
      this.prisma.purchase.count({ where }),
    ]);

    return { data, total, page, limit };
  }

  async findOne(id: string) {
    const purchase = await this.prisma.purchase.findUnique({
      where: { id },
      include: PURCHASE_INCLUDE,
    });

    if (!purchase) {
      throw new NotFoundException('Purchase not found');
    }

    return purchase;
  }

  async receive(id: string, userId: string, ip?: string) {
    const result = await this.stockService.runInTransactionWithRetry(async (tx) => {
      const purchase = await tx.purchase.findUnique({
        where: { id },
        include: { items: true },
      });

      if (!purchase) {
        throw new NotFoundException('Purchase not found');
      }
      if (purchase.status === PurchaseStatus.RECEIVED) {
        throw new BadRequestException('Purchase has already been received');
      }
      if (purchase.status === PurchaseStatus.CANCELLED) {
        throw new BadRequestException('Cancelled purchase cannot be received');
      }
      if (purchase.status !== PurchaseStatus.DRAFT) {
        throw new BadRequestException('Only DRAFT purchases can be received');
      }
      if (!purchase.items || purchase.items.length === 0) {
        throw new BadRequestException('Purchase has no items to receive');
      }

      const statusUpdate = await tx.purchase.updateMany({
        where: { id: purchase.id, status: PurchaseStatus.DRAFT },
        data: {
          status: PurchaseStatus.RECEIVED,
          receivedById: userId,
          receivedAt: new Date(),
        },
      });

      if (statusUpdate.count !== 1) {
        throw new ConflictException('Purchase status changed concurrently. Please retry.');
      }

      const movements = [];
      for (const item of purchase.items) {
        const movement = await this.stockService.stockInInTransaction(
          tx,
          {
            productId: item.productId,
            quantity: item.quantity,
            reason: `Purchase receipt (${purchase.purchaseNumber})`,
            reference: purchase.purchaseNumber,
          },
          userId,
        );
        movements.push(movement);
      }

      const updatedPurchase = await tx.purchase.findUnique({
        where: { id: purchase.id },
        include: PURCHASE_INCLUDE,
      });

      return { purchase: updatedPurchase, movements };
    });

    await this.audit.log(
      userId,
      'RECEIVE_PURCHASE',
      'Purchase',
      id,
      { status: PurchaseStatus.DRAFT },
      {
        status: PurchaseStatus.RECEIVED,
        movementIds: result.movements.map((movement) => movement.id),
      },
      ip,
    );

    return result;
  }

  async cancel(id: string, userId: string, ip?: string) {
    const purchase = await this.prisma.purchase.findUnique({
      where: { id },
      include: PURCHASE_INCLUDE,
    });

    if (!purchase) {
      throw new NotFoundException('Purchase not found');
    }
    if (purchase.status === PurchaseStatus.RECEIVED) {
      throw new BadRequestException('Received purchase cannot be cancelled');
    }
    if (purchase.status === PurchaseStatus.CANCELLED) {
      throw new BadRequestException('Purchase is already cancelled');
    }

    const updatedCount = await this.prisma.purchase.updateMany({
      where: { id, status: PurchaseStatus.DRAFT },
      data: { status: PurchaseStatus.CANCELLED },
    });

    if (updatedCount.count !== 1) {
      throw new ConflictException('Purchase status changed concurrently. Please retry.');
    }

    const updated = await this.findOne(id);

    await this.audit.log(
      userId,
      'CANCEL_PURCHASE',
      'Purchase',
      id,
      { status: PurchaseStatus.DRAFT },
      { status: PurchaseStatus.CANCELLED },
      ip,
    );

    return updated;
  }

  private parseStatus(value: string): PurchaseStatus {
    if (!Object.values(PurchaseStatus).includes(value as PurchaseStatus)) {
      throw new BadRequestException(`Invalid purchase status: ${value}`);
    }
    return value as PurchaseStatus;
  }

  private generatePurchaseNumber(): string {
    const now = new Date();
    const datePart = [
      now.getUTCFullYear(),
      String(now.getUTCMonth() + 1).padStart(2, '0'),
      String(now.getUTCDate()).padStart(2, '0'),
    ].join('');
    const suffix = randomBytes(3).toString('hex').toUpperCase();
    return `PO-${datePart}-${suffix}`;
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
