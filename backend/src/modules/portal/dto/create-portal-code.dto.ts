import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';
import {
  IsInt,
  IsOptional,
  IsString,
  Max,
  MaxLength,
  Min,
} from 'class-validator';

export class CreatePortalCodeDto {
  @ApiProperty({ example: 90, minimum: 7, maximum: 730 })
  @IsInt()
  @Min(7)
  @Max(730)
  durationDays!: number;

  @ApiPropertyOptional({ example: 'Nguyễn Văn A - Thẻ hội viên #109' })
  @IsOptional()
  @IsString()
  @MaxLength(255)
  note?: string;

  @ApiPropertyOptional({ example: 'Gói Hội Viên 3 Tháng (FitGo Premium B2B2C)' })
  @IsOptional()
  @IsString()
  @MaxLength(120)
  planName?: string;

  @ApiPropertyOptional({ example: 100, minimum: 0, maximum: 500 })
  @IsOptional()
  @IsInt()
  @Min(0)
  @Max(500)
  bonusFitPoints?: number;
}
