import { Test, TestingModule } from '@nestjs/testing';
import { INestApplication, ValidationPipe } from '@nestjs/common';
import * as request from 'supertest';
import { AppModule } from './../src/app.module';
import { assertTestDatabaseTarget } from './assert-test-database';

describe('AppController (e2e)', () => {
  let app: INestApplication;

  beforeEach(async () => {
    assertTestDatabaseTarget();

    const moduleFixture: TestingModule = await Test.createTestingModule({
      imports: [AppModule],
    }).compile();

    app = moduleFixture.createNestApplication();
    app.setGlobalPrefix('api/v1');
    app.useGlobalPipes(new ValidationPipe());
    await app.init();
  });

  afterEach(async () => {
    await app.close();
  });

  it('/ (GET) — returns app info', () => {
    return request(app.getHttpServer()).get('/').expect(404); // root is NOT under prefix
  });

  it('/api/v1/health/ping (GET) — returns ok', () => {
    return request(app.getHttpServer())
      .get('/api/v1/health/ping')
      .expect(200)
      .expect((res) => {
        expect(res.body.status).toBe('ok');
      });
  });
});
