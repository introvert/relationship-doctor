import {
  Body,
  Controller,
  Delete,
  Get,
  HttpCode,
  Param,
  Patch,
  Post,
} from '@nestjs/common';
import { CurrentUser } from '../../common/decorators/current-user.decorator';
import { MemoryService } from './memory.service';
import { ApproveSuggestionDto, UpdateMemoryDto } from './dto/memory.dto';

@Controller()
export class MemoryController {
  constructor(private readonly memory: MemoryService) {}

  @Get('memories')
  list(@CurrentUser('userId') userId: string) {
    return this.memory.list(userId);
  }

  @Get('memories/:id')
  get(@CurrentUser('userId') userId: string, @Param('id') id: string) {
    return this.memory.get(userId, id);
  }

  @Get('memories/:id/usage')
  usage(@CurrentUser('userId') userId: string, @Param('id') id: string) {
    return this.memory.usage(userId, id);
  }

  @Patch('memories/:id')
  update(
    @CurrentUser('userId') userId: string,
    @Param('id') id: string,
    @Body() dto: UpdateMemoryDto,
  ) {
    return this.memory.update(userId, id, dto);
  }

  @Delete('memories/:id')
  remove(@CurrentUser('userId') userId: string, @Param('id') id: string) {
    return this.memory.remove(userId, id);
  }

  @Post('memory-suggestions/:id/approve')
  @HttpCode(201)
  approve(
    @CurrentUser('userId') userId: string,
    @Param('id') id: string,
    @Body() dto: ApproveSuggestionDto,
  ) {
    return this.memory.approveSuggestion(userId, id, dto);
  }

  @Post('memory-suggestions/:id/reject')
  @HttpCode(200)
  reject(@CurrentUser('userId') userId: string, @Param('id') id: string) {
    return this.memory.rejectSuggestion(userId, id);
  }
}
