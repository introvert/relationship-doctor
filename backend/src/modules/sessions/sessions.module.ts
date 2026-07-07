import { Module } from '@nestjs/common';
import { SessionsController } from './sessions.controller';
import { SessionsService } from './sessions.service';
import { InputsService } from './inputs.service';

@Module({
  controllers: [SessionsController],
  providers: [SessionsService, InputsService],
  exports: [SessionsService, InputsService],
})
export class SessionsModule {}
