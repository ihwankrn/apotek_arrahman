import { BadRequestException, Injectable } from '@nestjs/common';
import { PrismaService } from '../prisma/prisma.service';

export interface FindAuditLogsParams {
  page?: number;
  limit?: number;
  action?: string;
  entity?: string;
  userId?: string;
  search?: string;
  startDate?: string;
  endDate?: string;
}

@Injectable()
export class AuditService {
  constructor(private prisma: PrismaService) {}

  async log(
    userId: string,
    action: string,
    entity: string,
    entityId: string,
    oldData: any,
    newData: any,
    ipAddress?: string,
  ) {
    await this.prisma.auditLog.create({
      data: {
        userId,
        action,
        entity,
        entityId,
        oldData,
        newData,
        ipAddress,
      },
    });
  }

  async findAll(params: FindAuditLogsParams) {
    const page = Math.max(1, Number(params.page) || 1);
    const limit = Math.min(100, Math.max(1, Number(params.limit) || 20));
    const skip = (page - 1) * limit;

    const where: any = {};

    if (params.action?.trim()) {
      where.action = params.action.trim();
    }

    if (params.entity?.trim()) {
      where.entity = params.entity.trim();
    }

    if (params.userId?.trim()) {
      where.userId = params.userId.trim();
    }

    if (params.search?.trim()) {
      const search = params.search.trim();
      where.OR = [
        { action: { contains: search, mode: 'insensitive' } },
        { entity: { contains: search, mode: 'insensitive' } },
        { entityId: { contains: search, mode: 'insensitive' } },
        { user: { username: { contains: search, mode: 'insensitive' } } },
        { user: { fullName: { contains: search, mode: 'insensitive' } } },
      ];
    }

    if (params.startDate || params.endDate) {
      where.createdAt = {};
      if (params.startDate) {
        const start = new Date(params.startDate);
        if (Number.isNaN(start.getTime())) {
          throw new BadRequestException('Format startDate tidak valid.');
        }
        where.createdAt.gte = start;
      }
      if (params.endDate) {
        const end = new Date(params.endDate);
        if (Number.isNaN(end.getTime())) {
          throw new BadRequestException('Format endDate tidak valid.');
        }
        where.createdAt.lte = end;
      }
      if (where.createdAt.gte && where.createdAt.lte && where.createdAt.gte > where.createdAt.lte) {
        throw new BadRequestException('startDate tidak boleh lebih besar dari endDate.');
      }
    }

    const [rows, total] = await Promise.all([
      this.prisma.auditLog.findMany({
        where,
        include: {
          user: {
            select: {
              id: true,
              username: true,
              fullName: true,
              role: { select: { name: true } },
            },
          },
        },
        orderBy: { createdAt: 'desc' },
        skip,
        take: limit,
      }),
      this.prisma.auditLog.count({ where }),
    ]);

    return {
      data: rows.map((row) => ({
        id: row.id,
        userId: row.userId,
        user: row.user
          ? {
              id: row.user.id,
              username: row.user.username,
              fullName: row.user.fullName,
              role: row.user.role?.name ?? null,
            }
          : null,
        action: row.action,
        entity: row.entity,
        entityId: row.entityId,
        oldData: row.oldData,
        newData: row.newData,
        ipAddress: row.ipAddress,
        createdAt: row.createdAt,
      })),
      meta: {
        total,
        page,
        limit,
        totalPages: total === 0 ? 1 : Math.ceil(total / limit),
      },
    };
  }
}
