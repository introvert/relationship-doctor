import {
  Body,
  Controller,
  Get,
  HttpCode,
  Param,
  Patch,
  Post,
} from '@nestjs/common';
import { CurrentUser } from '../../common/decorators/current-user.decorator';
import { UsersService } from './users.service';
import { DeleteDataDto, UpdateMeDto, UpdateSettingsDto } from './dto/users.dto';

@Controller()
export class UsersController {
  constructor(private readonly users: UsersService) {}

  @Get('me')
  getMe(@CurrentUser('userId') userId: string) {
    return this.users.getMe(userId);
  }

  @Patch('me')
  updateMe(@CurrentUser('userId') userId: string, @Body() dto: UpdateMeDto) {
    return this.users.updateMe(userId, dto);
  }

  @Get('me/settings')
  getSettings(@CurrentUser('userId') userId: string) {
    return this.users.getSettings(userId);
  }

  @Patch('me/settings')
  updateSettings(@CurrentUser('userId') userId: string, @Body() dto: UpdateSettingsDto) {
    return this.users.updateSettings(userId, dto);
  }

  @Post('me/export')
  @HttpCode(202)
  requestExport(@CurrentUser('userId') userId: string) {
    return this.users.requestExport(userId);
  }

  @Post('me/delete-data')
  @HttpCode(200)
  deleteData(@CurrentUser('userId') userId: string, @Body() dto: DeleteDataDto) {
    return this.users.deleteData(userId, dto);
  }

  @Get('data-jobs/:job_id')
  getDataJob(@CurrentUser('userId') userId: string, @Param('job_id') jobId: string) {
    return this.users.getDataJob(userId, jobId);
  }
}
