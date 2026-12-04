import { ApiProperty } from '@nestjs/swagger';
import { B2cPlanCode, PaymentProvider } from '@prisma/client';
import { IsEnum } from 'class-validator';

export class CheckoutMockDto {
  @ApiProperty({ enum: B2cPlanCode, example: B2cPlanCode.MONTHLY_79K })
  @IsEnum(B2cPlanCode)
  planCode!: B2cPlanCode;

  @ApiProperty({ enum: PaymentProvider, example: PaymentProvider.MOMO })
  @IsEnum(PaymentProvider)
  paymentProvider!: PaymentProvider;
}
