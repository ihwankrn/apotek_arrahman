import { Injectable, OnModuleInit, OnModuleDestroy } from '@nestjs/common';
import { PrismaClient } from '@prisma/client';

export function normalizeDatabaseUrl(raw?: string): string | undefined {
  if (!raw) return raw;
  let value = raw.trim();
  if (value.startsWith('DATABASE_URL=')) {
    value = value.slice('DATABASE_URL='.length).trim();
  }
  if (
    (value.startsWith('"') && value.endsWith('"')) ||
    (value.startsWith("'") && value.endsWith("'"))
  ) {
    value = value.slice(1, -1).trim();
  }
  return value;
}

@Injectable()
export class PrismaService extends PrismaClient implements OnModuleInit, OnModuleDestroy {
  constructor() {
    const normalized = normalizeDatabaseUrl(process.env.DATABASE_URL);
    if (normalized) {
      process.env.DATABASE_URL = normalized;
    }
    super(
      normalized
        ? { datasources: { db: { url: normalized } } }
        : undefined,
    );
  }

  async onModuleInit() {
    await this.$connect();
  }

  async onModuleDestroy() {
    await this.$disconnect();
  }
}
