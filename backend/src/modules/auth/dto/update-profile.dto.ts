import { ApiPropertyOptional } from '@nestjs/swagger';
import { ExperienceLevel, Gender } from '@prisma/client';
import {
  IsBoolean,
  IsEmail,
  IsEnum,
  IsInt,
  IsNumber,
  IsOptional,
  IsString,
  Max,
  MaxLength,
  Min,
  MinLength,
} from 'class-validator';

export class UpdateProfileDto {
  @ApiPropertyOptional({ example: 'Nguyễn Minh Khôi' })
  @IsOptional()
  @IsString()
  @MinLength(2)
  @MaxLength(120)
  fullName?: string;

  @ApiPropertyOptional({ example: 'member@fitgo.vn' })
  @IsOptional()
  @IsEmail()
  @MaxLength(160)
  email?: string;

  @ApiPropertyOptional({
    example: 'Giảm mỡ',
    description:
      'Mục tiêu tập luyện: Giảm mỡ | Giữ dáng | Tăng cơ | Tập vai | Tập ngực | Tập chân | Tập bụng',
  })
  @IsOptional()
  @IsString()
  @MaxLength(160)
  fitnessGoal?: string;

  @ApiPropertyOptional({ enum: ExperienceLevel })
  @IsOptional()
  @IsEnum(ExperienceLevel)
  experienceLevel?: ExperienceLevel;

  @ApiPropertyOptional({ example: 4, minimum: 1, maximum: 7 })
  @IsOptional()
  @IsInt()
  @Min(1)
  @Max(7)
  sessionsPerWeek?: number;

  @ApiPropertyOptional({ example: 170, minimum: 100, maximum: 250 })
  @IsOptional()
  @IsInt()
  @Min(100)
  @Max(250)
  heightCm?: number;

  @ApiPropertyOptional({ example: 68.0, minimum: 30, maximum: 250 })
  @IsOptional()
  @IsNumber()
  @Min(30)
  @Max(250)
  weightKg?: number;

  @ApiPropertyOptional({ example: 22, minimum: 13, maximum: 100 })
  @IsOptional()
  @IsInt()
  @Min(13)
  @Max(100)
  age?: number;

  @ApiPropertyOptional({ enum: Gender, example: Gender.MALE })
  @IsOptional()
  @IsEnum(Gender)
  gender?: Gender;

  @ApiPropertyOptional({ example: true })
  @IsOptional()
  @IsBoolean()
  medicalDisclaimerAccepted?: boolean;

  @ApiPropertyOptional({ example: true })
  @IsOptional()
  @IsBoolean()
  privacyConsentAccepted?: boolean;

  @ApiPropertyOptional({ description: 'ID phòng gym đối tác' })
  @IsOptional()
  @IsString()
  @MaxLength(80)
  homeGymId?: string;
}
