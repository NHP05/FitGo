import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';
import { ExperienceLevel } from '@prisma/client';
import {
  IsBoolean,
  IsEmail,
  IsEnum,
  IsInt,
  IsOptional,
  IsString,
  Matches,
  Max,
  MaxLength,
  Min,
  MinLength,
} from 'class-validator';

export class RegisterDto {
  @ApiProperty({ example: 'tanthu@fitgo.vn' })
  @IsEmail({}, { message: 'Email không hợp lệ' })
  email!: string;

  @ApiProperty({ example: 'FitGo@2026', minLength: 6 })
  @IsString()
  @MinLength(6, { message: 'Mật khẩu phải có ít nhất 6 ký tự' })
  @MaxLength(100)
  password!: string;

  @ApiProperty({ example: 'Nguyễn Minh Khôi' })
  @IsString()
  @Matches(/\S/, { message: 'Họ tên không được để trống' })
  @MinLength(2)
  @MaxLength(120)
  fullName!: string;

  @ApiPropertyOptional({ example: true })
  @IsOptional()
  @IsBoolean()
  medicalDisclaimerAccepted?: boolean;

  @ApiPropertyOptional({ example: 'Giảm mỡ & Tăng cơ bền vững' })
  @IsOptional()
  @IsString()
  @MaxLength(120)
  fitnessGoal?: string;

  @ApiPropertyOptional({ enum: ExperienceLevel, default: ExperienceLevel.BEGINNER })
  @IsOptional()
  @IsEnum(ExperienceLevel)
  experienceLevel?: ExperienceLevel;

  @ApiPropertyOptional({ example: 3, minimum: 1, maximum: 7 })
  @IsOptional()
  @IsInt()
  @Min(1)
  @Max(7)
  sessionsPerWeek?: number;
}
