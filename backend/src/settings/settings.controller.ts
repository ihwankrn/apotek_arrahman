import { Body, Controller, Get, Patch, Request, UseGuards } from '@nestjs/common';
import { Roles } from '../auth/decorators/roles.decorator';
import { JwtAuthGuard } from '../auth/guards/jwt-auth.guard';
import { RoleGuard } from '../auth/guards/role.guard';
import { UpdatePharmacySettingsDto } from './dto/settings.dto';
import { SettingsService } from './settings.service';

@Controller('settings')
@UseGuards(JwtAuthGuard, RoleGuard)
export class SettingsController {
  constructor(private service: SettingsService) {}

  @Get('pharmacy')
  getPharmacySettings() {
    return this.service.getPharmacySettings();
  }

  @Patch('pharmacy')
  @Roles('OWNER')
  updatePharmacySettings(@Body() dto: UpdatePharmacySettingsDto, @Request() req) {
    return this.service.updatePharmacySettings(dto, req.user.id, req.ip);
  }
}
