import { Injectable, NotFoundException, ConflictException } from '@nestjs/common';
import { PrismaService } from '../prisma/prisma.service';
import { AuditService } from '../audit/audit.service';
import { CreateSupplierDto, UpdateSupplierDto } from './dto/supplier.dto';

@Injectable()
export class SuppliersService {
  constructor(
    private prisma: PrismaService,
    private audit: AuditService,
  ) {}

  async findAll(page = 1, limit = 10, search?: string) {
    const skip = (page - 1) * limit;
    const where = search
      ? {
          OR: [
            { name: { contains: search, mode: 'insensitive' as const } },
            { email: { contains: search, mode: 'insensitive' as const } },
          ],
        }
      : {};

    const [data, total] = await Promise.all([
      this.prisma.supplier.findMany({ where, skip, take: limit, orderBy: { createdAt: 'desc' } }),
      this.prisma.supplier.count({ where }),
    ]);

    return { data, total, page, limit };
  }

  async findOne(id: number) {
    const supplier = await this.prisma.supplier.findUnique({ where: { id } });
    if (!supplier) throw new NotFoundException('Supplier not found');
    return supplier;
  }

  async create(data: CreateSupplierDto, userId: string, ip?: string) {
    const supplier = await this.prisma.supplier.create({ data });
    await this.audit.log(
      userId,
      'CREATE_SUPPLIER',
      'Supplier',
      supplier.id.toString(),
      null,
      supplier,
      ip,
    );
    return supplier;
  }

  async update(id: number, data: UpdateSupplierDto, userId: string, ip?: string) {
    const oldSupplier = await this.findOne(id);
    const supplier = await this.prisma.supplier.update({ where: { id }, data });
    await this.audit.log(
      userId,
      'UPDATE_SUPPLIER',
      'Supplier',
      id.toString(),
      oldSupplier,
      supplier,
      ip,
    );
    return supplier;
  }

  async deactivate(id: number, userId: string, ip?: string) {
    const oldSupplier = await this.findOne(id);

    // Check if supplier is used in any product
    const productCount = await this.prisma.product.count({ where: { supplierId: id } });
    if (productCount > 0) {
      throw new ConflictException(
        'Cannot deactivate supplier because it is linked to existing products',
      );
    }

    const supplier = await this.prisma.supplier.update({
      where: { id },
      data: { isActive: false },
    });
    await this.audit.log(
      userId,
      'DEACTIVATE_SUPPLIER',
      'Supplier',
      id.toString(),
      oldSupplier,
      supplier,
      ip,
    );
    return supplier;
  }
}
