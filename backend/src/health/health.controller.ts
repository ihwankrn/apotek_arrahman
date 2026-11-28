import { Controller, Get } from '@nestjs/common';
import { HealthCheck, HealthCheckService, MemoryHealthIndicator } from '@nestjs/terminus';

@Controller('health')
export class HealthController {
  constructor(
    private health: HealthCheckService,
    private memory: MemoryHealthIndicator,
  ) {}

  @Get()
  @HealthCheck()
  check() {
    return this.health.check([
      // Memory check: heap usage < 300MB
      () => this.memory.checkHeap('memory_heap', 300 * 1024 * 1024),
      // RSS memory < 300MB
      () => this.memory.checkRSS('memory_rss', 300 * 1024 * 1024),
    ]);
  }

  @Get('ping')
  ping(): object {
    return {
      status: 'ok',
      app: 'Apotek Arrahmanfarma API',
      timestamp: new Date().toISOString(),
      uptime: process.uptime(),
    };
  }
}
