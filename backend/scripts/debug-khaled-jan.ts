
import { NestFactory } from '@nestjs/core';
import { AppModule } from '../src/app.module';
import { PayrollCalculationService } from '../src/modules/payroll-calculation/payroll-calculation.service';
import { PrismaService } from '../src/modules/prisma/prisma.service';

async function debugKhaled() {
    const app = await NestFactory.createApplicationContext(AppModule);
    const calculationService = app.get(PayrollCalculationService);
    const prisma = app.get(PrismaService);

    const employeeId = '2c11f491-2783-4c36-b3eb-65b952535aa1';
    const companyId = '632db727-0dcc-4d41-b5c2-f785582cd188';

    // Jan Period info
    const year = 2026;
    const month = 1;
    const startDate = new Date(2025, 11, 25);
    const endDate = new Date(2026, 0, 25);

    console.log(`\n🚀 DEBUGGING KHALED JAN (${year}-${month})`);

    const result = await calculationService.calculateForEmployee(
        employeeId,
        companyId,
        startDate,
        endDate,
        year,
        month
    );

    console.log('\n--- PAYSLIP LINES ---');
    result.payslipLines.forEach(line => {
        console.log(`${line.sign} | ${line.code.padEnd(15)} | ${line.name.padEnd(25)} | ${line.amount}`);
    });

    console.log('\n--- TOTALS ---');
    console.log(`Earnings:    ${result.earnings}`);
    console.log(`Deductions:  ${result.deductions}`);
    console.log(`GOSI:        ${result.gosiEmployee}`);
    console.log(`Net:         ${result.netSalary}`);

    await app.close();
}

debugKhaled().catch(console.error);
