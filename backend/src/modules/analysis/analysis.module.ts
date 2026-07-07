import { Module } from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import { AnalysisController } from './analysis.controller';
import { AnalysisService } from './analysis.service';
import { AI_PROVIDER } from './ai/ai-provider.interface';
import { AnthropicAiProvider } from './ai/anthropic.provider';
import { MockAiProvider } from './ai/mock.provider';
import { SessionsModule } from '../sessions/sessions.module';

@Module({
  imports: [SessionsModule],
  controllers: [AnalysisController],
  providers: [
    AnalysisService,
    MockAiProvider,
    AnthropicAiProvider,
    {
      provide: AI_PROVIDER,
      inject: [ConfigService, MockAiProvider, AnthropicAiProvider],
      useFactory: (
        config: ConfigService,
        mock: MockAiProvider,
        anthropic: AnthropicAiProvider,
      ) => {
        const key = config.get<string>('anthropic.apiKey');
        return key && key.trim().length > 0 ? anthropic : mock;
      },
    },
  ],
  exports: [AnalysisService],
})
export class AnalysisModule {}
