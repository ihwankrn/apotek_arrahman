import {
  Injectable,
  NotFoundException,
  ConflictException,
  BadRequestException,
} from '@nestjs/common';
import { PrismaService } from '../prisma/prisma.service';
import { AuditService } from '../audit/audit.service';
import { CreateProductDto, UpdateProductDto } from './dto/product.dto';
import { Decimal } from '@prisma/client/runtime/library';
import { StockMovementType } from '@prisma/client';

@Injectable()
export class ProductsService {
  constructor(
    private prisma: PrismaService,
    private audit: AuditService,
  ) {}

  async findAll(page = 1, limit = 10, search?: string, categoryId?: number, isActive?: boolean) {
    const skip = (page - 1) * limit;
    const where: any = {};

    if (search) {
      where.OR = [
        { name: { contains: search, mode: 'insensitive' } },
        { productCode: { contains: search, mode: 'insensitive' } },
        { barcodes: { some: { barcode: { contains: search, mode: 'insensitive' } } } },
      ];
    }

    if (categoryId) where.categoryId = categoryId;
    if (isActive !== undefined) where.isActive = isActive;

    const [data, total] = await Promise.all([
      this.prisma.product.findMany({
        where,
        skip,
        take: limit,
        include: {
          category: true,
          supplier: true,
          baseUnit: true,
          barcodes: true,
          productUnits: { include: { unit: true } },
        },
        orderBy: { createdAt: 'desc' },
      }),
      this.prisma.product.count({ where }),
    ]);

    return { data, total, page, limit };
  }

  async findOne(id: string) {
    const product = await this.prisma.product.findUnique({
      where: { id },
      include: {
        category: true,
        supplier: true,
        baseUnit: true,
        barcodes: true,
        productUnits: { include: { unit: true } },
      },
    });

    if (!product) throw new NotFoundException('Product not found');
    return product;
  }

  async findByBarcode(barcode: string) {
    const productBarcode = await this.prisma.productBarcode.findUnique({
      where: { barcode },
      include: {
        product: {
          include: {
            category: true,
            supplier: true,
            baseUnit: true,
            barcodes: true,
            productUnits: { include: { unit: true } },
          },
        },
      },
    });

    if (!productBarcode) throw new NotFoundException('Barcode not found');
    return productBarcode.product;
  }

  async create(data: CreateProductDto, userId: string, ip?: string) {
    const category = await this.prisma.category.findUnique({ where: { id: data.categoryId } });
    if (!category) throw new BadRequestException('Category not found');

    const baseUnit = await this.prisma.unit.findUnique({ where: { id: data.baseUnitId } });
    if (!baseUnit) throw new BadRequestException('Base unit not found');

    if (data.supplierId) {
      const supplier = await this.prisma.supplier.findUnique({ where: { id: data.supplierId } });
      if (!supplier) throw new BadRequestException('Supplier not found');
    }

    const existingProduct = await this.prisma.product.findUnique({
      where: { productCode: data.productCode },
    });
    if (existingProduct) throw new ConflictException('Product code already exists');

    if (data.barcodes && data.barcodes.length > 0) {
      const existingBarcodes = await this.prisma.productBarcode.findMany({
        where: { barcode: { in: data.barcodes.map((b) => b.barcode) } },
      });
      if (existingBarcodes.length > 0) throw new ConflictException('Barcode already exists');
    }

    const product = await this.prisma.$transaction(async (tx) => {
      const initialStock = data.stock || 0;
      const newProduct = await tx.product.create({
        data: {
          categoryId: data.categoryId,
          supplierId: data.supplierId,
          name: data.name,
          productCode: data.productCode,
          brand: data.brand,
          description: data.description,
          purchasePrice: new Decimal(data.purchasePrice),
          sellingPrice: new Decimal(data.sellingPrice),
          minimumStock: data.minimumStock || 0,
          stock: initialStock,
          baseUnitId: data.baseUnitId,
          medicineType: data.medicineType,
          requiresPrescription: data.requiresPrescription || false,
        },
      });

      if (initialStock > 0) {
        await tx.stockMovement.create({
          data: {
            productId: newProduct.id,
            type: StockMovementType.OPENING_BALANCE,
            quantity: initialStock,
            stockBefore: 0,
            stockAfter: initialStock,
            reason: 'Initial stock on product creation',
            userId,
          },
        });
      }

      if (data.barcodes && data.barcodes.length > 0) {
        await tx.productBarcode.createMany({
          data: data.barcodes.map((b) => ({ productId: newProduct.id, barcode: b.barcode })),
        });
      }

      if (data.productUnits && data.productUnits.length > 0) {
        const defaultCount = data.productUnits.filter((pu) => pu.isDefault).length;
        if (defaultCount > 1) throw new ConflictException('Only one default unit allowed');

        await tx.productUnit.createMany({
          data: data.productUnits.map((pu) => ({
            productId: newProduct.id,
            unitId: pu.unitId,
            conversionFactor: new Decimal(pu.conversionFactor),
            sellingPrice: new Decimal(pu.sellingPrice),
            isDefault: pu.isDefault || false,
          })),
        });
      }

      return newProduct;
    }, { maxWait: 10000, timeout: 20000 });

    const fullProduct = await this.findOne(product.id);
    await this.audit.log(userId, 'CREATE_PRODUCT', 'Product', product.id, null, fullProduct, ip);
    return fullProduct;
  }

  async update(id: string, data: UpdateProductDto, userId: string, ip?: string) {
    const oldProduct = await this.findOne(id);

    if (data.categoryId) {
      const cat = await this.prisma.category.findUnique({ where: { id: data.categoryId } });
      if (!cat) throw new BadRequestException('Category not found');
    }

    if (data.baseUnitId) {
      const unit = await this.prisma.unit.findUnique({ where: { id: data.baseUnitId } });
      if (!unit) throw new BadRequestException('Base unit not found');
    }

    if (data.supplierId) {
      const sup = await this.prisma.supplier.findUnique({ where: { id: data.supplierId } });
      if (!sup) throw new BadRequestException('Supplier not found');
    }

    if (data.productCode && data.productCode !== oldProduct.productCode) {
      const exist = await this.prisma.product.findUnique({
        where: { productCode: data.productCode },
      });
      if (exist) throw new ConflictException('Product code already exists');
    }

    const updated = await this.prisma.$transaction(async (tx) => {
      const updatePayload: any = {};
      if (data.categoryId) updatePayload.categoryId = data.categoryId;
      if (data.supplierId !== undefined) updatePayload.supplierId = data.supplierId;
      if (data.name) updatePayload.name = data.name;
      if (data.productCode) updatePayload.productCode = data.productCode;
      if (data.brand !== undefined) updatePayload.brand = data.brand;
      if (data.description !== undefined) updatePayload.description = data.description;
      if (data.purchasePrice !== undefined)
        updatePayload.purchasePrice = new Decimal(data.purchasePrice);
      if (data.sellingPrice !== undefined)
        updatePayload.sellingPrice = new Decimal(data.sellingPrice);
      if (data.minimumStock !== undefined) updatePayload.minimumStock = data.minimumStock;
      if (data.baseUnitId) updatePayload.baseUnitId = data.baseUnitId;
      if (data.medicineType !== undefined) updatePayload.medicineType = data.medicineType;
      if (data.requiresPrescription !== undefined)
        updatePayload.requiresPrescription = data.requiresPrescription;
      if (data.isActive !== undefined) updatePayload.isActive = data.isActive;

      await tx.product.update({ where: { id }, data: updatePayload });

      if (data.barcodes) {
        await tx.productBarcode.deleteMany({ where: { productId: id } });
        if (data.barcodes.length > 0) {
          await tx.productBarcode.createMany({
            data: data.barcodes.map((b) => ({ productId: id, barcode: b.barcode })),
          });
        }
      }

      if (data.productUnits) {
        const defaultCount = data.productUnits.filter((pu) => pu.isDefault).length;
        if (defaultCount > 1) throw new ConflictException('Only one default unit allowed');

        await tx.productUnit.deleteMany({ where: { productId: id } });
        if (data.productUnits.length > 0) {
          await tx.productUnit.createMany({
            data: data.productUnits.map((pu) => ({
              productId: id,
              unitId: pu.unitId,
              conversionFactor: new Decimal(pu.conversionFactor),
              sellingPrice: new Decimal(pu.sellingPrice),
              isDefault: pu.isDefault || false,
            })),
          });
        }
      }

      return await tx.product.findUnique({
        where: { id },
        include: {
          category: true,
          supplier: true,
          baseUnit: true,
          barcodes: true,
          productUnits: { include: { unit: true } },
        },
      });
    }, { maxWait: 10000, timeout: 20000 });

    await this.audit.log(userId, 'UPDATE_PRODUCT', 'Product', id, oldProduct, updated, ip);
    return updated;
  }

  async deactivate(id: string, userId: string, ip?: string) {
    const oldProduct = await this.findOne(id);
    const product = await this.prisma.product.update({
      where: { id },
      data: { isActive: false },
      include: {
        category: true,
        supplier: true,
        baseUnit: true,
        barcodes: true,
        productUnits: { include: { unit: true } },
      },
    });

    await this.audit.log(userId, 'DEACTIVATE_PRODUCT', 'Product', id, oldProduct, product, ip);
    return product;
  }
}
