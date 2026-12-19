import {
  IsBoolean,
  IsDateString,
  IsInt,
  IsNotEmpty,
  IsNumber,
  IsOptional,
  IsString,
  MaxLength,
  Min,
} from 'class-validator';

export class CreateBatchDto {
  @IsString()
  @IsNotEmpty()
  productId: string;

  @IsString()
  @IsNotEmpty()
  @MaxLength(80)
  batchNumber: string;

  @IsDateString()
  expiryDate: string;

  @IsInt()
  @Min(1)
  initialQuantity: number;

  @IsNumber({ maxDecimalPlaces: 2 })
  @Min(0)
  @IsOptional()
  purchasePrice?: number;

  @IsString()
  @MaxLength(255)
  @IsOptional()
  notes?: string;
}

export class UpdateBatchDto {
  @IsDateString()
  @IsOptional()
  expiryDate?: string;

  @IsInt()
  @Min(0)
  @IsOptional()
  remainingQuantity?: number;

  @IsNumber({ maxDecimalPlaces: 2 })
  @Min(0)
  @IsOptional()
  purchasePrice?: number;

  @IsString()
  @MaxLength(255)
  @IsOptional()
  notes?: string;

  @IsBoolean()
  @IsOptional()
  isActive?: boolean;
}
