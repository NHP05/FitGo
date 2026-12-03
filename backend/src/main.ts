import { ValidationPipe } from '@nestjs/common';
import { NestFactory } from '@nestjs/core';
import { DocumentBuilder, SwaggerModule } from '@nestjs/swagger';
import { AppModule } from './app.module';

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

  const swaggerConfig = new DocumentBuilder()
    .setTitle('FitGo API')
    .setDescription(
      'FitGo — “Tập có kỷ luật – Nhận quà mỗi ngày” | RESTful API cho Mobile App và B2B Partner Portal.',
    )
    .setVersion('1.0.0')
    .addTag('health', 'Kiểm tra trạng thái API, PostgreSQL và Redis (Graceful)')
    .build();

  const document = SwaggerModule.createDocument(app, swaggerConfig);
  SwaggerModule.setup('api/docs', app, document, {
    customSiteTitle: 'FitGo API Docs',
  });

  const port = Number(process.env.PORT ?? 4000);
  await app.listen(port);
  console.log(`FitGo Backend running on http://localhost:${port}/api/v1`);
  console.log(`FitGo Swagger UI available at http://localhost:${port}/api/docs`);
}

void bootstrap();
