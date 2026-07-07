import { Body, Controller, Get, HttpCode, Param, Post } from '@nestjs/common';
import { CurrentUser } from '../../common/decorators/current-user.decorator';
import { OutcomesService } from './outcomes.service';
import { UpsertOutcomeDto } from './dto/outcomes.dto';

@Controller('sessions')
export class OutcomesController {
  constructor(private readonly outcomes: OutcomesService) {}

  @Post(':id/outcome')
  @HttpCode(200)
  upsert(
    @CurrentUser('userId') userId: string,
    @Param('id') id: string,
    @Body() dto: UpsertOutcomeDto,
  ) {
    return this.outcomes.upsert(userId, id, dto);
  }

  @Get(':id/outcome')
  get(@CurrentUser('userId') userId: string, @Param('id') id: string) {
    return this.outcomes.get(userId, id);
  }
}
