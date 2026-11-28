import { Test, TestingModule } from '@nestjs/testing';
import { HealthController } from './health.controller';
import { TerminusModule } from '@nestjs/terminus';

describe('HealthController', () => {
  let controller: HealthController;

  beforeEach(async () => {
    const module: TestingModule = await Test.createTestingModule({
      imports: [TerminusModule],
      controllers: [HealthController],
    }).compile();

    controller = module.get<HealthController>(HealthController);
  });

  it('should be defined', () => {
    expect(controller).toBeDefined();
  });

  it('ping should return status ok', () => {
    const result = controller.ping() as any;
    expect(result.status).toBe('ok');
    expect(result.app).toBe('Apotek Arrahmanfarma API');
    expect(result.timestamp).toBeDefined();
  });
});
