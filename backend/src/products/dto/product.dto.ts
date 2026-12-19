import {
  IsString,
  IsNotEmpty,
  IsOptional,
  IsNumber,
  IsInt,
  IsBoolean,
  IsArray,
  ValidateNested,
  Min,
} from 'class-validator';
import { Type } from 'class-transformer';

export class ProductBarcodeDto {
  @IsString()
  @IsNotEmpty()
  barcode: string;
}

export class ProductUnitDto {
  @IsInt()
  unitId: number;

  @IsNumber()
  @Min(0.01)
  conversionFactor: number;

  @IsNumber()
  @Min(0)
  sellingPrice: number;

  @IsBoolean()
  @IsOptional()
  isDefault?: boolean;
}

export class CreateProductDto {
  @IsInt()
  categoryId: number;

  @IsInt()
  @IsOptional()
  supplierId?: number;

  @IsString()
  @IsNotEmpty()
  name: string;

  @IsString()
  @IsNotEmpty()
  productCode: string;

  @IsString()
  @IsOptional()
  brand?: string;

  @IsString()
  @IsOptional()
  description?: string;

  @IsNumber()
  @Min(0)
  purchasePrice: number;

  @IsNumber()
  @Min(0)
  sellingPrice: number;

  @IsInt()
  @Min(0)
  @IsOptional()
  minimumStock?: number;

  @IsInt()
  @Min(0)
  @IsOptional()
  stock?: number;

  @IsInt()
  baseUnitId: number;

  @IsString()
  @IsOptional()
  medicineType?: string;

  @IsBoolean()
  @IsOptional()
  requiresPrescription?: boolean;

  @IsArray()
  @ValidateNested({ each: true })
  @Type(() => ProductBarcodeDto)
  @IsOptional()
  barcodes?: ProductBarcodeDto[];

  @IsArray()
  @ValidateNested({ each: true })
  @Type(() => ProductUnitDto)
  @IsOptional()
  productUnits?: ProductUnitDto[];
}

export class UpdateProductDto {
  @IsInt()
  @IsOptional()
  categoryId?: number;

  @IsInt()
  @IsOptional()
  supplierId?: number;

  @IsString()
  @IsOptional()
  name?: string;

  @IsString()
  @IsOptional()
  productCode?: string;

  @IsString()
  @IsOptional()
  brand?: string;

  @IsString()
  @IsOptional()
  description?: string;

  @IsNumber()
  @Min(0)
  @IsOptional()
  purchasePrice?: number;

  @IsNumber()
  @Min(0)
  @IsOptional()
  sellingPrice?: number;

  @IsInt()
  @Min(0)
  @IsOptional()
  minimumStock?: number;

  @IsInt()
  @IsOptional()
  baseUnitId?: number;

  @IsString()
  @IsOptional()
  medicineType?: string;

  @IsBoolean()
  @IsOptional()
  requiresPrescription?: boolean;

  @IsBoolean()
  @IsOptional()
  isActive?: boolean;

  @IsArray()
  @ValidateNested({ each: true })
  @Type(() => ProductBarcodeDto)
  @IsOptional()
  barcodes?: ProductBarcodeDto[];

  @IsArray()
  @ValidateNested({ each: true })
  @Type(() => ProductUnitDto)
  @IsOptional()
  productUnits?: ProductUnitDto[];
}
