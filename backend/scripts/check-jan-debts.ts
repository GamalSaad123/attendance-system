import { PrismaClient } from '@prisma/client';

const prisma = new PrismaClient();

async function main() {
    const debts = await prisma.employeeDebtLedger.findMany({
        where: {
            reason: { contains: 'الفترة 1/2026' }
        },
        include: {
            employee: { select: { firstName: true, lastName: true } }
        }
    });

    console.log('--- January 2026 Debts ---');
    if (debts.length === 0) {
        console.log('No debts found for January 2026.');
    } else {
        debts.forEach(d => {
            console.log(`Employee: ${d.employee.firstName} ${d.employee.lastName}, Amount: ${d.originalAmount}, Balance: ${d.remainingBalance}, Type: ${d.sourceType}`);
        });
    }
}

main()
    .catch(e => console.error(e))
    .finally(async () => await prisma.$disconnect());
