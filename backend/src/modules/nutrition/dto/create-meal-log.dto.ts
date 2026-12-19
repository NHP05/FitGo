import { ApiProperty } from '@nestjs/swagger';
import { IsInt, IsNotEmpty, IsString, Max, MaxLength, Min } from 'class-validator';

export class CreateMealLogDto {
  @ApiProperty({
    description: 'ID thực phẩm từ GET /api/v1/nutrition/foods',
  })
  @IsString()
  @IsNotEmpty()
  @MaxLength(80)
  foodItemId!: string;

  @ApiProperty({
    example: 200,
    minimum: 1,
    maximum: 5000,
    description: 'Khối lượng thực phẩm (gram)',
  })
  @IsInt()
  @Min(1, { message: 'Khối lượng thực phẩm phải lớn hơn 0 gram' })
  @Max(5000, { message: 'Khối lượng tối đa mỗi lần ghi nhận là 5000 gram' })
  grams!: number;
}
