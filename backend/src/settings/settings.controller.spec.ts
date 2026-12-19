import { Reflector } from '@nestjs/core';
import { Test, TestingModule } from '@nestjs/testing';
import { RoleGuard } from '../auth/guards/role.guard';
import { SettingsController } from './settings.controller';
import { SettingsService } from './settings.service';

describe('SettingsController', () => {
  let controller: SettingsController;
  let service: SettingsService;

  const mockService = {
    getPharmacySettings: jest.fn(),
    updatePharmacySettings: jest.fn(),
  };

  beforeEach(async () => {
    const module: TestingModule = await Test.createTestingModule({
      controllers: [SettingsController],
      providers: [{ provide: SettingsService, useValue: mockService }],
    }).compile();

    controller = module.get<SettingsController>(SettingsController);
    service = module.get<SettingsService>(SettingsService);
  });

  afterEach(() => {
    jest.clearAllMocks();
  });

  it('should delegate getPharmacySettings', async () => {
    await controller.getPharmacySettings();
    expect(service.getPharmacySettings).toHaveBeenCalled();
  });

  it('should delegate updatePharmacySettings with user info', async () => {
    const dto = { address: 'Jl. Test 1' };
    const req = { user: { id: 'owner-1' }, ip: '127.0.0.1' };
    await controller.updatePharmacySettings(dto, req);
    expect(service.updatePharmacySettings).toHaveBeenCalledWith(dto, 'owner-1', '127.0.0.1');
  });

  it('should restrict PATCH /settings/pharmacy to OWNER and allow GET for any authenticated user', () => {
    expect(
      Reflect.getMetadata('roles', SettingsController.prototype.getPharmacySettings),
    ).toBeUndefined();
    expect(
      Reflect.getMetadata('roles', SettingsController.prototype.updatePharmacySettings),
    ).toEqual(['OWNER']);

    const guard = new RoleGuard(new Reflector());
    const makeCtx = (role: string) =>
      ({
        getHandler: () => SettingsController.prototype.updatePharmacySettings,
        getClass: () => SettingsController,
        switchToHttp: () => ({
          getRequest: () => ({ user: { role } }),
        }),
      }) as never;

    expect(guard.canActivate(makeCtx('OWNER'))).toBe(true);
    expect(() => guard.canActivate(makeCtx('PEGAWAI'))).toThrow('Insufficient permissions');
    expect(() => guard.canActivate(makeCtx('MANAJEMEN_BARANG'))).toThrow(
      'Insufficient permissions',
    );
  });
});
