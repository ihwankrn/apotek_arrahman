import {
  BadRequestException,
  ConflictException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import * as bcrypt from 'bcrypt';
import { AuditService } from '../audit/audit.service';
import { PrismaService } from '../prisma/prisma.service';
import {
  ALLOWED_ROLES,
  CreateUserDto,
  ResetPasswordDto,
  UpdateUserDto,
  UpdateUserStatusDto,
} from './dto/users.dto';

const BCRYPT_ROUNDS = 10;

@Injectable()
export class UsersService {
  constructor(
    private prisma: PrismaService,
    private audit: AuditService,
  ) {}

  private sanitizeUser(user: any) {
    return {
      id: user.id,
      username: user.username,
      fullName: user.fullName,
      role: user.role?.name ?? user.role,
      roleId: user.roleId,
      isActive: user.isActive,
      createdAt: user.createdAt,
      updatedAt: user.updatedAt,
    };
  }

  async findAll(params: {
    page?: number;
    limit?: number;
    search?: string;
    role?: string;
    isActive?: boolean;
  }) {
    const page = Math.max(1, Number(params.page) || 1);
    const limit = Math.min(100, Math.max(1, Number(params.limit) || 20));
    const skip = (page - 1) * limit;

    const where: any = {};

    const search = params.search?.trim();
    if (search) {
      where.OR = [
        { username: { contains: search, mode: 'insensitive' } },
        { fullName: { contains: search, mode: 'insensitive' } },
      ];
    }

    if (params.role && (ALLOWED_ROLES as readonly string[]).includes(params.role)) {
      where.role = { name: params.role };
    }

    if (typeof params.isActive === 'boolean') {
      where.isActive = params.isActive;
    }

    const [rows, total] = await Promise.all([
      this.prisma.user.findMany({
        where,
        include: { role: true },
        orderBy: [{ isActive: 'desc' }, { createdAt: 'desc' }],
        skip,
        take: limit,
      }),
      this.prisma.user.count({ where }),
    ]);

    return {
      data: rows.map((row) => this.sanitizeUser(row)),
      meta: {
        total,
        page,
        limit,
        totalPages: total === 0 ? 1 : Math.ceil(total / limit),
      },
    };
  }

  async findOne(id: string) {
    const user = await this.prisma.user.findUnique({
      where: { id },
      include: { role: true },
    });

    if (!user) {
      throw new NotFoundException('Pengguna tidak ditemukan.');
    }

    return this.sanitizeUser(user);
  }

  async create(dto: CreateUserDto, actorId: string, ip?: string) {
    const username = dto.username.trim().toLowerCase();
    const existing = await this.prisma.user.findUnique({ where: { username } });
    if (existing) {
      throw new ConflictException(`Username "${username}" sudah digunakan.`);
    }

    const role = await this.prisma.role.findUnique({ where: { name: dto.role } });
    if (!role) {
      throw new BadRequestException(`Role "${dto.role}" tidak ditemukan di database.`);
    }

    const passwordHash = await bcrypt.hash(dto.password, BCRYPT_ROUNDS);

    const created = await this.prisma.user.create({
      data: {
        username,
        password: passwordHash,
        fullName: dto.fullName.trim(),
        roleId: role.id,
        isActive: true,
      },
      include: { role: true },
    });

    const sanitized = this.sanitizeUser(created);
    await this.audit.log(actorId, 'CREATE_USER', 'User', created.id, null, sanitized, ip);
    return sanitized;
  }

  async update(id: string, dto: UpdateUserDto, actorId: string, ip?: string) {
    const existing = await this.prisma.user.findUnique({
      where: { id },
      include: { role: true },
    });
    if (!existing) {
      throw new NotFoundException('Pengguna tidak ditemukan.');
    }

    const data: { fullName?: string; roleId?: number } = {};
    if (dto.fullName !== undefined) {
      data.fullName = dto.fullName.trim();
    }

    if (dto.role !== undefined && dto.role !== existing.role.name) {
      if (id === actorId && dto.role !== 'OWNER') {
        throw new BadRequestException('Anda tidak dapat menurunkan role akun Anda sendiri.');
      }
      const role = await this.prisma.role.findUnique({ where: { name: dto.role } });
      if (!role) {
        throw new BadRequestException(`Role "${dto.role}" tidak ditemukan di database.`);
      }
      data.roleId = role.id;
    }

    if (Object.keys(data).length === 0) {
      return this.sanitizeUser(existing);
    }

    const updated = await this.prisma.user.update({
      where: { id },
      data,
      include: { role: true },
    });

    const previousSanitized = this.sanitizeUser(existing);
    const updatedSanitized = this.sanitizeUser(updated);

    await this.audit.log(
      actorId,
      'UPDATE_USER',
      'User',
      id,
      previousSanitized,
      updatedSanitized,
      ip,
    );

    return updatedSanitized;
  }

  async updateStatus(id: string, dto: UpdateUserStatusDto, actorId: string, ip?: string) {
    const existing = await this.prisma.user.findUnique({
      where: { id },
      include: { role: true },
    });
    if (!existing) {
      throw new NotFoundException('Pengguna tidak ditemukan.');
    }

    if (id === actorId && !dto.isActive) {
      throw new BadRequestException('Anda tidak dapat menonaktifkan akun Anda sendiri.');
    }

    const updated = await this.prisma.user.update({
      where: { id },
      data: { isActive: dto.isActive },
      include: { role: true },
    });

    if (!dto.isActive) {
      await this.prisma.session.deleteMany({ where: { userId: id } });
    }

    const action = dto.isActive ? 'ACTIVATE_USER' : 'DEACTIVATE_USER';
    await this.audit.log(
      actorId,
      action,
      'User',
      id,
      { isActive: existing.isActive },
      { isActive: updated.isActive },
      ip,
    );

    return this.sanitizeUser(updated);
  }

  async resetPassword(id: string, dto: ResetPasswordDto, actorId: string, ip?: string) {
    const existing = await this.prisma.user.findUnique({
      where: { id },
      include: { role: true },
    });
    if (!existing) {
      throw new NotFoundException('Pengguna tidak ditemukan.');
    }

    const passwordHash = await bcrypt.hash(dto.newPassword, BCRYPT_ROUNDS);
    await this.prisma.user.update({
      where: { id },
      data: { password: passwordHash },
    });

    await this.prisma.session.deleteMany({ where: { userId: id } });

    await this.audit.log(
      actorId,
      'RESET_PASSWORD',
      'User',
      id,
      null,
      { username: existing.username, passwordReset: true },
      ip,
    );

    return { message: 'Password berhasil direset.' };
  }
}
