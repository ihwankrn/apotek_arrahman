import {
  Controller,
  Get,
  Post,
  Patch,
  Delete,
  Body,
  Param,
  Query,
  UseGuards,
  Request,
} from '@nestjs/common';
import { UnitsService } from './units.service';
import { CreateUnitDto, UpdateUnitDto } from './dto/unit.dto';
import { JwtAuthGuard } from '../auth/guards/jwt-auth.guard';
import { RoleGuard } from '../auth/guards/role.guard';
import { Roles } from '../auth/decorators/roles.decorator';

@Controller('units')
@UseGuards(JwtAuthGuard, RoleGuard)
export class UnitsController {
  constructor(private service: UnitsService) {}

  @Get()
  findAll(
    @Query('page') page: number,
    @Query('limit') limit: number,
    @Query('search') search: string,
  ) {
    return this.service.findAll(Number(page) || 1, Number(limit) || 10, search);
  }

  @Get(':id')
  findOne(@Param('id') id: string) {
    return this.service.findOne(Number(id));
  }

  @Post()
  @Roles('OWNER', 'MANAJEMEN_BARANG')
  create(@Body() data: CreateUnitDto, @Request() req) {
    return this.service.create(data, req.user.id, req.ip);
  }

  @Patch(':id')
  @Roles('OWNER', 'MANAJEMEN_BARANG')
  update(@Param('id') id: string, @Body() data: UpdateUnitDto, @Request() req) {
    return this.service.update(Number(id), data, req.user.id, req.ip);
  }

  @Delete(':id')
  @Roles('OWNER', 'MANAJEMEN_BARANG')
  deactivate(@Param('id') id: string, @Request() req) {
    return this.service.deactivate(Number(id), req.user.id, req.ip);
  }
}
