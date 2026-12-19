import {
  IsBoolean,
  IsIn,
  IsNotEmpty,
  IsOptional,
  IsString,
  Matches,
  MaxLength,
  MinLength,
} from 'class-validator';

export const ALLOWED_ROLES = ['OWNER', 'PEGAWAI', 'MANAJEMEN_BARANG'] as const;
export type AllowedRole = (typeof ALLOWED_ROLES)[number];

export class CreateUserDto {
  @IsString()
  @IsNotEmpty()
  @MinLength(3)
  @MaxLength(50)
  @Matches(/^[a-zA-Z0-9._-]+$/, {
    message: 'Username hanya boleh berisi huruf, angka, titik, garis bawah, atau tanda hubung.',
  })
  username: string;

  @IsString()
  @IsNotEmpty()
  @MinLength(6)
  @MaxLength(100)
  password: string;

  @IsString()
  @IsNotEmpty()
  @MaxLength(120)
  fullName: string;

  @IsString()
  @IsIn(ALLOWED_ROLES, {
    message: 'Role tidak valid. Pilih OWNER, PEGAWAI, atau MANAJEMEN_BARANG.',
  })
  role: AllowedRole;
}

export class UpdateUserDto {
  @IsString()
  @IsNotEmpty()
  @MaxLength(120)
  @IsOptional()
  fullName?: string;

  @IsString()
  @IsIn(ALLOWED_ROLES, {
    message: 'Role tidak valid. Pilih OWNER, PEGAWAI, atau MANAJEMEN_BARANG.',
  })
  @IsOptional()
  role?: AllowedRole;
}

export class UpdateUserStatusDto {
  @IsBoolean()
  isActive: boolean;
}

export class ResetPasswordDto {
  @IsString()
  @IsNotEmpty()
  @MinLength(6)
  @MaxLength(100)
  newPassword: string;
}
