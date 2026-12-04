import { PrismaClient } from '@prisma/client';
import { seedFitGoDatabase } from '../src/prisma/seed-data';

const prisma = new PrismaClient();

async function main(): Promise<void> {
  const summary = await seedFitGoDatabase(prisma, { resetDemoState: false });
  console.log(
    `FitGo seed completed: gyms=${summary.gymsCount}, users=${summary.usersCount}, codes=${summary.codesCount}, exercises=${summary.exercisesCount}, vouchers=${summary.vouchersCount}`,
  );
}

main()
  .catch((error: unknown) => {
    console.error('Seed failed:', error);
    process.exit(1);
  })
  .finally(async () => {
    await prisma.$disconnect();
  });
