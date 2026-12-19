import { Module } from '@nestjs/common';
import { ConfigModule } from '@nestjs/config';
import { HealthModule } from './health/health.module';
import { AuthModule } from './modules/auth/auth.module';
import { B2b2cModule } from './modules/b2b2c/b2b2c.module';
import { DemoModule } from './modules/demo/demo.module';
import { NutritionModule } from './modules/nutrition/nutrition.module';
import { PortalModule } from './modules/portal/portal.module';
import { SubscriptionsModule } from './modules/subscriptions/subscriptions.module';
import { VouchersModule } from './modules/vouchers/vouchers.module';
import { WalletModule } from './modules/wallet/wallet.module';
import { WorkoutsModule } from './modules/workouts/workouts.module';
import { PrismaModule } from './prisma/prisma.module';
import { RedisModule } from './redis/redis.module';

@Module({
  imports: [
    ConfigModule.forRoot({ isGlobal: true }),
    PrismaModule,
    RedisModule,
    HealthModule,
    AuthModule,
    B2b2cModule,
    SubscriptionsModule,
    WorkoutsModule,
    NutritionModule,
    WalletModule,
    VouchersModule,
    PortalModule,
    DemoModule,
  ],
})
export class AppModule {}
