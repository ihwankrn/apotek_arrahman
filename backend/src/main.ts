import { NestFactory } from '@nestjs/core';
import { ValidationPipe } from '@nestjs/common';
import { AppModule } from './app.module';
import { createCorsOptions } from './cors.config';

async function bootstrap() {
  const app = await NestFactory.create(AppModule);

  // Global prefix
  const apiPrefix = process.env.API_PREFIX || 'api/v1';
  app.setGlobalPrefix(apiPrefix);

  // Global validation pipe
  app.useGlobalPipes(
    new ValidationPipe({
      whitelist: true,
      forbidNonWhitelisted: true,
      transform: true,
    }),
  );

  // CORS
  app.enableCors(createCorsOptions(process.env.CORS_ORIGINS, process.env.NODE_ENV));

  const port = parseInt(process.env.PORT || '3000', 10);
  await app.listen(port);

  console.log(`\n🏥 Apotek Arrahmanfarma Backend`);
  console.log(`🚀 Server running on: http://localhost:${port}`);
  console.log(`📋 Health check: http://localhost:${port}/${apiPrefix}/health`);
  console.log(`📌 Environment: ${process.env.NODE_ENV || 'development'}\n`);
}

bootstrap();
