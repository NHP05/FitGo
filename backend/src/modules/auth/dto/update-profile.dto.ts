import { ApiPropertyOptional } from '@nestjs/swagger';
import { ExperienceLevel } from '@prisma/client';
import {
  IsBoolean,
  IsEnum,
  IsInt,
  IsNumber,
  IsOptional,
  IsString,
  Max,
  MaxLength,
  Min,
} from 'class-validator';

export class UpdateProfileDto {
  @ApiPropertyOptional({ example: 'Nguyễn Minh Khôi' })
  @IsOptional()
  @IsString()
  @MaxLength(120)
  fullName?: string;

  @ApiPropertyOptional({ example: 'Tăng sức bền & Giữ kỷ luật' })
  @IsOptional()
  @IsString()
  @MaxLength(120)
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

  @ApiPropertyOptional({ example: 172, minimum: 100, maximum: 240 })
  @IsOptional()
  @IsInt()
  @Min(100)
  @Max(240)
  heightCm?: number;

  @ApiPropertyOptional({ example: 68.5, minimum: 30, maximum: 250 })
  @IsOptional()
  @IsNumber()
  @Min(30)
  @Max(250)
  weightKg?: number;

  @ApiPropertyOptional({ example: 'seed-gym-fitgym-q10' })
  @IsOptional()
  @IsString()
  homeGymId?: string;

  @ApiPropertyOptional({ example: true })
  @IsOptional()
  @IsBoolean()
  medicalDisclaimerAccepted?: boolean;
}
