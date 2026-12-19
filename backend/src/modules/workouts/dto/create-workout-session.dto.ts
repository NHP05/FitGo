import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';
import { Type } from 'class-transformer';
import {
  ArrayMaxSize,
  ArrayMinSize,
  IsArray,
  IsBoolean,
  IsInt,
  IsNotEmpty,
  IsNumber,
  IsOptional,
  IsString,
  Max,
  MaxLength,
  Min,
  ValidateNested,
} from 'class-validator';

export class AiLogTelemetryDto {
  @ApiProperty({
    example: 'SQUAT',
    description:
      'Mã bài tập (12 bài thuộc 4 nhóm cơ: LEG, CHEST, SHOULDER, CORE)',
  })
  @IsString()
  @IsNotEmpty()
  @MaxLength(40)
  exerciseCode!: string;

  @ApiProperty({ example: 12, minimum: 0, maximum: 500 })
  @IsInt()
  @Min(0)
  @Max(500)
  repCount!: number;

  @ApiProperty({ example: 96.5, minimum: 0, maximum: 100 })
  @IsNumber({ allowNaN: false, allowInfinity: false })
  @Min(0)
  @Max(100)
  accuracyScore!: number;

  @ApiProperty({
    example: ['HIP_TOO_HIGH_REP_4'],
    type: [String],
    description:
      'Danh sách mã lỗi góc khớp (chỉ text telemetry, không chứa ảnh/video)',
  })
  @IsArray()
  @ArrayMaxSize(50)
  @IsString({ each: true })
  @MaxLength(120, { each: true })
  postureErrors!: string[];

  @ApiPropertyOptional({ example: 28, minimum: 1, maximum: 5000 })
  @IsOptional()
  @IsInt()
  @Min(1)
  @Max(5000)
  avgInferenceMs?: number;

  @ApiPropertyOptional({ example: 'flutter-web' })
  @IsOptional()
  @IsString()
  @MaxLength(40)
  clientPlatform?: string;
}

export class CreateWorkoutSessionDto {
  @ApiPropertyOptional({
    description:
      'ID phiên tập đã khởi tạo trước qua POST /api/v1/workouts/sessions/start (nếu có)',
  })
  @IsOptional()
  @IsString()
  @MaxLength(80)
  sessionId?: string;

  @ApiPropertyOptional({ example: 'Buổi tập Bodyweight Squat · AI Pose' })
  @IsOptional()
  @IsString()
  @MaxLength(150)
  title?: string;

  @ApiProperty({ example: 180, minimum: 1, maximum: 14400 })
  @IsInt()
  @Min(1)
  @Max(14400)
  durationSec!: number;

  @ApiPropertyOptional({ example: true })
  @IsOptional()
  @IsBoolean()
  isSamplePlan?: boolean;

  @ApiProperty({ type: [AiLogTelemetryDto] })
  @IsArray()
  @ArrayMinSize(1)
  @ArrayMaxSize(20)
  @ValidateNested({ each: true })
  @Type(() => AiLogTelemetryDto)
  aiLogs!: AiLogTelemetryDto[];
}
