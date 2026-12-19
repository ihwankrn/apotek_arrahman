import { IsNotEmpty, IsOptional, IsString, MaxLength } from 'class-validator';

export class UpdatePharmacySettingsDto {
  @IsString()
  @IsNotEmpty()
  @MaxLength(120)
  @IsOptional()
  pharmacyName?: string;

  @IsString()
  @MaxLength(255)
  @IsOptional()
  address?: string;

  @IsString()
  @MaxLength(50)
  @IsOptional()
  phone?: string;

  @IsString()
  @MaxLength(200)
  @IsOptional()
  receiptFooter?: string;
}
