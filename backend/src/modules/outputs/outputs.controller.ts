import { Body, Controller, Get, HttpCode, Param, Post } from '@nestjs/common';
import { CurrentUser } from '../../common/decorators/current-user.decorator';
import { OutputsService } from './outputs.service';
import { FeedbackDto, SelectedDto } from './dto/outputs.dto';

@Controller('outputs')
export class OutputsController {
  constructor(private readonly outputs: OutputsService) {}

  @Get(':id')
  get(@CurrentUser('userId') userId: string, @Param('id') id: string) {
    return this.outputs.get(userId, id);
  }

  @Get(':id/explanation')
  explanation(@CurrentUser('userId') userId: string, @Param('id') id: string) {
    return this.outputs.explanation(userId, id);
  }

  @Post(':id/copied')
  @HttpCode(200)
  copied(@CurrentUser('userId') userId: string, @Param('id') id: string) {
    return this.outputs.markCopied(userId, id);
  }

  @Post(':id/selected')
  @HttpCode(200)
  selected(
    @CurrentUser('userId') userId: string,
    @Param('id') id: string,
    @Body() dto: SelectedDto,
  ) {
    return this.outputs.markSelected(userId, id, dto);
  }

  @Post(':id/feedback')
  @HttpCode(201)
  feedback(
    @CurrentUser('userId') userId: string,
    @Param('id') id: string,
    @Body() dto: FeedbackDto,
  ) {
    return this.outputs.feedback(userId, id, dto);
  }
}
