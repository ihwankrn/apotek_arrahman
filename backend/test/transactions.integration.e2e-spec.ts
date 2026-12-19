import { INestApplication, ValidationPipe } from '@nestjs/common';
import { PaymentMethod, PurchaseStatus, SaleStatus, StockMovementType } from '@prisma/client';
import { randomUUID } from 'crypto';
import * as bcrypt from 'bcrypt';
import * as request from 'supertest';
import { Test, TestingModule } from '@nestjs/testing';
import { AppModule } from '../src/app.module';
import { PrismaService } from '../src/prisma/prisma.service';
import { assertTestDatabaseTarget } from './assert-test-database';

describe('Real purchase and sale transactions (isolated TEST database)', () => {
  let app: INestApplication;
  let prisma: PrismaService;
  let ownerToken: string;
  let cashierToken: string;
  let inventoryToken: string;
  let supplierId: number;
  let productId: string;
  let secondaryProductId: string;
  let productCode: string;
  let purchaseNumber: string;
  let invoiceNumber: string;

  const runId = randomUUID();
  const password = `test-${runId}`;

  beforeAll(async () => {
    assertTestDatabaseTarget();

    const moduleFixture: TestingModule = await Test.createTestingModule({
      imports: [AppModule],
    }).compile();

    app = moduleFixture.createNestApplication();
    app.setGlobalPrefix('api/v1');
    app.useGlobalPipes(
      new ValidationPipe({
        whitelist: true,
        forbidNonWhitelisted: true,
        transform: true,
      }),
    );
    await app.init();
    prisma = app.get(PrismaService);

    const [ownerRole, cashierRole, inventoryRole] = await Promise.all([
      prisma.role.upsert({
        where: { name: 'OWNER' },
        update: {},
        create: { name: 'OWNER', description: 'Test owner' },
      }),
      prisma.role.upsert({
        where: { name: 'PEGAWAI' },
        update: {},
        create: { name: 'PEGAWAI', description: 'Test cashier' },
      }),
      prisma.role.upsert({
        where: { name: 'MANAJEMEN_BARANG' },
        update: {},
        create: { name: 'MANAJEMEN_BARANG', description: 'Test inventory manager' },
      }),
    ]);

    const hashedPassword = await bcrypt.hash(password, 4);
    const [owner, cashier, inventoryManager] = await Promise.all([
      prisma.user.create({
        data: {
          username: `owner-${runId}`,
          password: hashedPassword,
          fullName: 'Integration Test Owner',
          roleId: ownerRole.id,
        },
      }),
      prisma.user.create({
        data: {
          username: `cashier-${runId}`,
          password: hashedPassword,
          fullName: 'Integration Test Cashier',
          roleId: cashierRole.id,
        },
      }),
      prisma.user.create({
        data: {
          username: `inventory-${runId}`,
          password: hashedPassword,
          fullName: 'Integration Test Inventory',
          roleId: inventoryRole.id,
        },
      }),
    ]);

    const category = await prisma.category.create({
      data: { name: `Integration ${runId}` },
    });
    const unit = await prisma.unit.create({
      data: { name: `Unit ${runId}`, symbol: `u-${runId}` },
    });
    const supplier = await prisma.supplier.create({
      data: { name: `Supplier ${runId}`, isActive: true },
    });
    supplierId = supplier.id;

    const product = await prisma.product.create({
      data: {
        categoryId: category.id,
        name: `Integration Product ${runId}`,
        productCode: `TEST-${runId}`,
        purchasePrice: 2500,
        sellingPrice: 7000,
        stock: 3,
        minimumStock: 0,
        baseUnitId: unit.id,
        isActive: true,
      },
    });
    const secondaryProduct = await prisma.product.create({
      data: {
        categoryId: category.id,
        name: `Integration Secondary ${runId}`,
        productCode: `TEST-SECONDARY-${runId}`,
        purchasePrice: 1800,
        sellingPrice: 5000,
        stock: 0,
        minimumStock: 0,
        baseUnitId: unit.id,
        isActive: true,
      },
    });
    productId = product.id;
    secondaryProductId = secondaryProduct.id;
    productCode = product.productCode;
    purchaseNumber = `TEST-PO-${runId}`;
    invoiceNumber = `TEST-INV-${runId}`;

    const [ownerLogin, cashierLogin, inventoryLogin] = await Promise.all([
      request(app.getHttpServer())
        .post('/api/v1/auth/login')
        .send({ username: owner.username, password })
        .expect(201),
      request(app.getHttpServer())
        .post('/api/v1/auth/login')
        .send({ username: cashier.username, password })
        .expect(201),
      request(app.getHttpServer())
        .post('/api/v1/auth/login')
        .send({ username: inventoryManager.username, password })
        .expect(201),
    ]);
    ownerToken = ownerLogin.body.accessToken;
    cashierToken = cashierLogin.body.accessToken;
    inventoryToken = inventoryLogin.body.accessToken;
  }, 30000);

  afterAll(async () => {
    if (app) {
      await app.close();
    }
  });

  it('creates a purchase, receives it, and increases stock with a linked stock movement', async () => {
    const before = await prisma.product.findUniqueOrThrow({ where: { id: productId } });
    const purchaseResponse = await request(app.getHttpServer())
      .post('/api/v1/purchases')
      .set('Authorization', `Bearer ${inventoryToken}`)
      .send({
        purchaseNumber,
        supplierId,
        notes: 'Database integration purchase',
        items: [{ productId, quantity: 5, purchasePrice: 2500 }],
      })
      .expect(201);

    expect(purchaseResponse.body.status).toBe(PurchaseStatus.DRAFT);
    expect(Number(purchaseResponse.body.totalAmount)).toBe(12500);
    expect(
      await prisma.product.findUniqueOrThrow({ where: { id: productId } }).then((row) => row.stock),
    ).toBe(before.stock);

    const receiveResponse = await request(app.getHttpServer())
      .post(`/api/v1/purchases/${purchaseResponse.body.id}/receive`)
      .set('Authorization', `Bearer ${inventoryToken}`)
      .expect(200);
    const after = await prisma.product.findUniqueOrThrow({ where: { id: productId } });
    const movement = await prisma.stockMovement.findFirstOrThrow({
      where: { productId, reference: purchaseNumber },
    });

    expect(receiveResponse.body.purchase.status).toBe(PurchaseStatus.RECEIVED);
    expect(after.stock).toBe(before.stock + 5);
    expect(movement).toMatchObject({
      type: StockMovementType.STOCK_IN,
      quantity: 5,
      stockBefore: before.stock,
      stockAfter: before.stock + 5,
    });
  });

  it('rolls back a partially failed receipt and cancellation never changes stock', async () => {
    const rollbackNumber = `TEST-ROLLBACK-${runId}`;
    const rollbackPurchase = await request(app.getHttpServer())
      .post('/api/v1/purchases')
      .set('Authorization', `Bearer ${inventoryToken}`)
      .send({
        purchaseNumber: rollbackNumber,
        supplierId,
        items: [
          { productId, quantity: 2, purchasePrice: 2500 },
          { productId: secondaryProductId, quantity: 3, purchasePrice: 1800 },
        ],
      })
      .expect(201);

    const rollbackItems = await prisma.purchaseItem.findMany({
      where: { purchaseId: rollbackPurchase.body.id },
    });
    const firstItem = rollbackItems.find((item) => item.productId === productId);
    const secondItem = rollbackItems.find((item) => item.productId === secondaryProductId);
    if (!firstItem || !secondItem) {
      throw new Error('Test purchase fixture is missing an expected item');
    }
    await prisma.purchaseItem.update({
      where: { id: firstItem.id },
      data: { createdAt: new Date('2000-01-01T00:00:00.000Z') },
    });
    await prisma.purchaseItem.update({
      where: { id: secondItem.id },
      data: { createdAt: new Date('2000-01-02T00:00:00.000Z') },
    });

    const stockBeforeFailure = await prisma.product.findUniqueOrThrow({
      where: { id: productId },
    });
    const movementsBeforeFailure = await prisma.stockMovement.count({
      where: { reference: rollbackNumber },
    });
    await prisma.product.update({
      where: { id: secondaryProductId },
      data: { isActive: false },
    });
    let failedReceipt;
    try {
      failedReceipt = await request(app.getHttpServer())
        .post(`/api/v1/purchases/${rollbackPurchase.body.id}/receive`)
        .set('Authorization', `Bearer ${inventoryToken}`);
    } finally {
      await prisma.product.update({
        where: { id: secondaryProductId },
        data: { isActive: true },
      });
    }

    expect(failedReceipt.status).toBe(400);
    expect(
      (await prisma.purchase.findUniqueOrThrow({ where: { id: rollbackPurchase.body.id } })).status,
    ).toBe(PurchaseStatus.DRAFT);
    expect((await prisma.product.findUniqueOrThrow({ where: { id: productId } })).stock).toBe(
      stockBeforeFailure.stock,
    );
    expect(await prisma.stockMovement.count({ where: { reference: rollbackNumber } })).toBe(
      movementsBeforeFailure,
    );

    const cancelNumber = `TEST-CANCEL-${runId}`;
    const cancelPurchase = await request(app.getHttpServer())
      .post('/api/v1/purchases')
      .set('Authorization', `Bearer ${inventoryToken}`)
      .send({
        purchaseNumber: cancelNumber,
        supplierId,
        items: [{ productId: secondaryProductId, quantity: 4, purchasePrice: 1800 }],
      })
      .expect(201);
    const secondaryStockBeforeCancel = (
      await prisma.product.findUniqueOrThrow({ where: { id: secondaryProductId } })
    ).stock;

    await request(app.getHttpServer())
      .post(`/api/v1/purchases/${cancelPurchase.body.id}/cancel`)
      .set('Authorization', `Bearer ${inventoryToken}`)
      .expect(200)
      .expect(({ body }) => expect(body.status).toBe(PurchaseStatus.CANCELLED));
    await request(app.getHttpServer())
      .post(`/api/v1/purchases/${cancelPurchase.body.id}/receive`)
      .set('Authorization', `Bearer ${inventoryToken}`)
      .expect(400);

    expect(
      (await prisma.product.findUniqueOrThrow({ where: { id: secondaryProductId } })).stock,
    ).toBe(secondaryStockBeforeCancel);
    expect(await prisma.stockMovement.count({ where: { reference: cancelNumber } })).toBe(0);
  });

  it('sells through the POS API, computes payment, exposes receipt/history, and updates reports', async () => {
    const startDate = '2000-01-01T00:00:00.000Z';
    const endDate = '2100-01-01T00:00:00.000Z';
    const reportBefore = await request(app.getHttpServer())
      .get('/api/v1/sales/reports/summary')
      .set('Authorization', `Bearer ${ownerToken}`)
      .query({ startDate, endDate, groupBy: 'day' })
      .expect(200);

    const stockBefore = await prisma.product.findUniqueOrThrow({ where: { id: productId } });
    const saleResponse = await request(app.getHttpServer())
      .post('/api/v1/sales')
      .set('Authorization', `Bearer ${cashierToken}`)
      .send({
        invoiceNumber,
        paymentMethod: PaymentMethod.CASH,
        paidAmount: 20000,
        customerName: 'Integration Test Customer',
        notes: 'POS integration sale',
        items: [{ productId, quantity: 2 }],
      })
      .expect(201);

    expect(Number(saleResponse.body.totalAmount)).toBe(14000);
    expect(Number(saleResponse.body.paidAmount)).toBe(20000);
    expect(Number(saleResponse.body.changeAmount)).toBe(6000);
    expect(saleResponse.body.status).toBe(SaleStatus.COMPLETED);
    expect(saleResponse.body.items[0]).toMatchObject({
      productName: `Integration Product ${runId}`,
      productCode,
      quantity: 2,
    });
    expect(Number(saleResponse.body.items[0].subtotal)).toBe(14000);

    const stockAfter = await prisma.product.findUniqueOrThrow({ where: { id: productId } });
    const movement = await prisma.stockMovement.findFirstOrThrow({
      where: { productId, reference: invoiceNumber },
    });
    expect(stockAfter.stock).toBe(stockBefore.stock - 2);
    expect(movement).toMatchObject({
      type: StockMovementType.STOCK_OUT,
      quantity: 2,
      stockBefore: stockBefore.stock,
      stockAfter: stockBefore.stock - 2,
    });

    const history = await request(app.getHttpServer())
      .get('/api/v1/sales')
      .set('Authorization', `Bearer ${cashierToken}`)
      .query({ search: invoiceNumber })
      .expect(200);
    expect(history.body.total).toBe(1);
    expect(history.body.data[0].invoiceNumber).toBe(invoiceNumber);

    const receiptData = await request(app.getHttpServer())
      .get(`/api/v1/sales/${saleResponse.body.id}`)
      .set('Authorization', `Bearer ${cashierToken}`)
      .expect(200);
    expect(receiptData.body).toMatchObject({
      invoiceNumber,
      status: SaleStatus.COMPLETED,
      customerName: 'Integration Test Customer',
    });
    expect(receiptData.body.items[0]).toMatchObject({
      productName: `Integration Product ${runId}`,
      productCode,
      quantity: 2,
    });

    const reportAfter = await request(app.getHttpServer())
      .get('/api/v1/sales/reports/summary')
      .set('Authorization', `Bearer ${ownerToken}`)
      .query({ startDate, endDate, groupBy: 'day' })
      .expect(200);
    expect(reportAfter.body.totalRevenue).toBe(reportBefore.body.totalRevenue + 14000);
    expect(reportAfter.body.transactionCount).toBe(reportBefore.body.transactionCount + 1);
    expect(reportAfter.body.topProducts).toEqual(
      expect.arrayContaining([
        expect.objectContaining({
          productId,
          totalQuantity: 2,
          totalRevenue: 14000,
        }),
      ]),
    );
  });

  it('rejects insufficient stock and underpayment without persisting sales or stock movements', async () => {
    const stockBefore = await prisma.product.findUniqueOrThrow({ where: { id: productId } });
    const movementCountBefore = await prisma.stockMovement.count({ where: { productId } });
    const insufficientInvoice = `TEST-INSUFFICIENT-${runId}`;
    const insufficientResponse = await request(app.getHttpServer())
      .post('/api/v1/sales')
      .set('Authorization', `Bearer ${cashierToken}`)
      .send({
        invoiceNumber: insufficientInvoice,
        paymentMethod: PaymentMethod.CASH,
        paidAmount: 100000,
        items: [{ productId, quantity: stockBefore.stock + 1 }],
      });

    expect(insufficientResponse.status).toBe(400);
    expect(
      await prisma.sale.findUnique({ where: { invoiceNumber: insufficientInvoice } }),
    ).toBeNull();
    expect((await prisma.product.findUniqueOrThrow({ where: { id: productId } })).stock).toBe(
      stockBefore.stock,
    );
    expect(await prisma.stockMovement.count({ where: { productId } })).toBe(movementCountBefore);

    const underpaidInvoice = `TEST-UNDERPAID-${runId}`;
    const underpaidResponse = await request(app.getHttpServer())
      .post('/api/v1/sales')
      .set('Authorization', `Bearer ${cashierToken}`)
      .send({
        invoiceNumber: underpaidInvoice,
        paymentMethod: PaymentMethod.CASH,
        paidAmount: 1,
        items: [{ productId, quantity: 1 }],
      });

    expect(underpaidResponse.status).toBe(400);
    expect(await prisma.sale.findUnique({ where: { invoiceNumber: underpaidInvoice } })).toBeNull();
    expect((await prisma.product.findUniqueOrThrow({ where: { id: productId } })).stock).toBe(
      stockBefore.stock,
    );
    expect(await prisma.stockMovement.count({ where: { productId } })).toBe(movementCountBefore);
  });
});
