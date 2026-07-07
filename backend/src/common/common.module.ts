import { Global, Module } from '@nestjs/common';
import { AuditService } from './services/audit.service';
import { UsageService } from './services/usage.service';

@Global()
@Module({
  providers: [AuditService, UsageService],
  exports: [AuditService, UsageService],
})
export class CommonModule {}
