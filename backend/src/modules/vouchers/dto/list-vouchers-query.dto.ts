import { ApiPropertyOptional } from '@nestjs/swagger';
import { VoucherCategory } from '@prisma/client';
import { IsEnum, IsOptional } from 'class-validator';

export class ListVouchersQueryDto {
  @ApiPropertyOptional({ enum: VoucherCategory })
  @IsOptional()
  @IsEnum(VoucherCategory, {
    message: 'category phải thuộc F_AND_B | NUTRITION_MART | APPAREL',
  })
  category?: VoucherCategory;
}
