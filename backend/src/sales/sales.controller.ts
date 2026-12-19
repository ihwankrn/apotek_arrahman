import {
  Body,
  Controller,
  Get,
  Headers,
  Param,
  Post,
  Query,
  Request,
  UseGuards,
} from '@nestjs/common';
import { Roles } from '../auth/decorators/roles.decorator';
import { JwtAuthGuard } from '../auth/guards/jwt-auth.guard';
import { RoleGuard } from '../auth/guards/role.guard';
import { CreateSaleDto, VoidSaleDto } from './dto/sale.dto';
import { SalesService } from './sales.service';

@Controller('sales')
@UseGuards(JwtAuthGuard, RoleGuard)
export class SalesController {
  constructor(private service: SalesService) {}

  @Post()
  @Roles('OWNER', 'PEGAWAI')
  create(
    @Body() dto: CreateSaleDto,
    @Request() req,
    @Headers('idempotency-key') idempotencyKey?: string,
  ) {
    return this.service.create(dto, req.user.id, req.ip, idempotencyKey);
  }

  @Post(':id/void')
  @Roles('OWNER')
  voidSale(@Param('id') id: string, @Body() dto: VoidSaleDto, @Request() req) {
    return this.service.voidSale(id, dto.reason, req.user.id, req.ip);
  }

  @Get()
  @Roles('OWNER', 'PEGAWAI', 'MANAJEMEN_BARANG')
  findAll(
    @Query('page') page: string,
    @Query('limit') limit: string,
    @Query('paymentMethod') paymentMethod: string,
    @Query('status') status: string,
    @Query('search') search: string,
    @Query('startDate') startDate: string,
    @Query('endDate') endDate: string,
    @Query('userId') userId: string,
  ) {
    return this.service.findAll(
      Number(page) || 1,
      Number(limit) || 10,
      paymentMethod || undefined,
      status || undefined,
      search || undefined,
      startDate || undefined,
      endDate || undefined,
      userId || undefined,
    );
  }

  @Get('reports/summary')
  @Roles('OWNER')
  getReportSummary(
    @Query('startDate') startDate: string,
    @Query('endDate') endDate: string,
    @Query('groupBy') groupBy: string,
  ) {
    const normalizedGroupBy = groupBy === 'week' || groupBy === 'month' ? groupBy : 'day';
    return this.service.getReportSummary(
      startDate || undefined,
      endDate || undefined,
      normalizedGroupBy,
    );
  }

  @Get(':id')
  @Roles('OWNER', 'PEGAWAI', 'MANAJEMEN_BARANG')
  findOne(@Param('id') id: string) {
    return this.service.findOne(id);
  }
}
