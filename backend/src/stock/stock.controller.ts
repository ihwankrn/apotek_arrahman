import { Body, Controller, Get, Param, Post, Query, Request, UseGuards } from '@nestjs/common';
import { JwtAuthGuard } from '../auth/guards/jwt-auth.guard';
import { RoleGuard } from '../auth/guards/role.guard';
import { Roles } from '../auth/decorators/roles.decorator';
import { AdjustStockDto, StockInDto, StockOutDto } from './dto/stock.dto';
import { StockService } from './stock.service';

@Controller('stock')
@UseGuards(JwtAuthGuard, RoleGuard)
export class StockController {
  constructor(private service: StockService) {}

  @Post('in')
  @Roles('OWNER', 'MANAJEMEN_BARANG')
  stockIn(@Body() dto: StockInDto, @Request() req) {
    return this.service.stockIn(dto, req.user.id, req.ip);
  }

  @Post('out')
  @Roles('OWNER', 'MANAJEMEN_BARANG')
  stockOut(@Body() dto: StockOutDto, @Request() req) {
    return this.service.stockOut(dto, req.user.id, req.ip);
  }

  @Post('adjustment')
  @Roles('OWNER', 'MANAJEMEN_BARANG')
  adjust(@Body() dto: AdjustStockDto, @Request() req) {
    return this.service.adjust(dto, req.user.id, req.ip);
  }

  @Post('opening-balance/initialize')
  @Roles('OWNER')
  initializeOpeningBalances(@Request() req) {
    return this.service.initializeOpeningBalances(req.user.id, req.ip);
  }

  @Get('movements')
  findMovements(
    @Query('page') page: string,
    @Query('limit') limit: string,
    @Query('productId') productId: string,
    @Query('type') type: string,
    @Query('search') search: string,
  ) {
    return this.service.findMovements(
      Number(page) || 1,
      Number(limit) || 10,
      productId || undefined,
      type || undefined,
      search || undefined,
    );
  }

  @Get('products/:productId/movements')
  findProductMovements(
    @Param('productId') productId: string,
    @Query('page') page: string,
    @Query('limit') limit: string,
    @Query('type') type: string,
  ) {
    return this.service.findProductMovements(
      productId,
      Number(page) || 1,
      Number(limit) || 10,
      type || undefined,
    );
  }
}
