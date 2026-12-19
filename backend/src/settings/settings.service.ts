import { Injectable } from '@nestjs/common';
import { AuditService } from '../audit/audit.service';
import { PrismaService } from '../prisma/prisma.service';
import { UpdatePharmacySettingsDto } from './dto/settings.dto';

export const PHARMACY_SETTING_KEYS = {
  pharmacyName: 'pharmacy_name',
  address: 'pharmacy_address',
  phone: 'pharmacy_phone',
  receiptFooter: 'receipt_footer',
} as const;

export const DEFAULT_PHARMACY_SETTINGS = {
  pharmacyName: 'Apotek Arrahmanfarma',
  address: '',
  phone: '',
  receiptFooter: 'Terima kasih atas kunjungan Anda',
};

@Injectable()
export class SettingsService {
  constructor(
    private prisma: PrismaService,
    private audit: AuditService,
  ) {}

  async getPharmacySettings() {
    const keys = Object.values(PHARMACY_SETTING_KEYS);
    const rows = await this.prisma.appConfig.findMany({
      where: { key: { in: keys } },
    });

    const map = new Map(rows.map((row) => [row.key, row.value]));

    return {
      pharmacyName:
        map.get(PHARMACY_SETTING_KEYS.pharmacyName)?.trim() ||
        DEFAULT_PHARMACY_SETTINGS.pharmacyName,
      address: map.get(PHARMACY_SETTING_KEYS.address) ?? DEFAULT_PHARMACY_SETTINGS.address,
      phone: map.get(PHARMACY_SETTING_KEYS.phone) ?? DEFAULT_PHARMACY_SETTINGS.phone,
      receiptFooter:
        map.get(PHARMACY_SETTING_KEYS.receiptFooter)?.trim() ||
        DEFAULT_PHARMACY_SETTINGS.receiptFooter,
    };
  }

  async updatePharmacySettings(dto: UpdatePharmacySettingsDto, userId: string, ip?: string) {
    const previous = await this.getPharmacySettings();

    const entries: Array<[string, string]> = [];
    if (dto.pharmacyName !== undefined) {
      entries.push([PHARMACY_SETTING_KEYS.pharmacyName, dto.pharmacyName.trim()]);
    }
    if (dto.address !== undefined) {
      entries.push([PHARMACY_SETTING_KEYS.address, dto.address.trim()]);
    }
    if (dto.phone !== undefined) {
      entries.push([PHARMACY_SETTING_KEYS.phone, dto.phone.trim()]);
    }
    if (dto.receiptFooter !== undefined) {
      entries.push([PHARMACY_SETTING_KEYS.receiptFooter, dto.receiptFooter.trim()]);
    }

    if (entries.length > 0) {
      await this.prisma.$transaction(
        entries.map(([key, value]) =>
          this.prisma.appConfig.upsert({
            where: { key },
            update: { value },
            create: { key, value },
          }),
        ),
      );
    }

    const updated = await this.getPharmacySettings();

    await this.audit.log(
      userId,
      'UPDATE_PHARMACY_SETTINGS',
      'AppConfig',
      'pharmacy',
      previous,
      updated,
      ip,
    );

    return updated;
  }
}
