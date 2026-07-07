import { Body, Controller, HttpCode, Param, Post } from '@nestjs/common';
import { CurrentUser } from '../../common/decorators/current-user.decorator';
import { AnalysisService } from './analysis.service';
import { AdjustDto, AnalyzeDto } from './dto/analysis.dto';

@Controller('sessions')
export class AnalysisController {
  constructor(private readonly analysis: AnalysisService) {}

  @Post(':id/analyze')
  @HttpCode(200)
  analyze(
    @CurrentUser('userId') userId: string,
    @Param('id') id: string,
    @Body() dto: AnalyzeDto,
  ) {
    return this.analysis.analyze(userId, id, dto);
  }

  @Post(':id/adjust')
  @HttpCode(200)
  adjust(
    @CurrentUser('userId') userId: string,
    @Param('id') id: string,
    @Body() dto: AdjustDto,
  ) {
    return this.analysis.adjust(userId, id, dto);
  }
}
