import { Test, TestingModule } from '@nestjs/testing';
import { AuditService } from '../audit/audit.service';
import { PrismaService } from '../prisma/prisma.service';
import {
  DEFAULT_PHARMACY_SETTINGS,
  PHARMACY_SETTING_KEYS,
  SettingsService,
} from './settings.service';

describe('SettingsService', () => {
  let service: SettingsService;

  const mockPrisma = {
    appConfig: {
      findMany: jest.fn(),
      upsert: jest.fn(),
    },
    $transaction: jest.fn((ops: Promise<unknown>[]) => Promise.all(ops)),
  };

  const mockAudit = {
    log: jest.fn(),
  };

  beforeEach(async () => {
    const module: TestingModule = await Test.createTestingModule({
      providers: [
        SettingsService,
        { provide: PrismaService, useValue: mockPrisma },
        { provide: AuditService, useValue: mockAudit },
      ],
    }).compile();

    service = module.get<SettingsService>(SettingsService);
  });

  afterEach(() => {
    jest.clearAllMocks();
  });

  it('should return defaults when app_configs has no pharmacy entries', async () => {
    mockPrisma.appConfig.findMany.mockResolvedValue([]);

    const result = await service.getPharmacySettings();

    expect(result).toEqual(DEFAULT_PHARMACY_SETTINGS);
  });

  it('should return stored pharmacy settings', async () => {
    mockPrisma.appConfig.findMany.mockResolvedValue([
      { key: PHARMACY_SETTING_KEYS.pharmacyName, value: 'Apotek Sehat' },
      { key: PHARMACY_SETTING_KEYS.address, value: 'Jl. Merdeka No. 10' },
      { key: PHARMACY_SETTING_KEYS.phone, value: '021-5551234' },
      { key: PHARMACY_SETTING_KEYS.receiptFooter, value: 'Semoga lekas sembuh' },
    ]);

    const result = await service.getPharmacySettings();

    expect(result).toEqual({
      pharmacyName: 'Apotek Sehat',
      address: 'Jl. Merdeka No. 10',
      phone: '021-5551234',
      receiptFooter: 'Semoga lekas sembuh',
    });
  });

  it('should upsert updated settings and write audit log', async () => {
    mockPrisma.appConfig.findMany.mockResolvedValueOnce([]).mockResolvedValueOnce([
      { key: PHARMACY_SETTING_KEYS.pharmacyName, value: 'Apotek Arrahmanfarma' },
      { key: PHARMACY_SETTING_KEYS.address, value: 'Jl. Ahmad Yani 12' },
      { key: PHARMACY_SETTING_KEYS.phone, value: '08123456789' },
      { key: PHARMACY_SETTING_KEYS.receiptFooter, value: 'Terima kasih' },
    ]);
    mockPrisma.appConfig.upsert.mockResolvedValue({});

    const updated = await service.updatePharmacySettings(
      {
        address: '  Jl. Ahmad Yani 12  ',
        phone: '08123456789',
        receiptFooter: 'Terima kasih',
      },
      'owner-1',
      '127.0.0.1',
    );

    expect(mockPrisma.appConfig.upsert).toHaveBeenCalledTimes(3);
    expect(mockAudit.log).toHaveBeenCalledWith(
      'owner-1',
      'UPDATE_PHARMACY_SETTINGS',
      'AppConfig',
      'pharmacy',
      DEFAULT_PHARMACY_SETTINGS,
      updated,
      '127.0.0.1',
    );
    expect(updated.address).toBe('Jl. Ahmad Yani 12');
    expect(updated.phone).toBe('08123456789');
  });
});
