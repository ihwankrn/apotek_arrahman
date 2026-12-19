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
import { ProductsService } from './products.service';
import { CreateProductDto, UpdateProductDto } from './dto/product.dto';
import { JwtAuthGuard } from '../auth/guards/jwt-auth.guard';
import { RoleGuard } from '../auth/guards/role.guard';
import { Roles } from '../auth/decorators/roles.decorator';

@Controller('products')
@UseGuards(JwtAuthGuard, RoleGuard)
export class ProductsController {
  constructor(private service: ProductsService) {}

  @Get()
  findAll(
    @Query('page') page: number,
    @Query('limit') limit: number,
    @Query('search') search: string,
    @Query('categoryId') categoryId: number,
    @Query('isActive') isActive: string,
  ) {
    const isActiveFilter = isActive === 'true' ? true : isActive === 'false' ? false : undefined;
    return this.service.findAll(
      Number(page) || 1,
      Number(limit) || 10,
      search,
      Number(categoryId) || undefined,
      isActiveFilter,
    );
  }

  @Get('barcode/:barcode')
  findByBarcode(@Param('barcode') barcode: string) {
    return this.service.findByBarcode(barcode);
  }

  @Get(':id')
  findOne(@Param('id') id: string) {
    return this.service.findOne(id);
  }

  @Post()
  @Roles('OWNER', 'MANAJEMEN_BARANG')
  create(@Body() data: CreateProductDto, @Request() req) {
    return this.service.create(data, req.user.id, req.ip);
  }

  @Patch(':id')
  @Roles('OWNER', 'MANAJEMEN_BARANG')
  update(@Param('id') id: string, @Body() data: UpdateProductDto, @Request() req) {
    return this.service.update(id, data, req.user.id, req.ip);
  }

  @Delete(':id')
  @Roles('OWNER', 'MANAJEMEN_BARANG')
  deactivate(@Param('id') id: string, @Request() req) {
    return this.service.deactivate(id, req.user.id, req.ip);
  }
}
