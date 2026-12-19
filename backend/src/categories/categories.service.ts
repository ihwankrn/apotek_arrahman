import { Injectable, NotFoundException, ConflictException } from '@nestjs/common';
import { PrismaService } from '../prisma/prisma.service';
import { AuditService } from '../audit/audit.service';
import { CreateCategoryDto, UpdateCategoryDto } from './dto/category.dto';

@Injectable()
export class CategoriesService {
  constructor(
    private prisma: PrismaService,
    private audit: AuditService,
  ) {}

  async findAll(page = 1, limit = 10, search?: string) {
    const skip = (page - 1) * limit;
    const where = search ? { name: { contains: search, mode: 'insensitive' as const } } : {};

    const [data, total] = await Promise.all([
      this.prisma.category.findMany({ where, skip, take: limit }),
      this.prisma.category.count({ where }),
    ]);

    return { data, total, page, limit };
  }

  async findOne(id: number) {
    const category = await this.prisma.category.findUnique({ where: { id } });
    if (!category) throw new NotFoundException('Category not found');
    return category;
  }

  async create(data: CreateCategoryDto, userId: string, ip?: string) {
    const exists = await this.prisma.category.findUnique({ where: { name: data.name } });
    if (exists) throw new ConflictException('Category name already exists');

    const category = await this.prisma.category.create({ data });
    await this.audit.log(
      userId,
      'CREATE_CATEGORY',
      'Category',
      category.id.toString(),
      null,
      category,
      ip,
    );
    return category;
  }

  async update(id: number, data: UpdateCategoryDto, userId: string, ip?: string) {
    const oldCategory = await this.findOne(id);
    const category = await this.prisma.category.update({ where: { id }, data });
    await this.audit.log(
      userId,
      'UPDATE_CATEGORY',
      'Category',
      id.toString(),
      oldCategory,
      category,
      ip,
    );
    return category;
  }

  async deactivate(id: number, userId: string, ip?: string) {
    const oldCategory = await this.findOne(id);
    const category = await this.prisma.category.update({
      where: { id },
      data: { isActive: false },
    });
    await this.audit.log(
      userId,
      'DEACTIVATE_CATEGORY',
      'Category',
      id.toString(),
      oldCategory,
      category,
      ip,
    );
    return category;
  }
}
