import { Module } from '@nestjs/common';
import { ConfigModule } from '@nestjs/config';
import { APP_GUARD } from '@nestjs/core';
import { ThrottlerGuard, ThrottlerModule } from '@nestjs/throttler';
import configuration from './config/configuration';
import { PrismaModule } from './prisma/prisma.module';
import { CommonModule } from './common/common.module';
import { AuthModule } from './modules/auth/auth.module';
import { UsersModule } from './modules/users/users.module';
import { PeopleModule } from './modules/people/people.module';
import { SessionsModule } from './modules/sessions/sessions.module';
import { AnalysisModule } from './modules/analysis/analysis.module';
import { OutputsModule } from './modules/outputs/outputs.module';
import { OutcomesModule } from './modules/outcomes/outcomes.module';
import { MemoryModule } from './modules/memory/memory.module';
import { BillingModule } from './modules/billing/billing.module';
import { HealthModule } from './modules/health/health.module';

@Module({
  imports: [
    ConfigModule.forRoot({
      isGlobal: true,
      load: [configuration],
      envFilePath: '.env',
    }),
    ThrottlerModule.forRoot([
      { name: 'default', ttl: 60_000, limit: 120 },
    ]),
    PrismaModule,
    CommonModule,
    AuthModule,
    UsersModule,
    PeopleModule,
    SessionsModule,
    AnalysisModule,
    OutputsModule,
    OutcomesModule,
    MemoryModule,
    BillingModule,
    HealthModule,
  ],
  providers: [
    {
      provide: APP_GUARD,
      useClass: ThrottlerGuard,
    },
  ],
})
export class AppModule {}
