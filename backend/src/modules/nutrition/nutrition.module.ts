import { Module } from '@nestjs/common';
import { PremiumGuard } from '../../common/guards/premium.guard';
import { NutritionController } from './nutrition.controller';
import { NutritionService } from './nutrition.service';

@Module({
  controllers: [NutritionController],
  providers: [NutritionService, PremiumGuard],
  exports: [NutritionService],
})
export class NutritionModule {}
