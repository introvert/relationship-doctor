import { PrismaClient } from '@prisma/client';

const prisma = new PrismaClient();

async function main(): Promise<void> {
  const email = 'demo@mend.test';

  const user = await prisma.user.upsert({
    where: { email },
    update: {},
    create: {
      email,
      displayName: 'Demo User',
      emailVerifiedAt: new Date(),
    },
  });

  await prisma.userSettings.upsert({
    where: { userId: user.id },
    update: {},
    create: {
      userId: user.id,
      defaultMemoryMode: 'ask_each_time',
      sensitiveMemoryDefault: 'use_once_only',
    },
  });

  // Seed person "Alex" (romantic_partner). Idempotent-ish: only create once.
  const existingAlex = await prisma.person.findFirst({
    where: { userId: user.id, displayName: 'Alex' },
  });
  const alex =
    existingAlex ??
    (await prisma.person.create({
      data: {
        userId: user.id,
        displayName: 'Alex',
        relationshipCategory: 'romantic_partner',
        relationshipSubtype: 'long-term partner',
        pronouns: 'they/them',
        defaultMemoryMode: 'save_to_person',
      },
    }));

  const existingSub = await prisma.subscription.findFirst({ where: { userId: user.id } });
  if (!existingSub) {
    await prisma.subscription.create({
      data: { userId: user.id, provider: 'manual', plan: 'free', status: 'active' },
    });
  }

  await prisma.promptVersion.upsert({
    where: { name_version: { name: 'analyze', version: '1' } },
    update: {},
    create: {
      name: 'analyze',
      version: '1',
      purpose: 'analyze_session',
      modelName: process.env.ANTHROPIC_MODEL ?? 'claude-opus-4-8',
      isActive: true,
      template:
        'System contract: return strict JSON matching the Mend AI Output Contract (requires_goal_selection, stakes_level, user_is_trying_to_say, they_may_hear, risk_summary, recommended_next_move, next_move_confidence, should_not_send, do_not_send_reason, best_reply, pushback_reply, variants[], memory_suggestion{}).',
    },
  });

  // eslint-disable-next-line no-console
  console.log('Seed complete:', { userId: user.id, email, personId: alex.id });
}

main()
  .catch((e) => {
    // eslint-disable-next-line no-console
    console.error(e);
    process.exit(1);
  })
  .finally(() => {
    void prisma.$disconnect();
  });
