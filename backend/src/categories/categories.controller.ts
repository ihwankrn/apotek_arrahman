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
import { CategoriesService } from './categories.service';
import { CreateCategoryDto, UpdateCategoryDto } from './dto/category.dto';
import { JwtAuthGuard } from '../auth/guards/jwt-auth.guard';
import { RoleGuard } from '../auth/guards/role.guard';
import { Roles } from '../auth/decorators/roles.decorator';

@Controller('categories')
@UseGuards(JwtAuthGuard, RoleGuard)
export class CategoriesController {
  constructor(private service: CategoriesService) {}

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
  create(@Body() data: CreateCategoryDto, @Request() req) {
    return this.service.create(data, req.user.id, req.ip);
  }

  @Patch(':id')
  @Roles('OWNER', 'MANAJEMEN_BARANG')
  update(@Param('id') id: string, @Body() data: UpdateCategoryDto, @Request() req) {
    return this.service.update(Number(id), data, req.user.id, req.ip);
  }

  @Delete(':id')
  @Roles('OWNER', 'MANAJEMEN_BARANG')
  deactivate(@Param('id') id: string, @Request() req) {
    return this.service.deactivate(Number(id), req.user.id, req.ip);
  }
}
