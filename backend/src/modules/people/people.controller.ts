import {
  Body,
  Controller,
  Delete,
  Get,
  Param,
  Patch,
  Post,
} from '@nestjs/common';
import { CurrentUser } from '../../common/decorators/current-user.decorator';
import { PeopleService } from './people.service';
import { CreatePersonDto, UpdatePersonDto } from './dto/people.dto';

@Controller('people')
export class PeopleController {
  constructor(private readonly people: PeopleService) {}

  @Get()
  list(@CurrentUser('userId') userId: string) {
    return this.people.list(userId);
  }

  @Post()
  create(@CurrentUser('userId') userId: string, @Body() dto: CreatePersonDto) {
    return this.people.create(userId, dto);
  }

  @Get(':id')
  get(@CurrentUser('userId') userId: string, @Param('id') id: string) {
    return this.people.get(userId, id);
  }

  @Patch(':id')
  update(
    @CurrentUser('userId') userId: string,
    @Param('id') id: string,
    @Body() dto: UpdatePersonDto,
  ) {
    return this.people.update(userId, id, dto);
  }

  @Delete(':id')
  remove(@CurrentUser('userId') userId: string, @Param('id') id: string) {
    return this.people.remove(userId, id);
  }

  @Get(':id/memories')
  memories(@CurrentUser('userId') userId: string, @Param('id') id: string) {
    return this.people.memories(userId, id);
  }
}
