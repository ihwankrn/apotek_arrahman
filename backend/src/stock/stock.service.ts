import {
  BadRequestException,
  ConflictException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import { Prisma, StockMovementType } from '@prisma/client';
import { AuditService } from '../audit/audit.service';
import { PrismaService } from '../prisma/prisma.service';
import { AdjustStockDto, StockInDto, StockOutDto } from './dto/stock.dto';

const MAX_CONCURRENCY_RETRIES = 3;
const TRANSACTION_OPTIONS = {
  maxWait: 10000,
  timeout: 25000,
} as const;

const MOVEMENT_INCLUDE = {
  product: {
    select: {
      id: true,
      name: true,
      productCode: true,
      stock: true,
      baseUnit: { select: { name: true, symbol: true } },
    },
  },
  user: {
    select: { id: true, username: true, fullName: true },
  },
} satisfies Prisma.StockMovementInclude;

type StockMovementWithRelations = Prisma.StockMovementGetPayload<{
  include: typeof MOVEMENT_INCLUDE;
}>;

type StockDeltaOperation = {
  productId: string;
  type: StockMovementType;
  delta: number;
  quantity: number;
  reason?: string;
  reference?: string;
  userId: string;
  ip?: string;
  action: string;
};

class StockConcurrencyError extends Error {
  constructor() {
    super('Stock changed concurrently');
  }
}

@Injectable()
export class StockService {
  constructor(
    private prisma: PrismaService,
    private audit: AuditService,
  ) {}

  async stockIn(dto: StockInDto, userId: string, ip?: string) {
    this.assertPositiveQuantity(dto.quantity);
    return this.applyDelta({
      productId: dto.productId,
      type: StockMovementType.STOCK_IN,
      delta: dto.quantity,
      quantity: dto.quantity,
      reason: dto.reason,
      reference: dto.reference,
      userId,
      ip,
      action: 'STOCK_IN',
    });
  }

  async stockOut(dto: StockOutDto, userId: string, ip?: string) {
    this.assertPositiveQuantity(dto.quantity);
    return this.applyDelta({
      productId: dto.productId,
      type: StockMovementType.STOCK_OUT,
      delta: -dto.quantity,
      quantity: dto.quantity,
      reason: dto.reason,
      reference: dto.reference,
      userId,
      ip,
      action: 'STOCK_OUT',
    });
  }

  async adjust(dto: AdjustStockDto, userId: string, ip?: string) {
    if (!Number.isInteger(dto.actualStock) || dto.actualStock < 0) {
      throw new BadRequestException('Actual stock must be a non-negative integer');
    }

    const movement = await this.runWithRetry(() =>
      this.prisma.$transaction(async (tx) => {
        const product = await this.getActiveProduct(tx, dto.productId);
        const stockBefore = product.stock;
        const stockAfter = dto.actualStock;
        const quantity = Math.abs(stockAfter - stockBefore);

        await this.commitStockChange(tx, product.id, stockBefore, stockAfter);

        return tx.stockMovement.create({
          data: {
            productId: product.id,
            type: StockMovementType.STOCK_ADJUSTMENT,
            quantity,
            stockBefore,
            stockAfter,
            reason: dto.reason,
            reference: dto.reference,
            userId,
          },
          include: MOVEMENT_INCLUDE,
        });
      }, TRANSACTION_OPTIONS),
    );

    await this.audit.log(
      userId,
      'STOCK_ADJUSTMENT',
      'StockMovement',
      movement.id,
      null,
      movement,
      ip,
    );

    return { difference: movement.stockAfter - movement.stockBefore, movement };
  }

  async findMovements(page = 1, limit = 10, productId?: string, type?: string, search?: string) {
    const where: Prisma.StockMovementWhereInput = {};

    if (productId) where.productId = productId;
    if (type) where.type = this.parseMovementType(type);
    if (search) {
      where.OR = [
        { reason: { contains: search, mode: 'insensitive' } },
        { reference: { contains: search, mode: 'insensitive' } },
        { product: { name: { contains: search, mode: 'insensitive' } } },
        { product: { productCode: { contains: search, mode: 'insensitive' } } },
      ];
    }

    return this.paginate(where, page, limit);
  }

  async findProductMovements(productId: string, page = 1, limit = 10, type?: string) {
    const product = await this.prisma.product.findUnique({
      where: { id: productId },
      select: { id: true },
    });
    if (!product) throw new NotFoundException('Product not found');

    const where: Prisma.StockMovementWhereInput = { productId };
    if (type) where.type = this.parseMovementType(type);

    return this.paginate(where, page, limit);
  }

  async initializeOpeningBalances(userId: string, ip?: string) {
    const products = await this.prisma.product.findMany({
      where: { stock: { gt: 0 } },
      select: { id: true, name: true, stock: true },
    });

    if (products.length === 0) {
      return { initialized: 0, skipped: 0, movements: [] as StockMovementWithRelations[] };
    }

    const existing = await this.prisma.stockMovement.findMany({
      where: { productId: { in: products.map((product) => product.id) } },
      select: { productId: true },
      distinct: ['productId'],
    });
    const initializedProductIds = new Set(existing.map((movement) => movement.productId));
    const targets = products.filter((product) => !initializedProductIds.has(product.id));

    const movements: StockMovementWithRelations[] = [];

    for (const product of targets) {
      const movement = await this.prisma.$transaction(async (tx) => {
        const alreadyInitialized = await tx.stockMovement.findFirst({
          where: { productId: product.id },
          select: { id: true },
        });
        if (alreadyInitialized) return null;

        return tx.stockMovement.create({
          data: {
            productId: product.id,
            type: StockMovementType.OPENING_BALANCE,
            quantity: product.stock,
            stockBefore: 0,
            stockAfter: product.stock,
            reason: 'Opening balance initialization',
            userId,
          },
          include: MOVEMENT_INCLUDE,
        });
      }, TRANSACTION_OPTIONS);

      if (movement) {
        movements.push(movement);
        await this.audit.log(
          userId,
          'CREATE_OPENING_BALANCE',
          'StockMovement',
          movement.id,
          null,
          movement,
          ip,
        );
      }
    }

    return {
      initialized: movements.length,
      skipped: products.length - movements.length,
      movements,
    };
  }

  async stockInInTransaction(tx: Prisma.TransactionClient, dto: StockInDto, userId: string) {
    this.assertPositiveQuantity(dto.quantity);
    return this.applyDeltaInTransaction(tx, {
      productId: dto.productId,
      type: StockMovementType.STOCK_IN,
      delta: dto.quantity,
      quantity: dto.quantity,
      reason: dto.reason,
      reference: dto.reference,
      userId,
      action: 'STOCK_IN',
    });
  }

  async stockOutInTransaction(tx: Prisma.TransactionClient, dto: StockOutDto, userId: string) {
    this.assertPositiveQuantity(dto.quantity);
    return this.applyDeltaInTransaction(tx, {
      productId: dto.productId,
      type: StockMovementType.STOCK_OUT,
      delta: -dto.quantity,
      quantity: dto.quantity,
      reason: dto.reason,
      reference: dto.reference,
      userId,
      action: 'STOCK_OUT',
    });
  }

  async runInTransactionWithRetry<T>(
    operation: (tx: Prisma.TransactionClient) => Promise<T>,
  ): Promise<T> {
    return this.runWithRetry(() => this.prisma.$transaction(operation, TRANSACTION_OPTIONS));
  }

  private async applyDelta(operation: StockDeltaOperation) {
    const movement = await this.runWithRetry(() =>
      this.prisma.$transaction(
        (tx) => this.applyDeltaInTransaction(tx, operation),
        TRANSACTION_OPTIONS,
      ),
    );

    await this.audit.log(
      operation.userId,
      operation.action,
      'StockMovement',
      movement.id,
      null,
      movement,
      operation.ip,
    );

    return movement;
  }

  private async applyDeltaInTransaction(
    tx: Prisma.TransactionClient,
    operation: StockDeltaOperation,
  ) {
    const product = await this.getActiveProduct(tx, operation.productId);
    const stockBefore = product.stock;
    const stockAfter = stockBefore + operation.delta;

    if (stockAfter < 0) {
      throw new BadRequestException('Insufficient stock for this operation');
    }

    await this.commitStockChange(tx, product.id, stockBefore, stockAfter);

    return tx.stockMovement.create({
      data: {
        productId: product.id,
        type: operation.type,
        quantity: operation.quantity,
        stockBefore,
        stockAfter,
        reason: operation.reason,
        reference: operation.reference,
        userId: operation.userId,
      },
      include: MOVEMENT_INCLUDE,
    });
  }

  private async getActiveProduct(tx: Prisma.TransactionClient, productId: string) {
    const product = await tx.product.findUnique({ where: { id: productId } });
    if (!product) throw new NotFoundException('Product not found');
    if (!product.isActive) throw new BadRequestException('Product is inactive');
    return product;
  }

  private async commitStockChange(
    tx: Prisma.TransactionClient,
    productId: string,
    stockBefore: number,
    stockAfter: number,
  ) {
    const result = await tx.product.updateMany({
      where: { id: productId, stock: stockBefore },
      data: { stock: stockAfter },
    });

    if (result.count !== 1) {
      throw new StockConcurrencyError();
    }
  }

  private async runWithRetry<T>(operation: () => Promise<T>): Promise<T> {
    let attempt = 0;

    while (true) {
      try {
        return await operation();
      } catch (error) {
        if (error instanceof StockConcurrencyError) {
          attempt += 1;
          if (attempt >= MAX_CONCURRENCY_RETRIES) {
            throw new ConflictException(
              'Stock was modified concurrently. Please retry the operation.',
            );
          }
          continue;
        }
        throw error;
      }
    }
  }

  private async paginate(where: Prisma.StockMovementWhereInput, page: number, limit: number) {
    const skip = (page - 1) * limit;
    const [data, total] = await Promise.all([
      this.prisma.stockMovement.findMany({
        where,
        skip,
        take: limit,
        include: MOVEMENT_INCLUDE,
        orderBy: { createdAt: 'desc' },
      }),
      this.prisma.stockMovement.count({ where }),
    ]);

    return { data, total, page, limit };
  }

  private parseMovementType(value: string): StockMovementType {
    if (!Object.values(StockMovementType).includes(value as StockMovementType)) {
      throw new BadRequestException(`Invalid stock movement type: ${value}`);
    }
    return value as StockMovementType;
  }

  private assertPositiveQuantity(quantity: number) {
    if (!Number.isInteger(quantity) || quantity <= 0) {
      throw new BadRequestException('Quantity must be a positive integer');
    }
  }
}
