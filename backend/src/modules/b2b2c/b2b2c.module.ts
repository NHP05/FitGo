import { Module } from '@nestjs/common';
import { WalletModule } from '../wallet/wallet.module';
import { B2b2cController } from './b2b2c.controller';
import { B2b2cService } from './b2b2c.service';

@Module({
  imports: [WalletModule],
  controllers: [B2b2cController],
  providers: [B2b2cService],
  exports: [B2b2cService],
})
export class B2b2cModule {}
