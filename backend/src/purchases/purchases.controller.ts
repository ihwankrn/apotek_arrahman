import {
  Body,
  Controller,
  Get,
  HttpCode,
  HttpStatus,
  Param,
  Post,
  Query,
  Request,
  UseGuards,
} from '@nestjs/common';
import { Roles } from '../auth/decorators/roles.decorator';
import { JwtAuthGuard } from '../auth/guards/jwt-auth.guard';
import { RoleGuard } from '../auth/guards/role.guard';
import { CreatePurchaseDto } from './dto/purchase.dto';
import { PurchasesService } from './purchases.service';

@Controller('purchases')
@UseGuards(JwtAuthGuard, RoleGuard)
export class PurchasesController {
  constructor(private service: PurchasesService) {}

  @Post()
  @Roles('OWNER', 'MANAJEMEN_BARANG')
  create(@Body() dto: CreatePurchaseDto, @Request() req) {
    return this.service.create(dto, req.user.id, req.ip);
  }

  @Get()
  @Roles('OWNER', 'MANAJEMEN_BARANG')
  findAll(
    @Query('page') page: string,
    @Query('limit') limit: string,
    @Query('status') status: string,
    @Query('supplierId') supplierId: string,
    @Query('search') search: string,
  ) {
    return this.service.findAll(
      Number(page) || 1,
      Number(limit) || 10,
      status || undefined,
      Number(supplierId) || undefined,
      search || undefined,
    );
  }

  @Get(':id')
  @Roles('OWNER', 'MANAJEMEN_BARANG')
  findOne(@Param('id') id: string) {
    return this.service.findOne(id);
  }

  @Post(':id/receive')
  @Roles('OWNER', 'MANAJEMEN_BARANG')
  @HttpCode(HttpStatus.OK)
  receive(@Param('id') id: string, @Request() req) {
    return this.service.receive(id, req.user.id, req.ip);
  }

  @Post(':id/cancel')
  @Roles('OWNER', 'MANAJEMEN_BARANG')
  @HttpCode(HttpStatus.OK)
  cancel(@Param('id') id: string, @Request() req) {
    return this.service.cancel(id, req.user.id, req.ip);
  }
}
