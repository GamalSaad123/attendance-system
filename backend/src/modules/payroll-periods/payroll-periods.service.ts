// @ts-nocheck
import { Injectable, ConflictException, NotFoundException } from '@nestjs/common';
import { PrismaService } from '../../common/prisma/prisma.service';
import { CreatePayrollPeriodDto } from './dto/create-payroll-period.dto';

@Injectable()
export class PayrollPeriodsService {
    constructor(private prisma: PrismaService) { }

    async create(dto: CreatePayrollPeriodDto, companyId: string) {
        // Check for overlapping periods in the same company
        const periodStart = new Date(dto.startDate);
        const periodEnd = new Date(dto.endDate);

        const overlapping = await this.prisma.payrollPeriod.findFirst({
            where: {
                companyId,
                OR: [
                    {
                        startDate: { lte: periodEnd },
                        endDate: { gte: periodStart }
                    }
                ]
            }
        });

        if (overlapping) {
            throw new ConflictException(`توجد فترة رواتب متداخلة مع التواريخ المحددة (من ${overlapping.startDate.toLocaleDateString()} إلى ${overlapping.endDate.toLocaleDateString()})`);
        }

        return this.prisma.payrollPeriod.create({
            data: {
                companyId,
                month: dto.month,
                year: dto.year,
                startDate: periodStart,
                endDate: periodEnd,
                frequency: dto.frequency as any,
                status: 'DRAFT',
            }
        });
    }

    /**
     * ✅ NEW: إنشاء الفترة التالية تلقائياً بناءً على يوم الإقفال من الإعدادات
     */
    async createNext(companyId: string) {
        // جلب إعدادات الرواتب
        const settings = await this.prisma.payrollSettings.findUnique({
            where: { companyId },
            select: { payrollClosingDay: true },
        });

        const closingDay = settings?.payrollClosingDay || 25;

        // جلب آخر فترة
        const lastPeriod = await this.prisma.payrollPeriod.findFirst({
            where: { companyId },
            orderBy: [{ year: 'desc' }, { month: 'desc' }],
        });

        // حساب الشهر والسنة التاليين
        let nextMonth: number;
        let nextYear: number;

        if (lastPeriod) {
            nextMonth = lastPeriod.month === 12 ? 1 : lastPeriod.month + 1;
            nextYear = lastPeriod.month === 12 ? lastPeriod.year + 1 : lastPeriod.year;
        } else {
            const now = new Date();
            nextMonth = now.getMonth() + 1;
            nextYear = now.getFullYear();
        }

        // حساب التواريخ بناءً على يوم الإقفال
        let startDate: Date;
        let endDate: Date;

        // ✅ FIX: حساب آخر يوم في الشهر السابق والحالي لتجنب التجاوز
        const prevMonth = nextMonth === 1 ? 12 : nextMonth - 1;
        const prevMonthYear = nextMonth === 1 ? nextYear - 1 : nextYear;
        const daysInPrevMonth = new Date(prevMonthYear, prevMonth, 0).getDate();
        const daysInCurrentMonth = new Date(nextYear, nextMonth, 0).getDate();

        // حساب تاريخ البداية
        if (closingDay >= daysInPrevMonth) {
            // closingDay يساوي أو يتجاوز آخر يوم في الشهر السابق
            startDate = new Date(nextYear, nextMonth - 1, 1);
        } else {
            if (nextMonth === 1) {
                startDate = new Date(nextYear - 1, 11, closingDay + 1);
            } else {
                startDate = new Date(nextYear, nextMonth - 2, closingDay + 1);
            }
        }

        // حساب تاريخ النهاية مع معالجة الشهور القصيرة
        const effectiveClosingDay = Math.min(closingDay, daysInCurrentMonth);
        endDate = new Date(nextYear, nextMonth - 1, effectiveClosingDay);

        // التحقق من عدم التداخل
        const overlapping = await this.prisma.payrollPeriod.findFirst({
            where: {
                companyId,
                month: nextMonth,
                year: nextYear,
            }
        });

        if (overlapping) {
            throw new ConflictException(`الفترة ${nextMonth}/${nextYear} موجودة بالفعل`);
        }

        return this.prisma.payrollPeriod.create({
            data: {
                companyId,
                month: nextMonth,
                year: nextYear,
                startDate,
                endDate,
                status: 'DRAFT',
            }
        });
    }



    async findAll(companyId: string) {
        return this.prisma.payrollPeriod.findMany({
            where: { companyId },
            orderBy: [{ year: 'desc' }, { month: 'desc' }],
            include: {
                _count: { select: { payslips: true } }
            }
        });
    }

    async findOne(id: string, companyId: string) {
        const period = await this.prisma.payrollPeriod.findFirst({
            where: { id, companyId },
            include: {
                runs: true,
                payslips: {
                    include: {
                        employee: true
                    }
                }
            }
        });
        if (!period) throw new NotFoundException('فترة الرواتب غير موجودة');
        return period;
    }

    async updateStatus(id: string, companyId: string, status: any) {
        return this.prisma.payrollPeriod.updateMany({
            where: { id, companyId },
            data: { status }
        });
    }
}
