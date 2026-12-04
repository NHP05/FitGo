import { ApiProperty } from '@nestjs/swagger';
import { IsNotEmpty, IsString, Matches, MaxLength } from 'class-validator';

export class ActivateCodeDto {
  @ApiProperty({
    example: 'FITGOGYM26',
    description: 'Mã kích hoạt gói tài trợ B2B2C từ phòng gym đối tác',
  })
  @IsString()
  @IsNotEmpty({ message: 'Vui lòng nhập mã kích hoạt' })
  @Matches(/\S/, { message: 'Vui lòng nhập mã kích hoạt' })
  @MaxLength(40)
  code!: string;
}
