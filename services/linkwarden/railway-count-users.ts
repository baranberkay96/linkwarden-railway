// Prints the number of Linkwarden users (used by railway-start).
import { prisma } from "@linkwarden/prisma";

prisma.user
  .count()
  .then((n: number) => {
    console.log(`USERS=${n}`);
    return prisma.$disconnect();
  })
  .catch((err: unknown) => {
    console.error(String(err).slice(0, 300));
    process.exit(1);
  });
