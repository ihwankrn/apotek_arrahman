import { Injectable, NotFoundException, ConflictException } from '@nestjs/common';
import { PrismaService } from '../prisma/prisma.service';
import { AuditService } from '../audit/audit.service';
import { CreateUnitDto, UpdateUnitDto } from './dto/unit.dto';

@Injectable()
export class UnitsService {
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
            { symbol: { contains: search, mode: 'insensitive' as const } },
          ],
        }
      : {};

    const [data, total] = await Promise.all([
      this.prisma.unit.findMany({ where, skip, take: limit }),
      this.prisma.unit.count({ where }),
    ]);

    return { data, total, page, limit };
  }

  async findOne(id: number) {
    const unit = await this.prisma.unit.findUnique({ where: { id } });
    if (!unit) throw new NotFoundException('Unit not found');
    return unit;
  }

  async create(data: CreateUnitDto, userId: string, ip?: string) {
    const exists = await this.prisma.unit.findFirst({
      where: {
        OR: [{ name: data.name }, { symbol: data.symbol }],
      },
    });

    if (exists) {
      if (exists.name === data.name) throw new ConflictException('Unit name already exists');
      if (exists.symbol === data.symbol) throw new ConflictException('Unit symbol already exists');
    }

    const unit = await this.prisma.unit.create({ data });
    await this.audit.log(userId, 'CREATE_UNIT', 'Unit', unit.id.toString(), null, unit, ip);
    return unit;
  }

  async update(id: number, data: UpdateUnitDto, userId: string, ip?: string) {
    const oldUnit = await this.findOne(id);

    if (data.name || data.symbol) {
      const exists = await this.prisma.unit.findFirst({
        where: {
          id: { not: id },
          OR: [
            data.name ? { name: data.name } : undefined,
            data.symbol ? { symbol: data.symbol } : undefined,
          ].filter(Boolean) as any,
        },
      });

      if (exists) {
        if (data.name && exists.name === data.name)
          throw new ConflictException('Unit name already exists');
        if (data.symbol && exists.symbol === data.symbol)
          throw new ConflictException('Unit symbol already exists');
      }
    }

    const unit = await this.prisma.unit.update({ where: { id }, data });
    await this.audit.log(userId, 'UPDATE_UNIT', 'Unit', id.toString(), oldUnit, unit, ip);
    return unit;
  }

  async deactivate(id: number, userId: string, ip?: string) {
    const oldUnit = await this.findOne(id);

    // Check if used in products or product units
    const usedInProducts = await this.prisma.product.count({ where: { baseUnitId: id } });
    const usedInProductUnits = await this.prisma.productUnit.count({ where: { unitId: id } });

    if (usedInProducts > 0 || usedInProductUnits > 0) {
      throw new ConflictException('Unit is currently in use and cannot be deactivated');
    }

    const unit = await this.prisma.unit.update({ where: { id }, data: { isActive: false } });
    await this.audit.log(userId, 'DEACTIVATE_UNIT', 'Unit', id.toString(), oldUnit, unit, ip);
    return unit;
  }
}
