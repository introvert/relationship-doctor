import {
  Body,
  Controller,
  Delete,
  Get,
  HttpCode,
  Param,
  ParseFilePipeBuilder,
  Post,
  Query,
  UploadedFile,
  UseInterceptors,
} from '@nestjs/common';
import { FileInterceptor } from '@nestjs/platform-express';
import { memoryStorage } from 'multer';
import { CurrentUser } from '../../common/decorators/current-user.decorator';
import { SessionsService } from './sessions.service';
import { InputsService } from './inputs.service';
import {
  CreateSessionDto,
  ListSessionsDto,
  SetGoalDto,
} from './dto/sessions.dto';
import { CreateScreenshotInputDto, CreateTextInputDto } from './dto/inputs.dto';

@Controller('sessions')
export class SessionsController {
  constructor(
    private readonly sessions: SessionsService,
    private readonly inputs: InputsService,
  ) {}

  @Post()
  create(@CurrentUser('userId') userId: string, @Body() dto: CreateSessionDto) {
    return this.sessions.create(userId, dto);
  }

  @Get()
  list(@CurrentUser('userId') userId: string, @Query() query: ListSessionsDto) {
    return this.sessions.list(userId, query);
  }

  @Get(':id')
  get(@CurrentUser('userId') userId: string, @Param('id') id: string) {
    return this.sessions.get(userId, id);
  }

  @Delete(':id')
  remove(@CurrentUser('userId') userId: string, @Param('id') id: string) {
    return this.sessions.remove(userId, id);
  }

  @Post(':id/goal')
  @HttpCode(200)
  setGoal(
    @CurrentUser('userId') userId: string,
    @Param('id') id: string,
    @Body() dto: SetGoalDto,
  ) {
    return this.sessions.setGoal(userId, id, dto);
  }

  @Post(':id/complete')
  @HttpCode(200)
  complete(@CurrentUser('userId') userId: string, @Param('id') id: string) {
    return this.sessions.complete(userId, id);
  }

  @Post(':id/inputs/text')
  @HttpCode(201)
  addText(
    @CurrentUser('userId') userId: string,
    @Param('id') id: string,
    @Body() dto: CreateTextInputDto,
  ) {
    return this.inputs.addText(userId, id, dto);
  }

  @Post(':id/inputs/screenshot')
  @HttpCode(201)
  @UseInterceptors(
    FileInterceptor('file', {
      storage: memoryStorage(),
      limits: { fileSize: 15 * 1024 * 1024 },
    }),
  )
  addScreenshot(
    @CurrentUser('userId') userId: string,
    @Param('id') id: string,
    @Body() dto: CreateScreenshotInputDto,
    @UploadedFile(
      new ParseFilePipeBuilder()
        .addFileTypeValidator({ fileType: /(png|jpe?g|webp|gif)$/i })
        .build({ fileIsRequired: true }),
    )
    file: Express.Multer.File,
  ) {
    return this.inputs.addScreenshot(userId, id, file, dto);
  }
}
