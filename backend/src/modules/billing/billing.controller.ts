import { Body, Controller, Get, HttpCode, Post } from '@nestjs/common';
import { Plan } from '@prisma/client';
import { CurrentUser } from '../../common/decorators/current-user.decorator';
import { BillingService } from './billing.service';
import { CheckoutDto } from './dto/billing.dto';

@Controller()
export class BillingController {
  constructor(private readonly billing: BillingService) {}

  @Get('entitlements')
  entitlements(@CurrentUser('userId') userId: string) {
    return this.billing.getEntitlements(userId);
  }

  @Get('billing/plan')
  plan(@CurrentUser('userId') userId: string) {
    return this.billing.getPlan(userId);
  }

  @Post('billing/checkout')
  @HttpCode(200)
  checkout(@CurrentUser('userId') userId: string, @Body() dto: CheckoutDto) {
    return this.billing.checkout(userId, (dto.plan ?? 'plus') as Plan);
  }

  @Post('billing/portal')
  @HttpCode(200)
  portal(@CurrentUser('userId') userId: string) {
    return this.billing.portal(userId);
  }
}
