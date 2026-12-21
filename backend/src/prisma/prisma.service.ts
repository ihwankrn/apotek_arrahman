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

  try {
    const url = new URL(value);
    if (url.hostname.includes('supabase.com') || url.hostname.includes('supabase.co')) {
      if (url.port === '6543' && !url.searchParams.has('pgbouncer')) {
        url.searchParams.set('pgbouncer', 'true');
      }
      if (!url.searchParams.has('connection_limit')) {
        url.searchParams.set('connection_limit', '1');
      }
      if (!url.searchParams.has('sslmode')) {
        url.searchParams.set('sslmode', 'require');
      }
      if (!url.searchParams.has('connect_timeout')) {
        url.searchParams.set('connect_timeout', '15');
      }
      return url.toString();
    }
  } catch {
    // Keep normalized string if URL parsing fails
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
    try {
      await this.$connect();
    } catch (error) {
      if (process.env.VERCEL === '1') {
        console.error('[PrismaService] Initial connect failed in Vercel:', error);
        return;
      }
      throw error;
    }
  }

  async onModuleDestroy() {
    await this.$disconnect();
  }
}
