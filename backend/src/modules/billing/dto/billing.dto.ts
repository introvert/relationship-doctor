import { IsIn, IsOptional } from 'class-validator';
import { Plan } from '@prisma/client';

export class CheckoutDto {
  @IsOptional()
  @IsIn(['plus', 'pro', 'team'])
  plan?: Exclude<Plan, 'free'>;
}
