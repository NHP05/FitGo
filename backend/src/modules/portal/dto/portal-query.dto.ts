import { ApiPropertyOptional } from '@nestjs/swagger';
import { MembershipCodeStatus, VoucherCategory } from '@prisma/client';
import { IsEnum, IsOptional } from 'class-validator';

export class ListPortalCodesQueryDto {
  @ApiPropertyOptional({ enum: MembershipCodeStatus })
  @IsOptional()
  @IsEnum(MembershipCodeStatus, {
    message: 'status phải thuộc AVAILABLE | ACTIVATED | EXPIRED | REVOKED',
  })
  status?: MembershipCodeStatus;
}

export class ListPortalRedemptionsQueryDto {
  @ApiPropertyOptional({ enum: VoucherCategory })
  @IsOptional()
  @IsEnum(VoucherCategory, {
    message: 'category phải thuộc F_AND_B | NUTRITION_MART | APPAREL',
  })
  category?: VoucherCategory;
}
