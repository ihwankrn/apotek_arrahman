import {
  Body,
  Controller,
  Get,
  Param,
  Patch,
  Post,
  Query,
  Request,
  UseGuards,
} from '@nestjs/common';
import { Roles } from '../auth/decorators/roles.decorator';
import { JwtAuthGuard } from '../auth/guards/jwt-auth.guard';
import { RoleGuard } from '../auth/guards/role.guard';
import { BatchesService } from './batches.service';
import { CreateBatchDto, UpdateBatchDto } from './dto/batches.dto';

@Controller('batches')
@UseGuards(JwtAuthGuard, RoleGuard)
export class BatchesController {
  constructor(private service: BatchesService) {}

  @Get()
  findAll(
    @Query('page') page?: string,
    @Query('limit') limit?: string,
    @Query('productId') productId?: string,
    @Query('search') search?: string,
    @Query('status') status?: string,
    @Query('daysAhead') daysAhead?: string,
  ) {
    return this.service.findAll({
      page: page ? Number(page) : undefined,
      limit: limit ? Number(limit) : undefined,
      productId,
      search,
      status,
      daysAhead: daysAhead ? Number(daysAhead) : undefined,
    });
  }

  @Get('alerts/summary')
  getAlertsSummary(@Query('daysAhead') daysAhead?: string) {
    return this.service.getAlertsSummary(daysAhead ? Number(daysAhead) : undefined);
  }

  @Post()
  @Roles('OWNER', 'MANAJEMEN_BARANG')
  create(@Body() dto: CreateBatchDto, @Request() req) {
    return this.service.create(dto, req.user.id, req.ip);
  }

  @Patch(':id')
  @Roles('OWNER', 'MANAJEMEN_BARANG')
  update(@Param('id') id: string, @Body() dto: UpdateBatchDto, @Request() req) {
    return this.service.update(id, dto, req.user.id, req.ip);
  }
}
