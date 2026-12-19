import { ApiProperty } from '@nestjs/swagger';
import {
  Equals,
  IsBoolean,
  IsIn,
  IsString,
  Matches,
  MaxLength,
  MinLength,
} from 'class-validator';
import { SUPPORTED_BANKS } from '../../../common/constants/fitgo.constants';

export class BankSubscribeDto {
  @ApiProperty({
    enum: SUPPORTED_BANKS,
    example: 'Vietcombank',
    description: 'Ngân hàng hỗ trợ liên kết thanh toán tự động',
  })
  @IsString()
  @IsIn(SUPPORTED_BANKS, {
    message:
      'Ngân hàng không được hỗ trợ (chỉ chấp nhận Vietcombank, Techcombank, MB Bank, BIDV)',
  })
  bankName!: string;

  @ApiProperty({
    example: '0123456789',
    description:
      'Số tài khoản hoặc số thẻ (tối thiểu 6 chữ số; hệ thống chỉ lưu 4 số cuối để hiển thị)',
  })
  @IsString()
  @MinLength(6, { message: 'Số tài khoản/thẻ phải có ít nhất 6 chữ số' })
  @MaxLength(24, { message: 'Số tài khoản/thẻ không hợp lệ' })
  @Matches(/^\d[\d\s-]{5,23}$/, {
    message: 'Số tài khoản/thẻ phải chứa ít nhất 6 chữ số hợp lệ',
  })
  accountNumber!: string;

  @ApiProperty({
    example: true,
    description: 'Xác nhận đồng ý thanh toán định kỳ 79.000đ/tháng',
  })
  @IsBoolean()
  @Equals(true, {
    message: 'Bạn cần đồng ý điều khoản gia hạn tự động trước khi xác nhận',
  })
  autoRenewConsent!: boolean;
}
