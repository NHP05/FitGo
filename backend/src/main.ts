import { ValidationPipe } from '@nestjs/common';
import { NestFactory } from '@nestjs/core';
import { DocumentBuilder, SwaggerModule } from '@nestjs/swagger';
import { AppModule } from './app.module';
import { HttpExceptionFilter } from './common/filters/http-exception.filter';

async function bootstrap(): Promise<void> {
  const app = await NestFactory.create(AppModule);

  const corsOriginsRaw =
    process.env.CORS_ORIGINS ??
    'http://localhost:3000,http://localhost:3001,http://127.0.0.1:3000,http://127.0.0.1:3001';
  const corsOrigins = corsOriginsRaw
    .split(',')
    .map((origin) => origin.trim())
    .filter(Boolean);

  app.enableCors({
    origin: corsOrigins,
    credentials: true,
    methods: ['GET', 'POST', 'PUT', 'PATCH', 'DELETE', 'OPTIONS'],
  });

  app.setGlobalPrefix('api/v1');

  app.useGlobalPipes(
    new ValidationPipe({
      whitelist: true,
      transform: true,
      forbidNonWhitelisted: true,
    }),
  );
  app.useGlobalFilters(new HttpExceptionFilter());

  const swaggerConfig = new DocumentBuilder()
    .setTitle('FitGo API')
    .setDescription(
      'FitGo — “Tập có kỷ luật – Nhận quà mỗi ngày” | RESTful API cho Mobile App, Edge AI Telemetry và B2B Partner Portal.',
    )
    .setVersion('2.0.0')
    .addBearerAuth(
      { type: 'http', scheme: 'bearer', bearerFormat: 'JWT' },
      'bearer',
    )
    .addTag('auth', 'Đăng ký, đăng nhập JWT, hồ sơ cơ thể, quyền riêng tư & xóa dữ liệu')
    .addTag('b2b2c', 'Kích hoạt mã thành viên B2B2C từ phòng gym đối tác')
    .addTag('subscriptions', 'So sánh Free vs Premium, liên kết ngân hàng & hủy tự động gia hạn')
    .addTag('workouts', '12 bài tập 4 nhóm cơ, quản lý lượt AI Free, Edge AI telemetry & bảng xếp hạng')
    .addTag('nutrition', 'Dinh dưỡng cá nhân hóa Mifflin-St Jeor & nhật ký thực phẩm (Premium)')
    .addTag('wallet', 'Ví điểm thưởng FitPoints và sổ cái giao dịch bất biến')
    .addTag('vouchers', 'Reward Hub E-Voucher 3 nhóm đối tác & lịch sử QR')
    .addTag('portal', 'Cổng quản trị đối tác phòng gym B2B & đối soát E-Voucher')
    .addTag('health', 'Kiểm tra kết nối PostgreSQL & Redis (Graceful Fallback)')
    .addTag('demo', 'Tiện ích khôi phục dữ liệu mẫu trước buổi thuyết trình')
    .build();

  const document = SwaggerModule.createDocument(app, swaggerConfig);
  const swaggerCdnBase =
    'https://cdn.jsdelivr.net/npm/swagger-ui-dist@5.18.2';
  SwaggerModule.setup('api/docs', app, document, {
    customSiteTitle: 'FitGo API Docs',
    ...(process.env.VERCEL === '1'
      ? {
          customCssUrl: `${swaggerCdnBase}/swagger-ui.css`,
          customJs: [
            `${swaggerCdnBase}/swagger-ui-bundle.js`,
            `${swaggerCdnBase}/swagger-ui-standalone-preset.js`,
          ],
        }
      : {}),
    swaggerOptions: {
      persistAuthorization: true,
    },
  });

  const port = Number(process.env.PORT ?? 4000);
  await app.listen(port);
  console.log(`FitGo Backend running on http://localhost:${port}/api/v1`);
  console.log(`FitGo Swagger UI available at http://localhost:${port}/api/docs`);
}

void bootstrap();
