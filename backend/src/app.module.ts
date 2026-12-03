import { Module } from '@nestjs/common';
import { ConfigModule } from '@nestjs/config';
import { HealthModule } from './health/health.module';
import { AuthModule } from './modules/auth/auth.module';
import { B2b2cModule } from './modules/b2b2c/b2b2c.module';
import { WorkoutsModule } from './modules/workouts/workouts.module';
import { WalletModule } from './modules/wallet/wallet.module';
import { VouchersModule } from './modules/vouchers/vouchers.module';

@Module({
  imports: [
    ConfigModule.forRoot({ isGlobal: true }),
    HealthModule,
    AuthModule,
    B2b2cModule,
    WorkoutsModule,
    WalletModule,
    VouchersModule,
  ],
})
export class AppModule {}
