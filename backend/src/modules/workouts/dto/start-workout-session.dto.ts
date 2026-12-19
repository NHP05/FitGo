import { ApiPropertyOptional } from '@nestjs/swagger';
import { IsOptional, IsString, MaxLength } from 'class-validator';

export class StartWorkoutSessionDto {
  @ApiPropertyOptional({
    example: 'SQUAT',
    description:
      'Mã bài tập bắt đầu (SQUAT, LUNGE, GLUTE_BRIDGE, PUSHUP, INCLINE_PUSHUP, WIDE_PUSHUP, PIKE_PUSHUP, SHOULDER_TAP, ARM_CIRCLES, PLANK, CRUNCH, LEG_RAISE)',
  })
  @IsOptional()
  @IsString()
  @MaxLength(40)
  exerciseCode?: string;

  @ApiPropertyOptional({
    example: 'Buổi tập Bodyweight Squat · AI Pose',
  })
  @IsOptional()
  @IsString()
  @MaxLength(150)
  title?: string;
}
