import { Injectable, Logger, NotFoundException, BadRequestException } from '@nestjs/common';
import { PrismaService } from '../../common/prisma/prisma.service';
import { Decimal } from '@prisma/client/runtime/library';
import { BranchRamadanConfig, getExpectedDailyMinutes } from '../attendance/ramadan.helper';


export enum AdjustmentType {
    WAIVE_DEDUCTION = 'WAIVE_DEDUCTION',           // إلغاء خصم
    CONVERT_TO_LEAVE = 'CONVERT_TO_LEAVE',         // تحويل لإجازة
    MANUAL_ADDITION = 'MANUAL_ADDITION',           // إضافة يدوية
    MANUAL_DEDUCTION = 'MANUAL_DEDUCTION',         // خصم يدوي
}

export enum DeductionType {
    LATE_DEDUCTION = 'LATE_DEDUCTION',
    ABSENCE_DEDUCTION = 'ABSENCE_DEDUCTION',
    EARLY_DEPARTURE = 'EARLY_DEPARTURE',
}

export interface CreateAdjustmentDto {
    payrollRunId: string;
    employeeId: string;
    adjustmentType: AdjustmentType;
    originalDeductionType?: DeductionType;
    originalAmount?: number;
    adjustedAmount: number;
    leaveDaysDeducted?: number;
    reason: string;
    notes?: string;
}

export interface ApproveAdjustmentDto {
    adjustmentId: string;
    approved: boolean;
    rejectionReason?: string;
}

@Injectable()
export class PayrollAdjustmentsService {
    private readonly logger = new Logger(PayrollAdjustmentsService.name);

    constructor(private prisma: PrismaService) { }

    /**
     * ✅ NEW: حساب تواريخ الفترة بناءً على يوم الإقفال من الإعدادات
     * @param companyId - معرف الشركة
     * @param month - الشهر (1-12)
     * @param year - السنة
     * @returns كائن يحتوي على startDate و endDate
     */
    private async calculatePeriodDates(companyId: string, month: number, year: number): Promise<{ startDate: Date; endDate: Date }> {
        // جلب إعدادات الرواتب للحصول على يوم الإقفال
        const settings = await this.prisma.payrollSettings.findUnique({
            where: { companyId },
            select: { payrollClosingDay: true },
        });

        const closingDay = settings?.payrollClosingDay || 25; // الافتراضي 25

        // الفترة تبدأ من يوم (closingDay + 1) من الشهر السابق
        // وتنتهي في يوم closingDay من الشهر الحالي
        // مثال: إذا closingDay = 25، فترة فبراير: 26 يناير - 25 فبراير

        let startDate: Date;
        let endDate: Date;

        // ✅ FIX: حساب آخر يوم في الشهر السابق لتجنب التجاوز
        const prevMonth = month === 1 ? 12 : month - 1;
        const prevMonthYear = month === 1 ? year - 1 : year;
        const daysInPrevMonth = new Date(prevMonthYear, prevMonth, 0).getDate(); // آخر يوم في الشهر السابق

        // ✅ FIX: حساب آخر يوم في الشهر الحالي لتجنب التجاوز
        const daysInCurrentMonth = new Date(year, month, 0).getDate(); // آخر يوم في الشهر الحالي

        // حساب تاريخ البداية (يوم closingDay + 1 من الشهر السابق)
        // إذا كان closingDay أكبر من أيام الشهر السابق، نستخدم اليوم الأول من الشهر الحالي
        if (closingDay >= daysInPrevMonth) {
            // closingDay يساوي أو يتجاوز آخر يوم في الشهر السابق
            // البداية = أول يوم في الشهر الحالي
            startDate = new Date(year, month - 1, 1);
        } else {
            // البداية = closingDay + 1 من الشهر السابق
            if (month === 1) {
                startDate = new Date(year - 1, 11, closingDay + 1); // ديسمبر = 11
            } else {
                startDate = new Date(year, month - 2, closingDay + 1);
            }
        }

        // حساب تاريخ النهاية (يوم closingDay من الشهر الحالي)
        // إذا كان closingDay أكبر من أيام الشهر الحالي، نستخدم آخر يوم في الشهر
        const effectiveClosingDay = Math.min(closingDay, daysInCurrentMonth);
        endDate = new Date(year, month - 1, effectiveClosingDay);

        this.logger.log(`📅 Calculated period dates for ${month}/${year}: ${startDate.toISOString()} - ${endDate.toISOString()} (closingDay=${closingDay}, effectiveClosingDay=${effectiveClosingDay})`);

        return { startDate, endDate };
    }


    /**
     * ✅ NEW: إيجاد أو إنشاء الفترة الحالية بناءً على التاريخ الحالي
     * هذا هو الحل الصحيح: نبحث عن الفترة التي تحتوي على اليوم الحالي ضمن نطاقها
     * بدلاً من البحث بالشهر الحالي (الذي يكون خاطئاً مع closingDay != آخر الشهر)
     */
    private async findOrCreateCurrentPeriod(companyId: string): Promise<any> {
        const now = new Date();

        // 1. البحث عن الفترة التي تحتوي على اليوم الحالي
        let period = await this.prisma.payrollPeriod.findFirst({
            where: {
                companyId,
                startDate: { lte: now },
                endDate: { gte: now },
            },
        });

        if (period) {
            this.logger.log(`📅 Found existing period ${period.month}/${period.year} (${period.startDate.toISOString()} - ${period.endDate.toISOString()})`);
            return period;
        }

        // 2. إذا لم نجد فترة، نحسب أي فترة يجب إنشاؤها
        const settings = await this.prisma.payrollSettings.findUnique({
            where: { companyId },
            select: { payrollClosingDay: true },
        });

        const closingDay = settings?.payrollClosingDay || 25;
        const currentDay = now.getDate();
        const currentMonth = now.getMonth() + 1;
        const currentYear = now.getFullYear();

        // تحديد الشهر الصحيح للفترة
        // إذا كنا بعد يوم الإقفال، نكون في فترة الشهر التالي
        // إذا كنا قبل أو في يوم الإقفال، نكون في فترة الشهر الحالي
        let periodMonth: number;
        let periodYear: number;

        if (currentDay > closingDay) {
            // بعد يوم الإقفال: نكون في فترة الشهر التالي
            periodMonth = currentMonth === 12 ? 1 : currentMonth + 1;
            periodYear = currentMonth === 12 ? currentYear + 1 : currentYear;
        } else {
            // قبل أو في يوم الإقفال: نكون في فترة الشهر الحالي
            periodMonth = currentMonth;
            periodYear = currentYear;
        }

        this.logger.log(`📅 No existing period found. Creating period for ${periodMonth}/${periodYear} (today=${currentDay}, closingDay=${closingDay})`);

        // 3. حساب التواريخ الصحيحة للفترة
        const { startDate, endDate } = await this.calculatePeriodDates(companyId, periodMonth, periodYear);

        // 4. إنشاء الفترة
        period = await this.prisma.payrollPeriod.create({
            data: {
                companyId,
                month: periodMonth,
                year: periodYear,
                startDate,
                endDate,
                status: 'DRAFT',
            },
        });

        this.logger.log(`📅 Created new period: ${period.id} (${periodMonth}/${periodYear})`);
        return period;
    }



    /**
     * إنشاء تسوية جديدة
     */
    async create(dto: CreateAdjustmentDto, createdById: string, companyId: string) {
        this.logger.log(`📝 Creating adjustment for employee ${dto.employeeId} in run ${dto.payrollRunId}`);

        // التحقق من أن المسيّر غير مقفل
        const payrollRun = await this.prisma.payrollRun.findUnique({
            where: { id: dto.payrollRunId },
        });

        if (!payrollRun) {
            throw new NotFoundException('مسيّر الرواتب غير موجود');
        }

        if (payrollRun.status === 'LOCKED' || payrollRun.status === 'PAID') {
            throw new BadRequestException('لا يمكن إضافة تسويات على مسيّر مقفل أو مدفوع');
        }

        // التحقق من وجود الموظف
        const employee = await this.prisma.user.findFirst({
            where: { id: dto.employeeId, companyId },
        });

        if (!employee) {
            throw new NotFoundException('الموظف غير موجود');
        }

        // إنشاء التسوية
        const adjustment = await this.prisma.payrollAdjustment.create({
            data: {
                payrollRunId: dto.payrollRunId,
                employeeId: dto.employeeId,
                companyId,
                adjustmentType: dto.adjustmentType,
                originalDeductionType: dto.originalDeductionType,
                originalAmount: dto.originalAmount || 0,
                adjustedAmount: dto.adjustedAmount,
                leaveDaysDeducted: dto.leaveDaysDeducted || 0,
                reason: dto.reason,
                notes: dto.notes,
                createdById,
                status: 'PENDING',
            },
            include: {
                employee: { select: { firstName: true, lastName: true, employeeCode: true } },
                createdBy: { select: { firstName: true, lastName: true } },
            },
        });

        this.logger.log(`✅ Adjustment created: ${adjustment.id}`);
        return adjustment;
    }

    /**
     * جلب تسويات مسيّر معين
     */
    async findByPayrollRun(payrollRunId: string, companyId: string) {
        return this.prisma.payrollAdjustment.findMany({
            where: { payrollRunId, companyId },
            include: {
                employee: { select: { firstName: true, lastName: true, employeeCode: true } },
                createdBy: { select: { firstName: true, lastName: true } },
                approvedBy: { select: { firstName: true, lastName: true } },
            },
            orderBy: { createdAt: 'desc' },
        });
    }

    /**
     * جلب تسويات موظف معين
     */
    async findByEmployee(employeeId: string, companyId: string, payrollRunId?: string) {
        const where: any = { employeeId, companyId };
        if (payrollRunId) where.payrollRunId = payrollRunId;

        return this.prisma.payrollAdjustment.findMany({
            where,
            include: {
                payrollRun: { select: { id: true, runDate: true, status: true } },
                createdBy: { select: { firstName: true, lastName: true } },
                approvedBy: { select: { firstName: true, lastName: true } },
            },
            orderBy: { createdAt: 'desc' },
        });
    }

    /**
     * اعتماد أو رفض تسوية
     */
    async approve(dto: ApproveAdjustmentDto, approvedById: string, companyId: string) {
        const adjustment = await this.prisma.payrollAdjustment.findFirst({
            where: { id: dto.adjustmentId, companyId },
        });

        if (!adjustment) {
            throw new NotFoundException('التسوية غير موجودة');
        }

        if (adjustment.status !== 'PENDING') {
            throw new BadRequestException('التسوية تم البت فيها مسبقاً');
        }

        if (dto.approved) {
            this.logger.log(`✅ Approving adjustment ${dto.adjustmentId}`);

            // 🔧 FIX: إذا كانت التسوية "تحويل لإجازة"، نخصم أيام الإجازة من رصيد الموظف
            if (adjustment.adjustmentType === 'CONVERT_TO_LEAVE' && adjustment.leaveDaysDeducted > 0) {
                const leaveDays = adjustment.leaveDaysDeducted;

                // التحقق من رصيد الإجازات
                const employee = await this.prisma.user.findUnique({
                    where: { id: adjustment.employeeId },
                    select: { remainingLeaveDays: true, firstName: true, lastName: true },
                });

                if (employee && employee.remainingLeaveDays < leaveDays) {
                    throw new BadRequestException(
                        `رصيد الإجازات غير كافي. الرصيد المتبقي: ${employee.remainingLeaveDays} يوم، المطلوب: ${leaveDays} يوم`
                    );
                }

                // خصم أيام الإجازة من رصيد الموظف
                await this.prisma.user.update({
                    where: { id: adjustment.employeeId },
                    data: {
                        usedLeaveDays: { increment: leaveDays },
                        remainingLeaveDays: { decrement: leaveDays },
                    },
                });

                this.logger.log(`📅 Deducted ${leaveDays} leave days from employee ${adjustment.employeeId}`);
            }

            // 🔧 تحديث الـ Payslip تلقائياً بعد اعتماد التسوية
            if (adjustment.payrollRunId) {
                const payslip = await this.prisma.payslip.findFirst({
                    where: {
                        runId: adjustment.payrollRunId,
                        employeeId: adjustment.employeeId,
                    },
                });

                if (payslip) {
                    let adjustmentAmount = 0;

                    switch (adjustment.adjustmentType) {
                        case 'WAIVE_DEDUCTION':
                        case 'CONVERT_TO_LEAVE':
                            // إلغاء خصم أو تحويل لإجازة: نضيف الفرق (المبلغ الأصلي - المعدل) للصافي
                            adjustmentAmount = Number(adjustment.originalAmount || 0) - Number(adjustment.adjustedAmount || 0);
                            break;
                        case 'MANUAL_ADDITION':
                            // إضافة يدوية: نضيف المبلغ للصافي
                            adjustmentAmount = Number(adjustment.adjustedAmount || 0);
                            break;
                        case 'MANUAL_DEDUCTION':
                            // خصم يدوي: نخصم المبلغ من الصافي
                            adjustmentAmount = -Number(adjustment.adjustedAmount || 0);
                            break;
                    }

                    if (adjustmentAmount !== 0) {
                        const newNetSalary = Number(payslip.netSalary) + adjustmentAmount;
                        const newTotalDeductions = adjustment.adjustmentType === 'MANUAL_DEDUCTION'
                            ? Number(payslip.totalDeductions) + Math.abs(adjustmentAmount)
                            : (adjustment.adjustmentType === 'WAIVE_DEDUCTION' || adjustment.adjustmentType === 'CONVERT_TO_LEAVE')
                                ? Number(payslip.totalDeductions) - adjustmentAmount
                                : Number(payslip.totalDeductions);

                        // تحديث ملخص الـ Payslip
                        await this.prisma.payslip.update({
                            where: { id: payslip.id },
                            data: {
                                netSalary: newNetSalary,
                                totalDeductions: Math.max(0, newTotalDeductions),
                            },
                        });

                        // 🔧 إضافة PayslipLine جديد لعرض التسوية في التفاصيل
                        const sign = adjustmentAmount > 0 ? 'EARNING' : 'DEDUCTION';
                        const descriptionAr = adjustment.adjustmentType === 'WAIVE_DEDUCTION'
                            ? `تسوية: إلغاء خصم (${adjustment.reason || ''})`
                            : adjustment.adjustmentType === 'CONVERT_TO_LEAVE'
                                ? `تسوية: تحويل لإجازة (${adjustment.leaveDaysDeducted} يوم)`
                                : adjustment.adjustmentType === 'MANUAL_ADDITION'
                                    ? `تسوية: إضافة يدوية (${adjustment.reason || ''})`
                                    : `تسوية: خصم يدوي (${adjustment.reason || ''})`;

                        // 🔧 الحصول على أو إنشاء مكوّن التسوية
                        const componentCode = sign === 'EARNING' ? 'ADJ_ADD' : 'ADJ_DED';
                        const componentName = sign === 'EARNING' ? 'تسوية إضافة' : 'تسوية خصم';
                        let adjustmentComponent = await this.prisma.salaryComponent.findFirst({
                            where: { code: componentCode, companyId },
                        });
                        if (!adjustmentComponent) {
                            adjustmentComponent = await this.prisma.salaryComponent.create({
                                data: {
                                    code: componentCode,
                                    nameAr: componentName,
                                    type: sign === 'EARNING' ? 'EARNING' : 'DEDUCTION',
                                    nature: 'VARIABLE',
                                    companyId,
                                } as any,
                            });
                        }

                        await this.prisma.payslipLine.create({
                            data: {
                                payslipId: payslip.id,
                                componentId: adjustmentComponent.id,
                                amount: Math.abs(adjustmentAmount),
                                sign,
                                sourceType: 'ADJUSTMENT' as any,
                                descriptionAr,
                                sourceRef: `ADJ-${dto.adjustmentId}`,
                            },
                        });

                        this.logger.log(`💰 Updated payslip ${payslip.id}: netSalary adjusted by ${adjustmentAmount}, added PayslipLine`);
                    }
                }
            }

            return this.prisma.payrollAdjustment.update({
                where: { id: dto.adjustmentId },
                data: {
                    status: 'POSTED', // POSTED = معتمد في الـ enum
                    approvedById,
                    approvedAt: new Date(),
                },
            });
        } else {
            this.logger.log(`❌ Rejecting adjustment ${dto.adjustmentId}`);
            return this.prisma.payrollAdjustment.update({
                where: { id: dto.adjustmentId },
                data: {
                    status: 'REJECTED', // REJECTED = مرفوض في الـ enum
                    approvedById,
                    rejectedAt: new Date(),
                    rejectionReason: dto.rejectionReason,
                },
            });
        }
    }

    /**
     * حساب إجمالي التسويات المعتمدة لموظف في مسيّر
     */
    async getApprovedAdjustmentsTotal(employeeId: string, runOrPeriodId: string): Promise<{
        totalAdditions: number;
        totalDeductions: number;
        netAdjustment: number;
        waivedDeductions: number;
        leaveDaysDeducted: number;
        // ✅ NEW: القيم المعدلة المباشرة للاستبدال
        adjustedLate: number | null;
        adjustedAbsence: number | null;
        adjustedEarly: number | null;
    }> {
        this.logger.log(`📊 Getting approved adjustments for employee ${employeeId}, period/run: ${runOrPeriodId}`);

        const adjustments = await this.prisma.payrollAdjustment.findMany({
            where: {
                employeeId,
                OR: [
                    { payrollRunId: runOrPeriodId },
                    { payrollPeriodId: runOrPeriodId }
                ],
                status: { in: ['POSTED'] }, // POSTED = معتمد
            },
        });

        this.logger.log(`📊 Found ${adjustments.length} adjustments for employee ${employeeId}`);
        if (adjustments.length > 0) {
            for (const adj of adjustments) {
                this.logger.log(`  📝 Adjustment: type=${adj.adjustmentType}, original=${adj.originalAmount}, adjusted=${adj.adjustedAmount}, value=${adj.value}`);
            }
        }

        let totalAdditions = 0;
        let totalDeductions = 0;
        let waivedDeductions = 0;
        let leaveDaysDeducted = 0;
        // ✅ NEW: تتبع القيم المعدلة لكل نوع خصم
        let adjustedLate: number | null = null;
        let adjustedAbsence: number | null = null;
        let adjustedEarly: number | null = null;

        for (const adj of adjustments) {
            // 🔧 FIX: تحويل Decimal إلى Number لضمان الحساب الصحيح
            const originalAmt = Number(adj.originalAmount) || 0;
            const adjustedAmt = Number(adj.adjustedAmount) || 0;
            const valueAmt = Number(adj.value) || 0;
            const leaveDays = Number(adj.leaveDaysDeducted) || 0;

            switch (adj.adjustmentType) {
                case 'WAIVE_DEDUCTION':
                    // ✅ FIX: تخزين القيمة المعدلة للاستبدال المباشر حسب نوع الخصم
                    const deductionType = (adj as any).originalDeductionType;
                    if (deductionType === 'LATE_DEDUCTION') {
                        adjustedLate = adjustedAmt;
                    } else if (deductionType === 'ABSENCE_DEDUCTION') {
                        adjustedAbsence = adjustedAmt;
                    } else if (deductionType === 'EARLY_DEPARTURE') {
                        adjustedEarly = adjustedAmt;
                    }
                    // حساب المبلغ الملغي للعرض
                    const waivedAmt = adjustedAmt > 0 ? (originalAmt - adjustedAmt) : originalAmt;
                    waivedDeductions += waivedAmt;
                    totalAdditions += waivedAmt;
                    break;
                case 'CONVERT_TO_LEAVE':
                    // تحويل لإجازة = إلغاء الخصم + خصم أيام إجازة
                    waivedDeductions += originalAmt;
                    totalAdditions += originalAmt;
                    leaveDaysDeducted += leaveDays;
                    break;
                case 'MANUAL_ADDITION':
                    totalAdditions += adjustedAmt;
                    break;
                case 'MANUAL_DEDUCTION':
                    totalDeductions += adjustedAmt;
                    break;
            }
        }

        return {
            totalAdditions,
            totalDeductions,
            netAdjustment: totalAdditions - totalDeductions,
            waivedDeductions,
            leaveDaysDeducted,
            // ✅ NEW: القيم المعدلة للاستبدال المباشر
            adjustedLate,
            adjustedAbsence,
            adjustedEarly,
        };
    }

    /**
     * حذف تسوية (فقط لو PENDING)
     */
    async delete(adjustmentId: string, companyId: string) {
        const adjustment = await this.prisma.payrollAdjustment.findFirst({
            where: { id: adjustmentId, companyId },
        });

        if (!adjustment) {
            throw new NotFoundException('التسوية غير موجودة');
        }

        if (adjustment.status !== 'PENDING') {
            throw new BadRequestException('لا يمكن حذف تسوية تم البت فيها');
        }

        await this.prisma.payrollAdjustment.delete({
            where: { id: adjustmentId },
        });

        this.logger.log(`🗑️ Deleted adjustment ${adjustmentId}`);
        return { success: true };
    }

    /**
     * 🚀 إنشاء خصم/مكافأة فورية
     * لا يحتاج payrollRunId - يجد أو ينشئ المسيّر تلقائياً
     */
    async createInstant(
        dto: InstantAdjustmentDto,
        createdById: string,
        companyId: string,
    ) {
        this.logger.log(`⚡ Creating instant ${dto.type} for employee ${dto.employeeId}`);

        // التحقق من وجود الموظف
        const employee = await this.prisma.user.findFirst({
            where: { id: dto.employeeId, companyId },
            select: { id: true, firstName: true, lastName: true, employeeCode: true },
        });

        if (!employee) {
            throw new NotFoundException('الموظف غير موجود');
        }

        // ✅ FIX: استخدام الدالة الجديدة للعثور على الفترة الصحيحة
        // بدلاً من البحث بالشهر (الذي يكون خاطئاً مع closingDay != آخر الشهر)
        const now = new Date();
        const period = await this.findOrCreateCurrentPeriod(companyId);



        this.logger.log(`🔗 Linking adjustment for period ${period.id}`);
        // 3. إنشاء التسوية
        const adjustmentType = dto.type === 'DEDUCTION' ? 'MANUAL_DEDUCTION' : 'MANUAL_ADDITION';

        try {
            const adjustment = await this.prisma.payrollAdjustment.create({
                data: {
                    adjustmentType,
                    originalAmount: 0,
                    adjustedAmount: dto.amount,
                    leaveDaysDeducted: 0,
                    value: dto.amount,
                    reason: dto.reason,
                    notes: dto.notes || `خصم/مكافأة فورية بتاريخ ${now.toLocaleDateString('ar-SA')}`,
                    status: dto.autoApprove ? 'POSTED' : 'PENDING',
                    approvedAt: dto.autoApprove ? now : null,
                    // Relations
                    payrollPeriod: { connect: { id: period.id } }, // decoupled from run
                    employee: { connect: { id: dto.employeeId } },
                    company: { connect: { id: companyId } },
                    createdBy: { connect: { id: createdById } },
                    ...(dto.autoApprove && { approvedBy: { connect: { id: createdById } } }),
                },
            });

            this.logger.log(`✅ Instant adjustment created: ${adjustment.id} (${adjustmentType}: ${dto.amount} SAR)`);

            // Fetch with relations
            const fullAdjustment = await this.prisma.payrollAdjustment.findUnique({
                where: { id: adjustment.id },
                include: {
                    employee: { select: { firstName: true, lastName: true, employeeCode: true } },
                },
            });

            return {
                success: true,
                adjustment: fullAdjustment,
                message: `تم إنشاء ${dto.type === 'DEDUCTION' ? 'الخصم' : 'المكافأة'} بنجاح وسيظهر في مسيّر ${period.month}/${period.year}`,
                payrollPeriod: `${period.month}/${period.year}`,
            };

        } catch (error: any) {
            this.logger.error(`❌ Failed to create adjustment: ${error.message}`);
            throw new BadRequestException(`فشل إنشاء التسوية: ${error.message}`);
        }
    }

    /**
     * 📋 جلب جميع التسويات المعلقة للشركة
     */
    async findPendingByCompany(companyId: string) {
        // جلب كل التسويات الحديثة (آخر 30 يوم) - مش بس الـ PENDING
        // عشان نعرض الـ auto-approved كمان
        const thirtyDaysAgo = new Date();
        thirtyDaysAgo.setDate(thirtyDaysAgo.getDate() - 30);

        return this.prisma.payrollAdjustment.findMany({
            where: {
                companyId,
                createdAt: { gte: thirtyDaysAgo },
            },
            include: {
                employee: { select: { firstName: true, lastName: true, employeeCode: true } },
                payrollRun: {
                    include: {
                        period: { select: { month: true, year: true } },
                    },
                },
            },
            orderBy: { createdAt: 'desc' },
            take: 50, // آخر 50 تسوية
        });
    }

    /**
     * 📊 إحصائيات التسويات للفترة الحالية
     */
    async getCurrentPeriodStats(companyId: string) {
        const now = new Date();

        // ✅ FIX: البحث عن الفترة بناءً على التاريخ الحالي
        const period = await this.prisma.payrollPeriod.findFirst({
            where: {
                companyId,
                startDate: { lte: now },
                endDate: { gte: now },
            },
        });

        if (!period) {
            return {
                period: 'لا توجد فترة حالية',
                pendingCount: 0,
                approvedCount: 0,
                totalAdditions: 0,
                totalDeductions: 0,
            };
        }


        // البحث عن الـ Run
        const payrollRun = await this.prisma.payrollRun.findFirst({
            where: {
                companyId,
                periodId: period.id,
            },
        });

        if (!payrollRun) {
            return {
                period: `${period.month}/${period.year}`,
                pendingCount: 0,
                approvedCount: 0,
                totalAdditions: 0,
                totalDeductions: 0,
            };
        }

        const adjustments = await this.prisma.payrollAdjustment.findMany({
            where: { payrollRunId: payrollRun.id },
        });

        let pendingCount = 0;
        let approvedCount = 0;
        let totalAdditions = 0;
        let totalDeductions = 0;

        for (const adj of adjustments) {
            if (adj.status === 'PENDING') pendingCount++;
            // 🔧 FIX: تغيير APPROVED إلى POSTED للتوافق مع دالة approve()
            if (adj.status === 'POSTED') {
                approvedCount++;
                if (adj.adjustmentType === 'MANUAL_ADDITION' || adj.adjustmentType === 'WAIVE_DEDUCTION') {
                    totalAdditions += Number(adj.adjustedAmount);
                } else if (adj.adjustmentType === 'MANUAL_DEDUCTION') {
                    totalDeductions += Number(adj.adjustedAmount);
                }
            }
        }

        return {
            period: `${period.month}/${period.year}`,
            pendingCount,
            approvedCount,
            totalAdditions,
            totalDeductions,
        };

    }

    /**
     * 📊 جلب معاينة خصومات الحضور للفترة الحالية
     * يعرض خصومات التأخير والغياب والخروج المبكر لكل موظف
     */
    async getAttendanceDeductionsPreview(companyId: string, periodId?: string) {
        this.logger.log(`📊 Getting attendance deductions preview for company: ${companyId}`);

        // جلب الفترة الحالية أو المحددة
        let period: any;
        if (periodId) {
            period = await this.prisma.payrollPeriod.findFirst({
                where: { id: periodId, companyId },
            });
        } else {
            // جلب آخر فترة نشطة (غير مغلقة أو ملغية أو مؤرشفة)
            period = await this.prisma.payrollPeriod.findFirst({
                where: {
                    companyId,
                    status: {
                        in: ['DRAFT', 'INPUTS_COLLECTED', 'CALCULATED', 'HR_REVIEWED', 'FINANCE_APPROVED']
                    }
                },
                orderBy: { startDate: 'desc' },
            });
        }

        if (!period) {
            return {
                period: null,
                employees: [],
                totals: { lateDeduction: 0, absenceDeduction: 0, earlyDeduction: 0, sickLeaveDeduction: 0, total: 0 },
                holidays: [], // ✅ إضافة قائمة العطلات
            };
        }

        this.logger.log(`📅 Using period for preview: ${period.id} (${period.month}/${period.year}), status: ${period.status}`);

        // 🔧 FIX: Fetch PayrollSettings like PayrollCalculationService does (line 280-282)
        let gracePeriodMinutes = 15; // Default fallback
        let lateDeductionMethod = 'PER_MINUTE'; // Default fallback
        let absenceDeductionMethod = 'DAILY_RATE'; // ✅ NEW: طريقة خصم الغياب
        let absenceProgressiveRate = 1.0; // ✅ NEW: معدل الخصم التصاعدي
        let enableAttendancePenalty = true;
        let lateThresholdMinutes = 120; // Default threshold for DAILY_RATE method
        let companyDefaultWorkingDays = '0,1,2,3,4'; // ✅ Default from company settings
        let unpaidLeaveCalcBase = 'FIXED_30_DAYS'; // ✅ FIX: Default - same as payroll-calculation.service.ts
        // ✅ NEW: إعدادات الانصراف المبكر
        let enableEarlyDeparturePenalty = false;
        let earlyDepartureDeductionMethod = 'PER_MINUTE';
        let earlyDepartureThresholdMinutes = 120;
        // ✅ FIX: إعدادات إضافية مفقودة
        let dailyWorkingHours = 8;
        let enableCumulativeLateDeduction = false;
        let lateCountForDayDeduction = 3;
        let maxDeductionPercent = 50;
        // ✅ NEW: إعدادات الإجازة المرضية
        let enableSickLeaveDeduction = true;
        let sickLeaveFullPayDays = 30;
        let sickLeavePartialPayDays = 60;
        let sickLeavePartialPayPercent = 75;

        try {
            const companySettings = await (this.prisma as any).payrollSettings.findUnique({
                where: { companyId },
            });


            if (companySettings) {
                gracePeriodMinutes = companySettings.gracePeriodMinutes ?? 15;
                lateDeductionMethod = companySettings.lateDeductionMethod ?? 'PER_MINUTE';
                enableAttendancePenalty = companySettings.enableAttendancePenalty ?? true;
                lateThresholdMinutes = companySettings.lateThresholdMinutes ?? 120;
                // ✅ قراءة أيام العمل الافتراضية من إعدادات الشركة
                if (companySettings.weeklyWorkingDays) {
                    // Convert number to string format (e.g., 5 -> '0,1,2,3,4')
                    // ⚠️ NOTE: 6-day mapping assumes MENA region (Friday off): Sun-Thu + Sat
                    // For different regions (e.g., Mon-Sat), configure Branch.workingDays string
                    const numDays = companySettings.weeklyWorkingDays;
                    if (numDays === 5) companyDefaultWorkingDays = '0,1,2,3,4'; // Sun-Thu (Friday & Saturday off)
                    else if (numDays === 6) companyDefaultWorkingDays = '0,1,2,3,4,6'; // Sun-Thu + Sat (Friday off)
                    else companyDefaultWorkingDays = '0,1,2,3,4,5,6'; // All 7 days
                }
                this.logger.log(`📋 Loaded PayrollSettings: gracePeriod=${gracePeriodMinutes}, lateMethod=${lateDeductionMethod}, absenceMethod=${absenceDeductionMethod}, enabled=${enableAttendancePenalty}, threshold=${lateThresholdMinutes}, defaultWorkingDays=${companyDefaultWorkingDays}`);
                // ✅ FIX: قراءة طريقة حساب الأجر اليومي لتتوافق مع payroll-calculation.service.ts
                unpaidLeaveCalcBase = companySettings.unpaidLeaveCalcBase || 'FIXED_30_DAYS';
                absenceDeductionMethod = companySettings.absenceDeductionMethod || 'DAILY_RATE';
                absenceProgressiveRate = Number(companySettings.absenceProgressiveRate || 1.0);
                // ✅ NEW: قراءة إعدادات الانصراف المبكر
                enableEarlyDeparturePenalty = companySettings.enableEarlyDeparturePenalty ?? false;
                earlyDepartureDeductionMethod = companySettings.earlyDepartureDeductionMethod || 'PER_MINUTE';
                // ✅ FIX: قراءة الإعدادات المفقودة
                dailyWorkingHours = Number(companySettings.dailyWorkingHours || 8);
                enableCumulativeLateDeduction = companySettings.enableCumulativeLateDeduction ?? false;
                lateCountForDayDeduction = companySettings.lateCountForDayDeduction ?? 3;
                maxDeductionPercent = companySettings.maxDeductionPercent ?? 50;
                earlyDepartureThresholdMinutes = companySettings.earlyDepartureThresholdMinutes ?? 120;
                // ✅ NEW: قراءة إعدادات الإجازة المرضية
                enableSickLeaveDeduction = companySettings.enableSickLeaveDeduction ?? true;
                sickLeaveFullPayDays = companySettings.sickLeaveFullPayDays ?? 30;
                sickLeavePartialPayDays = companySettings.sickLeavePartialPayDays ?? 60;
                sickLeavePartialPayPercent = companySettings.sickLeavePartialPayPercent ?? 75;
            } else {
                this.logger.warn(`⚠️ No PayrollSettings found for company ${companyId}, using defaults`);
            }
        } catch (e) {
            this.logger.warn(`⚠️ Error fetching PayrollSettings: ${e.message}, using defaults`);
        }

        // ✅ جلب العطلات الرسمية خلال هذه الفترة
        const publicHolidays = await this.prisma.holiday.findMany({
            where: {
                companyId,
                date: {
                    gte: period.startDate,
                    lte: period.endDate,
                },
            },
        });
        const holidayDates = new Set<string>();
        for (const h of publicHolidays) {
            holidayDates.add(new Date(h.date).toDateString());
        }



        // جلب بيانات الموظفين مع الراتب الأساسي وإعدادات الفرع

        const employees = await this.prisma.user.findMany({
            where: {
                companyId,
                status: 'ACTIVE',
                role: { in: ['EMPLOYEE', 'MANAGER'] },
            },
            select: {
                id: true,
                firstName: true,
                lastName: true,
                employeeCode: true,
                salary: true,
                hireDate: true, // ✅ FIX: لحساب Pro-rata
                workingDays: true, // ✅ FIX: أيام عمل خاصة بالموظف (أعلى أولوية)

                // ✅ FIX: جلب الراتب الأساسي من employee_salary_assignments
                salaryAssignments: {
                    where: { isActive: true },
                    take: 1,
                    select: { baseSalary: true },
                },
                // ✅ FIX: جلب أيام العمل من القسم (يأتي قبل الفرع في الأولوية)
                department: {
                    select: {
                        workingDays: true,
                    },
                },
                // ✅ FIX: جلب إعدادات أيام العمل ورمضان من الفرع
                branch: {
                    select: {
                        workingDays: true,
                        // ✅ FIX: حقول رمضان - كانت مفقودة!
                        ramadanModeEnabled: true,
                        ramadanWorkHours: true,
                        ramadanWorkStartTime: true,
                        ramadanWorkEndTime: true,
                        workStartTime: true,
                        workEndTime: true,
                    },
                },
            },
        });

        const attendanceDeductions: any[] = [];
        let totalLate = 0, totalAbsence = 0, totalEarly = 0, totalSickLeave = 0;

        // حساب أيام العمل في الفترة بناءً على إعدادات الفرع
        // ✅ FIX: استخدام إعدادات أيام العمل من الفرع، وإذا مش موجود من إعدادات الشركة
        // ✅ FIX: إضافة parameter للتحكم في استخدام effectiveEnd أم endDate الكامل
        const getWorkingDaysForEmployee = (startDate: Date, endDate: Date, branchWorkingDays: string | null, useEffectiveEnd: boolean = true): Date[] => {
            const days: Date[] = [];
            const current = new Date(startDate);
            const end = new Date(endDate);
            const today = new Date();
            today.setHours(23, 59, 59, 999); // نهاية اليوم الحالي

            // ✅ FIX: للغياب نستخدم effectiveEnd، لحساب dailyRate نستخدم endDate الكامل
            const effectiveEnd = useEffectiveEnd ? (end <= today ? end : today) : end;

            // ✅ تحليل أيام العمل: أولاً من الفرع، ثانياً من إعدادات الشركة
            let workingDayNumbers: number[];
            if (branchWorkingDays && branchWorkingDays.includes(',')) {
                // استخدام إعدادات الفرع
                workingDayNumbers = branchWorkingDays.split(',').map(Number);
            } else {
                // ✅ FIX: استخدام إعدادات الشركة (companyDefaultWorkingDays) بدل قيمة ثابتة
                workingDayNumbers = companyDefaultWorkingDays.split(',').map(Number);
            }

            while (current <= effectiveEnd) {
                const dayOfWeek = current.getDay();
                // التحقق إذا اليوم من أيام العمل
                if (workingDayNumbers.includes(dayOfWeek)) {
                    days.push(new Date(current));
                }
                current.setDate(current.getDate() + 1);
            }
            return days;
        };

        // ✅ لن نحسب أيام العمل مرة واحدة للكل، بل لكل موظف حسب فرعه

        for (const emp of employees) {
            // جلب سجلات الحضور للفترة
            const attendances = await this.prisma.attendance.findMany({
                where: {
                    userId: emp.id,
                    companyId,
                    date: {
                        gte: period.startDate,
                        lte: period.endDate,
                    },
                },
            });

            // ✅ FIX: حساب Pro-rata Factor للموظفين المُعيّنين في منتصف الشهر (مبكراً قبل حساب أيام العمل)
            let effectiveStartDate = period.startDate;
            const hireDate = (emp as any).hireDate ? new Date((emp as any).hireDate) : null;
            if (hireDate && hireDate > period.startDate) {
                effectiveStartDate = hireDate;
            }

            // جلب طلبات الإجازة المعتمدة للفترة
            const approvedLeaves = await this.prisma.leaveRequest.findMany({
                where: {
                    userId: emp.id,
                    companyId, // ✅ FIX: إضافة companyId للأمان
                    status: 'APPROVED',
                    OR: [
                        {
                            startDate: { lte: period.endDate },
                            endDate: { gte: period.startDate },
                        },
                    ],
                },
            });

            // تحويل سجلات الحضور لـ Set من التواريخ (فقط الأيام التي فيها حضور أو تأخير أو عمل في عطلة)
            const attendanceDates = new Set(
                attendances
                    .filter(a => a.status === 'PRESENT' || a.status === 'LATE' || a.status === 'HOLIDAY' || a.status === 'ON_DUTY')
                    .map(a => new Date(a.date).toDateString())
            );

            // تحويل أيام الإجازة لـ Set من التواريخ
            const leaveDates = new Set<string>();
            for (const leave of approvedLeaves) {
                const leaveStart = new Date(leave.startDate);
                const leaveEnd = new Date(leave.endDate);
                const current = new Date(leaveStart);
                while (current <= leaveEnd) {
                    leaveDates.add(current.toDateString());
                    current.setDate(current.getDate() + 1);
                }
            }

            // حساب الغياب الحقيقي = أيام عمل بدون حضور وبدون إجازة
            let realAbsentDays = 0;
            const absentDates: string[] = [];
            // ✅ FIX: حساب أيام العمل لكل موظف حسب فرعه
            // ⚠️ CRITICAL FIX: نستخدم effectiveStartDate للموظفين المُعيّنين في منتصف الشهر

            // ✅ CRITICAL FIX: لا نحسب غياب للأيام المستقبلية (مثل PayrollCalculationService سطر 451-455)
            // لو المعاينة تحصل يوم 15 والفترة تنتهي يوم 30، لا نحسب غياب للأيام 16-30
            const today = new Date();
            today.setHours(23, 59, 59, 999);
            const effectiveEndDate = period.endDate <= today ? period.endDate : today;

            // ✅ FIX: استخدام تسلسل الأولوية: الموظف → القسم → الفرع → الشركة (مثل PayrollCalculationService سطر 657)
            const effectiveWorkingDays = (emp as any).workingDays || (emp as any).department?.workingDays || (emp as any).branch?.workingDays || null;
            const workingDays = getWorkingDaysForEmployee(effectiveStartDate, effectiveEndDate, effectiveWorkingDays);
            this.logger.debug(`📅 Employee ${emp.id}: workingDays=${workingDays.length}, source=${(emp as any).workingDays ? 'employee' : (emp as any).department?.workingDays ? 'department' : (emp as any).branch?.workingDays ? 'branch' : 'company'}, effectiveStart=${effectiveStartDate.toISOString()}, effectiveEnd=${effectiveEndDate.toISOString()}`);


            for (const workDay of workingDays) {
                const dateStr = workDay.toDateString();
                // الغياب = يوم عمل && (ليس فيه حضور) && (ليس فيه إجازة معتمدة) && (ليس عطلة رسمية)
                if (!attendanceDates.has(dateStr) && !leaveDates.has(dateStr) && !holidayDates.has(dateStr)) {
                    realAbsentDays++;
                    absentDates.push(dateStr);
                }
            }

            // 🔍 DEBUG: Log calculation details for first 3 employees
            if (attendanceDeductions.length < 3) {
                this.logger.debug(`🔍 PREVIEW_DEBUG: Employee ${emp.firstName} ${emp.lastName}`);
                this.logger.debug(`   - workingDays: ${workingDays.length}, attendanceDates: ${attendanceDates.size}, leaveDates: ${leaveDates.size}`);
                this.logger.debug(`   - realAbsentDays: ${realAbsentDays}, absentDates: ${absentDates.slice(0, 5).join(', ')}...`);
                this.logger.debug(`   - baseSalary: ${Number((emp as any).salaryAssignments?.[0]?.baseSalary || emp.salary || 0)}`);
            }

            // حساب التأخير والخروج المبكر من السجلات الموجودة
            let lateMinutes = 0, earlyMinutes = 0;
            for (const att of attendances) {
                if (att.lateMinutes) lateMinutes += att.lateMinutes;
                if ((att as any).earlyDepartureMinutes) earlyMinutes += (att as any).earlyDepartureMinutes;
            }

            // حساب الخصومات مع تطبيق فترة السماح وإعدادات الشركة
            // ✅ FIX: استخدام baseSalary من employee_salary_assignments بدل emp.salary
            const empBaseSalary = Number((emp as any).salaryAssignments?.[0]?.baseSalary || emp.salary || 0);

            // ✅ FIX: حساب Pro-rata Factor للموظفين المُعيّنين في منتصف الشهر
            // هذا مهم جداً: موظف عُيّن يوم 15 يجب ألا يُحسب له غياب قبل تاريخ تعيينه
            let proRataFactor = 1.0;
            // ⚠️ effectiveStartDate و hireDate معرّفين أعلاه في سطر 932
            if (hireDate && hireDate > period.startDate) {
                // حساب نسبة الفترة الفعلية
                const totalDays = Math.ceil((period.endDate.getTime() - period.startDate.getTime()) / (1000 * 60 * 60 * 24)) + 1;
                const effectiveDays = Math.ceil((period.endDate.getTime() - hireDate.getTime()) / (1000 * 60 * 60 * 24)) + 1;
                proRataFactor = Math.max(0, Math.min(1, effectiveDays / totalDays));
                this.logger.debug(`📊 Pro-rata for ${emp.firstName}: hired ${hireDate.toISOString()}, factor=${proRataFactor.toFixed(2)}`);
            }


            // ✅ FIX: حساب الأجر اليومي بناءً على إعدادات الشركة لتتوافق مع payroll-calculation.service.ts
            // ⚠️ CRITICAL: dailyRate يُحسب دائماً على الفترة الكاملة (مثل PayrollCalculationService سطر 806-807)
            // Pro-rata يأثر فقط على عدد أيام العمل المتوقعة، وليس على المعدل اليومي!
            let daysInPeriodForRate = 30; // Default
            switch (unpaidLeaveCalcBase) {
                case 'CALENDAR_DAYS': {
                    // الفترة الكاملة من بداية الشهر للنهاية
                    const diffTime = period.endDate.getTime() - period.startDate.getTime();
                    daysInPeriodForRate = Math.ceil(diffTime / (1000 * 60 * 60 * 24)) + 1;
                    break;
                }
                case 'ACTUAL_WORKING_DAYS': {
                    // أيام العمل في الفترة الكاملة (مش الفعلية للموظف)
                    const fullPeriodWorkingDays = getWorkingDaysForEmployee(period.startDate, period.endDate, effectiveWorkingDays, false);
                    daysInPeriodForRate = fullPeriodWorkingDays.length;
                    break;
                }
                case 'FIXED_30_DAYS':
                default:
                    daysInPeriodForRate = 30;
            }
            // ✅ FIXED: dailyRate ثابت لكل الموظفين (لا يتأثر بـ proRataFactor)
            const dailyRate = empBaseSalary / daysInPeriodForRate;


            // ✅ NEW: حساب معدل الساعة مع مراعاة رمضان
            // حسب نظام العمل السعودي المادة 99: ساعات العمل في رمضان 6 ساعات
            const branch = emp.branch as any;
            const branchConfig: BranchRamadanConfig = {
                ramadanModeEnabled: branch?.ramadanModeEnabled ?? false,
                ramadanWorkHours: branch?.ramadanWorkHours ?? 6,
                ramadanWorkStartTime: branch?.ramadanWorkStartTime ?? null,
                ramadanWorkEndTime: branch?.ramadanWorkEndTime ?? null,
                workStartTime: branch?.workStartTime ?? '09:00',
                workEndTime: branch?.workEndTime ?? '17:00',
            };
            const expectedDailyMinutes = getExpectedDailyMinutes(branchConfig);
            const effectiveWorkingHours = expectedDailyMinutes / 60; // 6 hours in Ramadan, 8 otherwise
            const hourlyRate = dailyRate / effectiveWorkingHours; // ✅ FIX: استخدام ساعات العمل الفعلية (رمضان أو عادي)


            // 🔧 FIX: Apply grace period like PayrollCalculationService (line 800)
            const effectiveLateMinutes = Math.max(0, lateMinutes - gracePeriodMinutes);

            // 🔧 FIX: Use lateDeductionMethod from PayrollSettings (like line 803-829)
            let lateDeduction = 0;
            if (enableAttendancePenalty && effectiveLateMinutes > 0) {
                switch (lateDeductionMethod) {
                    case 'PER_MINUTE':
                        // Convert minutes to hours, multiply by hourly rate
                        lateDeduction = Math.round((effectiveLateMinutes / 60) * hourlyRate * 100) / 100;
                        break;
                    case 'PER_HOUR':
                        // Round up to full hours
                        const lateHours = Math.ceil(effectiveLateMinutes / 60);
                        lateDeduction = Math.round(lateHours * hourlyRate * 100) / 100;
                        break;
                    case 'DAILY_RATE':
                        // Count days where late > threshold from settings
                        const lateDays = attendances.filter((a: any) => (a.lateMinutes || 0) > lateThresholdMinutes).length;
                        lateDeduction = Math.round(lateDays * dailyRate * 100) / 100;
                        break;
                    default:
                        lateDeduction = Math.round((effectiveLateMinutes / 60) * hourlyRate * 100) / 100;
                }
            }

            // ✅ FIX: الخصم التراكمي للتأخير (مثل PayrollCalculationService سطر 898-913)
            // إذا تأخر الموظف X مرة = خصم يوم كامل
            if (enableCumulativeLateDeduction && enableAttendancePenalty) {
                // ✅ FIX: lateCount يعد كل الأيام اللي فيها تأخير (مثل PayrollCalculationService سطر 503)
                // لاحظ: يعد التأخير إذا كان lateMinutes > 0 بغض النظر عن gracePeriodMinutes
                const lateCount = attendances.filter((a: any) => (a.lateMinutes || 0) > 0).length;

                if (lateCount >= lateCountForDayDeduction) {
                    const fullDaysDeduction = Math.floor(lateCount / lateCountForDayDeduction);
                    const cumulativeLateDeduction = Math.round(fullDaysDeduction * dailyRate * 100) / 100;
                    // نأخذ الأكبر: التراكمي أو العادي
                    if (cumulativeLateDeduction > lateDeduction) {
                        lateDeduction = cumulativeLateDeduction;
                    }
                }
            }

            // حساب خصم الغياب بناءً على الطريقة المعتمدة
            let absenceDeduction = 0;
            if (enableAttendancePenalty && realAbsentDays > 0) {
                switch (absenceDeductionMethod) {
                    case 'DAILY_RATE':
                        absenceDeduction = Math.round(realAbsentDays * dailyRate * 100) / 100;
                        break;
                    case 'HALF_DAY':
                        absenceDeduction = Math.round(realAbsentDays * (dailyRate / 2) * 100) / 100;
                        break;
                    case 'PROGRESSIVE':
                        // n*(n+1)/2 * rate
                        const progressiveDays = (realAbsentDays * (realAbsentDays + 1) / 2) * absenceProgressiveRate;
                        absenceDeduction = Math.round(progressiveDays * dailyRate * 100) / 100;
                        break;
                    default:
                        absenceDeduction = Math.round(realAbsentDays * dailyRate * 100) / 100;
                }
            }

            // ✅ NEW: حساب خصم الانصراف المبكر بناءً على طريقة الحساب (مثل التأخير)
            let earlyDeduction = 0;
            if (enableEarlyDeparturePenalty && enableAttendancePenalty && earlyMinutes > 0) {
                switch (earlyDepartureDeductionMethod) {
                    case 'PER_MINUTE':
                        // خصم بالدقيقة (تحويل الدقائق لساعات ثم ضرب بالمعدل)
                        earlyDeduction = Math.round((earlyMinutes / 60) * hourlyRate * 100) / 100;
                        break;
                    case 'PER_HOUR':
                        // خصم بالساعة (تقريب لأعلى للساعة الكاملة)
                        const earlyHours = Math.ceil(earlyMinutes / 60);
                        earlyDeduction = Math.round(earlyHours * hourlyRate * 100) / 100;
                        break;
                    case 'DAILY_RATE':
                        // خصم يوم كامل لكل يوم تجاوز فيه الانصراف المبكر الحد المحدد
                        const earlyDaysCount = attendances.filter((a: any) =>
                            ((a as any).earlyDepartureMinutes || 0) >= earlyDepartureThresholdMinutes
                        ).length;
                        earlyDeduction = Math.round(earlyDaysCount * dailyRate * 100) / 100;
                        break;
                    default:
                        earlyDeduction = Math.round((earlyMinutes / 60) * hourlyRate * 100) / 100;
                }
            }

            // ✅ NEW: حساب خصم الإجازة المرضية (حسب نظام العمل السعودي المادة 117)
            let sickLeaveDeduction = 0;
            let sickLeaveDetails: { fullPayDays: number; partialPayDays: number; unpaidDays: number } | null = null;

            if (enableSickLeaveDeduction) {
                try {
                    // جلب نوع الإجازة المرضية
                    const sickLeaveType = await this.prisma.leaveTypeConfig.findFirst({
                        where: { companyId, code: 'SICK' },
                        select: { id: true }
                    });

                    if (sickLeaveType) {
                        // جلب الإجازات المرضية المعتمدة في هذه الفترة
                        const sickLeaves = await this.prisma.leaveRequest.findMany({
                            where: {
                                userId: emp.id,
                                companyId,
                                status: 'APPROVED',
                                startDate: { lte: period.endDate },
                                endDate: { gte: period.startDate },
                                leaveTypeConfigId: sickLeaveType.id
                            }
                        });

                        if (sickLeaves.length > 0) {
                            // حساب أيام المرضية في هذه الفترة
                            let sickDaysInPeriod = 0;
                            for (const leave of sickLeaves) {
                                const leaveStart = new Date(Math.max(period.startDate.getTime(), new Date(leave.startDate).getTime()));
                                const leaveEnd = new Date(Math.min(period.endDate.getTime(), new Date(leave.endDate).getTime()));
                                const days = Math.floor((leaveEnd.getTime() - leaveStart.getTime()) / (24 * 60 * 60 * 1000)) + 1;
                                sickDaysInPeriod += days;
                            }

                            // جلب إجمالي أيام المرضية من بداية السنة
                            const yearStart = new Date(period.startDate.getFullYear(), 0, 1);
                            const totalSickLeavesThisYear = await this.prisma.leaveRequest.findMany({
                                where: {
                                    userId: emp.id,
                                    companyId,
                                    status: 'APPROVED',
                                    startDate: { gte: yearStart, lte: period.endDate },
                                    leaveTypeConfigId: sickLeaveType.id
                                }
                            });

                            let totalSickDaysThisYear = 0;
                            for (const leave of totalSickLeavesThisYear) {
                                const leaveStart = new Date(Math.max(yearStart.getTime(), new Date(leave.startDate).getTime()));
                                const leaveEnd = new Date(Math.min(period.endDate.getTime(), new Date(leave.endDate).getTime()));
                                totalSickDaysThisYear += Math.floor((leaveEnd.getTime() - leaveStart.getTime()) / (24 * 60 * 60 * 1000)) + 1;
                            }

                            // حساب الخصم التدريجي حسب المادة 117 من نظام العمل
                            let fullPayCount = 0;
                            let partialPayCount = 0;
                            let unpaidCount = 0;
                            let deductionAmount = 0;

                            const previousSickDays = totalSickDaysThisYear - sickDaysInPeriod;
                            for (let i = 0; i < sickDaysInPeriod; i++) {
                                const dayNumber = previousSickDays + i + 1;

                                if (dayNumber <= sickLeaveFullPayDays) {
                                    // أول 30 يوم: راتب كامل (0% خصم)
                                    fullPayCount++;
                                } else if (dayNumber <= sickLeaveFullPayDays + sickLeavePartialPayDays) {
                                    // 31-90: راتب جزئي (خصم 25%)
                                    partialPayCount++;
                                    deductionAmount += dailyRate * ((100 - sickLeavePartialPayPercent) / 100);
                                } else {
                                    // بعد 90 يوم: بدون راتب (100% خصم)
                                    unpaidCount++;
                                    deductionAmount += dailyRate;
                                }
                            }

                            sickLeaveDeduction = Math.round(deductionAmount * 100) / 100;
                            sickLeaveDetails = {
                                fullPayDays: fullPayCount,
                                partialPayDays: partialPayCount,
                                unpaidDays: unpaidCount
                            };
                        }
                    }
                } catch (e) {
                    this.logger.warn(`⚠️ Error calculating sick leave for ${emp.id}: ${e.message}`);
                }
            }

            const grossDeduction = lateDeduction + absenceDeduction + earlyDeduction + sickLeaveDeduction;


            // ✅ FIX: جلب التعديلات المعتمدة لهذا الموظف
            const approvedAdjs = await this.getApprovedAdjustmentsTotal(emp.id, period.id);
            const waivedAmount = approvedAdjs.waivedDeductions || 0;
            const leaveDaysUsed = approvedAdjs.leaveDaysDeducted || 0;

            // ✅ NEW: استخدام القيم المعدلة مباشرة إذا وجدت
            const finalLateDeduction = approvedAdjs.adjustedLate !== null ? approvedAdjs.adjustedLate : lateDeduction;
            const finalAbsenceDeduction = approvedAdjs.adjustedAbsence !== null ? approvedAdjs.adjustedAbsence : absenceDeduction;
            const finalEarlyDeduction = approvedAdjs.adjustedEarly !== null ? approvedAdjs.adjustedEarly : earlyDeduction;

            // 🔍 DEBUG: Print adjustment details
            if (waivedAmount > 0 || approvedAdjs.adjustedAbsence !== null) {
                this.logger.log(`✅ Employee ${emp.firstName} ${emp.lastName}: calculated absence=${absenceDeduction}, adjustedAbsence=${approvedAdjs.adjustedAbsence}, final=${finalAbsenceDeduction}`);
            }

            // ✅ حساب الخصم الفعلي بالقيم المعدلة
            // ✅ FIX: إضافة sickLeaveDeduction للخصم الإجمالي
            const totalDeduction = finalLateDeduction + finalAbsenceDeduction + finalEarlyDeduction + sickLeaveDeduction;

            if (grossDeduction > 0) { // ✅ نعرض حتى لو الخصم الصافي = 0 بعد التعديل
                attendanceDeductions.push({
                    employeeId: emp.id,
                    employeeName: `${emp.firstName} ${emp.lastName}`,
                    employeeCode: emp.employeeCode,
                    lateMinutes,
                    lateDeduction: finalLateDeduction, // ✅ القيمة المعدلة
                    absentDays: realAbsentDays,
                    absentDates, // قائمة تواريخ الغياب للتوضيح
                    absenceDeduction: finalAbsenceDeduction, // ✅ القيمة المعدلة
                    earlyMinutes,
                    earlyDeduction: finalEarlyDeduction, // ✅ القيمة المعدلة
                    grossDeduction, // ✅ إجمالي الخصم قبل التعديل
                    waivedAmount,   // ✅ المبلغ الملغي
                    leaveDaysUsed,  // ✅ أيام الإجازة المخصومة
                    totalDeduction, // ✅ الخصم الصافي بعد التعديل
                    status: totalDeduction === 0 ? 'ADJUSTED' : 'PENDING_APPROVAL',
                    // ✅ NEW: تفاصيل حساب الغياب لتوضيح سبب الاختلاف
                    breakdown: {
                        workingDaysSource: (emp as any).workingDays ? 'الموظف' : (emp as any).department?.workingDays ? 'القسم' : (emp.branch as any)?.workingDays ? 'الفرع' : 'إعدادات الشركة',
                        workingDaysInPeriod: workingDays.length,
                        attendanceRecordsCount: attendances.length,
                        approvedLeavesCount: approvedLeaves.length,
                        holidaysInPeriod: Array.from(holidayDates).filter(d =>
                            new Date(d) >= period.startDate && new Date(d) <= period.endDate
                        ).length,
                        calculation: `${workingDays.length} أيام عمل - ${attendanceDates.size} حضور - ${leaveDates.size} إجازات = ${realAbsentDays} غياب`,
                    },
                    // ✅ FIX: تحذير إذا تجاوز الخصم الحد الأقصى
                    cappedWarning: grossDeduction > (empBaseSalary * maxDeductionPercent / 100)
                        ? `⚠️ تجاوز الحد الأقصى ${maxDeductionPercent}% - سيُرحّل ${Math.round((grossDeduction - (empBaseSalary * maxDeductionPercent / 100)) * 100) / 100} ريال`
                        : null,
                    // ✅ NEW: خصم الإجازة المرضية
                    sickLeaveDeduction,
                    sickLeaveDetails,
                });



                totalLate += finalLateDeduction;
                totalAbsence += finalAbsenceDeduction;
                totalEarly += finalEarlyDeduction;
                totalSickLeave += sickLeaveDeduction; // ✅ FIX
            }
        }

        // ✅ NEW: جلب الديون المُرحّلة من الشهور السابقة
        let deferredDebts: any[] = [];
        let totalDeferredDebts = 0;
        try {
            const debts = await this.prisma.employeeDebtLedger.findMany({
                where: {
                    companyId,
                    // ✅ FIX: جلب الديون التي لها رصيد متبقي > 0 (لم تُسدد بالكامل)
                    remainingBalance: { gt: 0 },
                },
                include: {
                    employee: {
                        select: {
                            id: true,
                            firstName: true,
                            lastName: true,
                            employeeCode: true,
                        },
                    },
                    period: {
                        select: {
                            month: true,
                            year: true,
                        },
                    },
                },
                orderBy: { createdAt: 'desc' },
            });

            deferredDebts = debts.map((debt: any) => {
                // ✅ FIX: استخدام الحقول الصحيحة من schema
                const original = Number(debt.originalAmount);
                const remaining = Number(debt.remainingBalance);
                const paid = original - remaining;
                totalDeferredDebts += remaining;
                return {
                    employeeId: debt.employee?.id,
                    employeeName: `${debt.employee?.firstName} ${debt.employee?.lastName}`,
                    employeeCode: debt.employee?.employeeCode,
                    debtId: debt.id,
                    sourceType: debt.sourceType,
                    sourceTypeLabel: this.getDebtSourceLabel(debt.sourceType),
                    originalAmount: original,
                    paidAmount: paid,
                    remainingAmount: remaining,
                    description: debt.reason || debt.notes,
                    createdAt: debt.createdAt,
                    sourceMonth: debt.period?.month,
                    sourceYear: debt.period?.year,
                    status: debt.status,
                };
            });

            this.logger.log(`📊 Found ${deferredDebts.length} deferred debts with remaining balance, totaling ${totalDeferredDebts} SAR`);
        } catch (e) {
            this.logger.warn(`⚠️ Error fetching deferred debts: ${e.message}`);
        }

        return {
            period: {
                id: period.id,
                month: period.month,
                year: period.year,
                startDate: period.startDate,
                endDate: period.endDate,
            },
            employees: attendanceDeductions,
            totals: {
                lateDeduction: totalLate,
                absenceDeduction: totalAbsence,
                earlyDeduction: totalEarly,
                sickLeaveDeduction: totalSickLeave, // ✅ FIX: إضافة خصم الإجازة المرضية للمجموع
                total: totalLate + totalAbsence + totalEarly + totalSickLeave,
            },
            // ✅ NEW: الديون المُرحّلة من الشهور السابقة
            deferredDebts,
            deferredDebtsTotals: {
                count: deferredDebts.length,
                total: totalDeferredDebts,
            },
            // ✅ NEW: العطلات الرسمية المكتشفة
            publicHolidays: publicHolidays.map(h => ({ name: h.name, date: h.date })),
            // ✅ NEW: إعدادات الانصراف المبكر
            settings: {
                enableEarlyDeparturePenalty,
                earlyDepartureDeductionMethod,
            },
        };
    }

    /**
     * 🏷️ Helper: ترجمة نوع مصدر الدين
     */
    private getDebtSourceLabel(sourceType: string): string {
        const labels: Record<string, string> = {
            'PAYROLL_NEGATIVE_BALANCE': 'رصيد سالب من الراتب',
            'PAYROLL_CAPPED_DEDUCTION': 'خصم مؤجل (تجاوز الحد)',
            'ADVANCE_OVERPAYMENT': 'فائض سلفة',
            'LOAN': 'قرض',
            'MANUAL': 'إدخال يدوي',
        };
        return labels[sourceType] || sourceType;
    }

    /**
     * 💰 جلب معاينة أقساط السلف المستحقة للفترة الحالية
     */
    async getAdvanceDeductionsPreview(companyId: string, periodId?: string) {
        this.logger.log(`💰 Getting advance deductions preview for company: ${companyId}`);

        // جلب الفترة الحالية
        let period: any;
        if (periodId) {
            period = await this.prisma.payrollPeriod.findFirst({
                where: { id: periodId, companyId },
            });
        } else {
            period = await this.prisma.payrollPeriod.findFirst({
                where: { companyId, status: { in: ['DRAFT', 'INPUTS_COLLECTED', 'CALCULATED', 'HR_REVIEWED', 'FINANCE_APPROVED'] } },
                orderBy: { startDate: 'desc' },
            });
        }

        if (!period) {
            return {
                period: null,
                advances: [],
                totals: { totalInstallments: 0, count: 0 },
            };
        }

        // جلب السلف المعتمدة مع المدفوعات
        // ✅ FIX: remainingAmount لا يوجد في schema، نحسبها من المدفوعات
        const advances = await this.prisma.advanceRequest.findMany({
            where: {
                companyId,
                status: 'APPROVED',
            },
            include: {
                user: {
                    select: {
                        id: true,
                        firstName: true,
                        lastName: true,
                        employeeCode: true,
                    },
                },
                payments: {
                    select: {
                        amount: true,
                    },
                },
            },
        });

        // ✅ FIX: حساب المبلغ المتبقي وتصفية السلف التي لها رصيد
        const advanceDeductions = advances
            .map((adv: any) => {
                const totalPaid = adv.payments?.reduce((sum: number, p: any) => sum + Number(p.amount), 0) || 0;
                const approvedAmount = Number(adv.approvedAmount || adv.amount);
                const remaining = approvedAmount - totalPaid;
                const monthlyDeduction = Number(adv.approvedMonthlyDeduction || adv.monthlyDeduction || 0);

                return {
                    employeeId: adv.user?.id,
                    employeeName: `${adv.user?.firstName} ${adv.user?.lastName}`,
                    employeeCode: adv.user?.employeeCode,
                    advanceId: adv.id,
                    advanceCode: `ADV-${adv.id.slice(0, 8)}`,
                    originalAmount: approvedAmount,
                    remainingAmount: remaining,
                    monthlyInstallment: monthlyDeduction,
                    status: 'PENDING_APPROVAL',
                };
            })
            .filter((adv: any) => adv.remainingAmount > 0); // فقط السلف التي عليها رصيد

        const totalInstallments = advanceDeductions.reduce(
            (sum: number, a: any) => sum + a.monthlyInstallment,
            0
        );

        return {
            period: period ? {
                id: period.id,
                month: period.month,
                year: period.year,
            } : null,
            advances: advanceDeductions,
            totals: {
                totalInstallments,
                count: advanceDeductions.length,
            },
        };
    }

    /**
     * 🏥 جلب معاينة خصومات الإجازات للفترة الحالية
     * يشمل: إجازة مرضية (بدون أجر / جزئي) + إجازة بدون راتب
     */
    async getLeaveDeductionsPreview(companyId: string, periodId?: string) {
        this.logger.log(`🏥 Getting leave deductions preview for company: ${companyId}`);

        // جلب الفترة الحالية
        let period: any;
        if (periodId) {
            period = await this.prisma.payrollPeriod.findFirst({
                where: { id: periodId, companyId },
            });
        } else {
            period = await this.prisma.payrollPeriod.findFirst({
                where: { companyId, status: { in: ['DRAFT', 'INPUTS_COLLECTED', 'CALCULATED', 'HR_REVIEWED', 'FINANCE_APPROVED'] } },
                orderBy: { startDate: 'desc' },
            });
        }

        if (!period) {
            return {
                period: null,
                leaveDeductions: [],
                totals: { totalSickDeduction: 0, totalUnpaidDeduction: 0, totalAmount: 0, count: 0 },
            };
        }

        const startDate = new Date(period.startDate);
        const endDate = new Date(period.endDate);

        // ✅ FIX: جلب إعدادات الشركة لحساب الأجر اليومي
        let unpaidLeaveCalcBase = 'FIXED_30_DAYS';
        let defaultWorkingDays = 22;
        try {
            const companySettings = await this.prisma.payrollSettings.findUnique({
                where: { companyId },
            });
            if (companySettings) {
                unpaidLeaveCalcBase = (companySettings as any).unpaidLeaveCalcBase || 'FIXED_30_DAYS';
                defaultWorkingDays = (companySettings as any).defaultWorkingDaysPerMonth || 22;
            }
        } catch (e) {
            this.logger.warn(`⚠️ Error fetching PayrollSettings for leave preview: ${(e as any).message}`);
        }

        // ✅ حساب أيام الفترة بناءً على الإعدادات
        let daysInPeriod = 30;
        switch (unpaidLeaveCalcBase) {
            case 'CALENDAR_DAYS':
                daysInPeriod = Math.ceil((endDate.getTime() - startDate.getTime()) / (1000 * 60 * 60 * 24)) + 1;
                break;
            case 'ACTUAL_WORKING_DAYS':
                daysInPeriod = defaultWorkingDays;
                break;
            case 'FIXED_30_DAYS':
            default:
                daysInPeriod = 30;
        }

        // جلب الإجازات المعتمدة في هذه الفترة
        const leaves = await this.prisma.leaveRequest.findMany({
            where: {
                companyId,
                status: 'APPROVED',
                type: { in: ['SICK', 'UNPAID'] },
                startDate: { lte: endDate },
                endDate: { gte: startDate },
            },
            include: {
                user: {
                    select: {
                        id: true,
                        firstName: true,
                        lastName: true,
                        employeeCode: true,
                        salary: true,
                    },
                },
            },
        });

        const leaveDeductions = [];
        let totalSickDeduction = 0;
        let totalUnpaidDeduction = 0;

        for (const leave of leaves) {
            const user = leave.user;
            if (!user) continue;

            const baseSalary = Number(user.salary || 0);
            // ✅ FIX: استخدام daysInPeriod المحسوب بدل 30 الثابتة
            const dailyRate = baseSalary / daysInPeriod;

            const sickUnpaid = Number((leave as any).unpaidDays || 0);
            const sickPartial = Number((leave as any).partialPayDays || 0);
            // حساب أيام الإجازة من تاريخ البداية والنهاية
            const startDate = new Date(leave.startDate);
            const leaveEndDate = new Date(leave.endDate);
            const totalDays = Math.ceil((leaveEndDate.getTime() - startDate.getTime()) / (1000 * 60 * 60 * 24)) + 1;

            let deductionAmount = 0;
            let deductionType = '';
            let deductionDetails = '';

            if (leave.type === 'SICK') {
                // خصم الإجازة المرضية
                if (sickUnpaid > 0) {
                    deductionAmount += sickUnpaid * dailyRate;
                    deductionDetails += `${sickUnpaid} يوم بدون أجر`;
                }
                if (sickPartial > 0) {
                    deductionAmount += (sickPartial * dailyRate * 0.25); // خصم 25% (أجر 75%)
                    deductionDetails += deductionDetails ? ` + ${sickPartial} يوم (75% أجر)` : `${sickPartial} يوم (75% أجر)`;
                }
                deductionType = 'SICK_LEAVE';
                totalSickDeduction += deductionAmount;
            } else if (leave.type === 'UNPAID') {
                // خصم الإجازة بدون راتب
                deductionAmount = totalDays * dailyRate;
                deductionType = 'UNPAID_LEAVE';
                deductionDetails = `${totalDays} يوم بدون راتب`;
                totalUnpaidDeduction += deductionAmount;
            }

            if (deductionAmount > 0) {
                leaveDeductions.push({
                    employeeId: user.id,
                    employeeName: `${user.firstName} ${user.lastName}`,
                    employeeCode: user.employeeCode,
                    leaveId: leave.id,
                    leaveType: leave.type,
                    deductionType,
                    startDate: leave.startDate,
                    endDate: leave.endDate,
                    totalDays,
                    deductionAmount: Math.round(deductionAmount * 100) / 100,
                    deductionDetails,
                    status: 'CALCULATED',
                });
            }
        }

        return {
            period: period ? {
                id: period.id,
                month: period.month,
                year: period.year,
            } : null,
            leaveDeductions,
            totals: {
                totalSickDeduction: Math.round(totalSickDeduction * 100) / 100,
                totalUnpaidDeduction: Math.round(totalUnpaidDeduction * 100) / 100,
                totalAmount: Math.round((totalSickDeduction + totalUnpaidDeduction) * 100) / 100,
                count: leaveDeductions.length,
            },
        };
    }

    /**
     * 🏛️ جلب معاينة التأمينات الاجتماعية (GOSI) للفترة الحالية
     * للمعلومات فقط - غير قابل للتعديل
     */
    async getGosiPreview(companyId: string, periodId?: string) {
        this.logger.log(`🏛️ Getting GOSI preview for company: ${companyId}`);

        // جلب الفترة الحالية
        let period: any;
        if (periodId) {
            period = await this.prisma.payrollPeriod.findFirst({
                where: { id: periodId, companyId },
            });
        } else {
            period = await this.prisma.payrollPeriod.findFirst({
                where: { companyId, status: { in: ['DRAFT', 'INPUTS_COLLECTED', 'CALCULATED', 'HR_REVIEWED', 'FINANCE_APPROVED'] } },
                orderBy: { startDate: 'desc' },
            });
        }

        if (!period) {
            return {
                period: null,
                gosiDeductions: [],
                totals: { totalEmployeeShare: 0, totalEmployerShare: 0, totalGosi: 0, count: 0 },
            };
        }

        // جلب إعدادات GOSI للشركة
        const gosiConfig = await (this.prisma as any).gosiConfig?.findFirst?.({
            where: { companyId, isActive: true },
        });

        const employeeRate = Number(gosiConfig?.employeeRate || 9.75) / 100;
        const employerRate = Number(gosiConfig?.employerRate || 11.75) / 100;

        // جلب الموظفين النشطين
        const employees = await this.prisma.user.findMany({
            where: {
                companyId,
                status: 'ACTIVE',
                role: { not: 'ADMIN' },
            },
            select: {
                id: true,
                firstName: true,
                lastName: true,
                employeeCode: true,
                salary: true,
            },
        });

        const gosiDeductions = [];
        let totalEmployeeShare = 0;
        let totalEmployerShare = 0;

        for (const emp of employees) {
            const baseSalary = Number(emp.salary || 0);
            // Note: housingAllowance is in EmploymentContract, using salary only for now
            const gosiBase = Math.min(baseSalary, 45000); // الحد الأقصى 45,000

            const employeeShare = gosiBase * employeeRate;
            const employerShare = gosiBase * employerRate;

            if (employeeShare > 0) {
                gosiDeductions.push({
                    employeeId: emp.id,
                    employeeName: `${emp.firstName} ${emp.lastName}`,
                    employeeCode: emp.employeeCode,
                    gosiBase: Math.round(gosiBase * 100) / 100,
                    employeeShare: Math.round(employeeShare * 100) / 100,
                    employerShare: Math.round(employerShare * 100) / 100,
                    employeeRate: employeeRate * 100,
                    employerRate: employerRate * 100,
                    status: 'CALCULATED',
                });

                totalEmployeeShare += employeeShare;
                totalEmployerShare += employerShare;
            }
        }

        return {
            period: period ? {
                id: period.id,
                month: period.month,
                year: period.year,
            } : null,
            gosiDeductions,
            gosiConfig: gosiConfig ? {
                employeeRate: employeeRate * 100,
                employerRate: employerRate * 100,
            } : null,
            totals: {
                totalEmployeeShare: Math.round(totalEmployeeShare * 100) / 100,
                totalEmployerShare: Math.round(totalEmployerShare * 100) / 100,
                totalGosi: Math.round((totalEmployeeShare + totalEmployerShare) * 100) / 100,
                count: gosiDeductions.length,
            },
        };
    }

    // ==================== إجراءات اعتماد الخصومات ====================

    /**
     * ❌ إلغاء خصم حضور (رفض الخصم كلياً)
     * ينشئ PayrollAdjustment من نوع WAIVE_DEDUCTION
     */
    async waiveDeduction(dto: WaiveDeductionDto, userId: string, companyId: string) {
        this.logger.log(`❌ Waiving ${dto.deductionType} deduction for employee: ${dto.employeeId}`);

        // التحقق من الموظف
        const employee = await this.prisma.user.findFirst({
            where: { id: dto.employeeId, companyId },
            select: { id: true, firstName: true, lastName: true, employeeCode: true },
        });

        if (!employee) {
            throw new NotFoundException('الموظف غير موجود');
        }

        // جلب أو إنشاء الفترة الحالية
        const now = new Date();

        // ✅ FIX: استخدام findOrCreateCurrentPeriod() كـ fallback بدلاً من البحث بالشهر
        let period = dto.periodId
            ? await this.prisma.payrollPeriod.findFirst({ where: { id: dto.periodId, companyId } })
            : await this.findOrCreateCurrentPeriod(companyId);



        // إنشاء التسوية (إلغاء كامل للخصم)
        const adjustment = await this.prisma.payrollAdjustment.create({
            data: {
                adjustmentType: 'WAIVE_DEDUCTION',
                originalDeductionType: dto.deductionType === 'LATE' ? 'LATE_DEDUCTION' :
                    dto.deductionType === 'ABSENCE' ? 'ABSENCE_DEDUCTION' : 'EARLY_DEPARTURE',
                originalAmount: dto.originalAmount,
                adjustedAmount: 0, // تم إلغاء الخصم بالكامل
                leaveDaysDeducted: 0,
                value: dto.originalAmount, // مبلغ الإلغاء
                reason: dto.reason,
                notes: `إلغاء خصم ${dto.deductionType} بمبلغ ${dto.originalAmount} ر.س`,
                status: 'POSTED', // معتمد تلقائياً
                approvedAt: now,
                payrollPeriod: { connect: { id: period.id } },
                employee: { connect: { id: dto.employeeId } },
                company: { connect: { id: companyId } },
                createdBy: { connect: { id: userId } },
                approvedBy: { connect: { id: userId } },
            },
        });

        this.logger.log(`✅ Created waive adjustment: ${adjustment.id}`);

        return {
            success: true,
            message: `تم إلغاء خصم ${dto.deductionType} بنجاح`,
            adjustment,
            employee: `${employee.firstName} ${employee.lastName}`,
            waivedAmount: dto.originalAmount,
        };
    }

    /**
     * ✏️ تعديل مبلغ الخصم (تخفيض جزئي)
     * ينشئ PayrollAdjustment من نوع WAIVE_DEDUCTION بالفرق
     */
    async modifyDeduction(dto: ModifyDeductionDto, userId: string, companyId: string) {
        this.logger.log(`✏️ Modifying ${dto.deductionType} deduction for employee: ${dto.employeeId}`);

        if (dto.newAmount >= dto.originalAmount) {
            throw new BadRequestException('المبلغ الجديد يجب أن يكون أقل من المبلغ الأصلي');
        }

        if (dto.newAmount < 0) {
            throw new BadRequestException('المبلغ يجب أن يكون أكبر من أو يساوي صفر');
        }

        const employee = await this.prisma.user.findFirst({
            where: { id: dto.employeeId, companyId },
            select: { id: true, firstName: true, lastName: true },
        });

        if (!employee) {
            throw new NotFoundException('الموظف غير موجود');
        }


        const now = new Date();

        // ✅ FIX: استخدام findOrCreateCurrentPeriod() كـ fallback بدلاً من البحث بالشهر
        let period = dto.periodId
            ? await this.prisma.payrollPeriod.findFirst({ where: { id: dto.periodId, companyId } })
            : await this.findOrCreateCurrentPeriod(companyId);

        this.logger.log(`📅 Using period: ${period.id} (${period.month}/${period.year})`);


        const reduction = dto.originalAmount - dto.newAmount;

        const adjustment = await this.prisma.payrollAdjustment.create({
            data: {
                adjustmentType: 'WAIVE_DEDUCTION',
                originalDeductionType: dto.deductionType === 'LATE' ? 'LATE_DEDUCTION' :
                    dto.deductionType === 'ABSENCE' ? 'ABSENCE_DEDUCTION' : 'EARLY_DEPARTURE',
                originalAmount: dto.originalAmount,
                adjustedAmount: dto.newAmount, // المبلغ بعد التخفيض
                leaveDaysDeducted: 0,
                value: reduction, // مبلغ التخفيض
                reason: dto.reason,
                notes: `تخفيض خصم ${dto.deductionType} من ${dto.originalAmount} إلى ${dto.newAmount} ر.س`,
                status: 'POSTED',
                approvedAt: now,
                payrollPeriod: { connect: { id: period.id } },
                employee: { connect: { id: dto.employeeId } },
                company: { connect: { id: companyId } },
                createdBy: { connect: { id: userId } },
                approvedBy: { connect: { id: userId } },
            },
        });

        this.logger.log(`✅ Created modify adjustment: ${adjustment.id}`);

        return {
            success: true,
            message: `تم تعديل مبلغ الخصم من ${dto.originalAmount} إلى ${dto.newAmount} ر.س`,
            adjustment,
            employee: `${employee.firstName} ${employee.lastName}`,
            originalAmount: dto.originalAmount,
            newAmount: dto.newAmount,
            reduction,
        };
    }

    /**
     * 🔄 تحويل الخصم لإجازة
     * ينشئ PayrollAdjustment من نوع CONVERT_TO_LEAVE + يخصم من رصيد الإجازات
     */
    async convertDeductionToLeave(dto: ConvertToLeaveDto, userId: string, companyId: string) {
        this.logger.log(`🔄 Converting ${dto.deductionType} deduction to leave for employee: ${dto.employeeId}`);

        if (dto.leaveDays <= 0) {
            throw new BadRequestException('عدد أيام الإجازة يجب أن يكون أكبر من صفر');
        }

        const employee = await this.prisma.user.findFirst({
            where: { id: dto.employeeId, companyId },
            select: { id: true, firstName: true, lastName: true, remainingLeaveDays: true },
        });

        if (!employee) {
            throw new NotFoundException('الموظف غير موجود');
        }

        // التحقق من رصيد الإجازات
        if (employee.remainingLeaveDays < dto.leaveDays) {
            throw new BadRequestException(
                `رصيد الإجازات غير كافي. الرصيد: ${employee.remainingLeaveDays} يوم، المطلوب: ${dto.leaveDays} يوم`
            );
        }

        const now = new Date();

        // ✅ FIX: استخدام findOrCreateCurrentPeriod() كـ fallback بدلاً من البحث بالشهر
        let period = dto.periodId
            ? await this.prisma.payrollPeriod.findFirst({ where: { id: dto.periodId, companyId } })
            : await this.findOrCreateCurrentPeriod(companyId);



        // Transaction: إنشاء التسوية + خصم الإجازات
        const result = await this.prisma.$transaction(async (tx) => {
            // إنشاء التسوية
            const adjustment = await tx.payrollAdjustment.create({
                data: {
                    adjustmentType: 'CONVERT_TO_LEAVE',
                    originalDeductionType: dto.deductionType === 'LATE' ? 'LATE_DEDUCTION' :
                        dto.deductionType === 'ABSENCE' ? 'ABSENCE_DEDUCTION' : 'EARLY_DEPARTURE',
                    originalAmount: dto.originalAmount,
                    adjustedAmount: 0, // لا يوجد خصم نقدي
                    leaveDaysDeducted: dto.leaveDays,
                    value: dto.originalAmount,
                    reason: dto.reason,
                    notes: `تحويل خصم ${dto.deductionType} بمبلغ ${dto.originalAmount} ر.س إلى ${dto.leaveDays} يوم إجازة ${dto.leaveType}`,
                    status: 'POSTED',
                    approvedAt: now,
                    payrollPeriod: { connect: { id: period!.id } },
                    employee: { connect: { id: dto.employeeId } },
                    company: { connect: { id: companyId } },
                    createdBy: { connect: { id: userId } },
                    approvedBy: { connect: { id: userId } },
                },
            });

            // خصم أيام الإجازة من رصيد الموظف
            await tx.user.update({
                where: { id: dto.employeeId },
                data: {
                    usedLeaveDays: { increment: dto.leaveDays },
                    remainingLeaveDays: { decrement: dto.leaveDays },
                },
            });

            return adjustment;
        });

        this.logger.log(`✅ Created convert-to-leave adjustment: ${result.id}`);

        return {
            success: true,
            message: `تم تحويل الخصم إلى ${dto.leaveDays} يوم إجازة بنجاح`,
            adjustment: result,
            employee: `${employee.firstName} ${employee.lastName}`,
            leaveDaysDeducted: dto.leaveDays,
            leaveType: dto.leaveType,
            remainingLeaveBalance: employee.remainingLeaveDays - dto.leaveDays,
        };
    }

    /**
     * ⚖️ جلب معاينة خصومات الجزاءات التأديبية
     */
    async getDisciplinaryDeductionsPreview(companyId: string, periodId: string) {
        this.logger.log(`⚖️ Getting disciplinary deductions preview for company: ${companyId}, period: ${periodId}`);
        // TODO: Fix DeductionType enum mismatch - temporarily returning empty array
        return [];
    }

    /**
     * 📦 جلب معاينة خصومات العهد
     */
    async getCustodyDeductionsPreview(companyId: string, periodId: string) {
        this.logger.log(`📦 Getting custody deductions preview for company: ${companyId}, period: ${periodId}`);
        // TODO: Fix DeductionType enum mismatch - temporarily returning empty array
        return [];
    }
}

/**
 * DTO للخصم/المكافأة الفورية
 */
export interface InstantAdjustmentDto {
    employeeId: string;
    type: 'DEDUCTION' | 'ADDITION';
    amount: number;
    reason: string;
    notes?: string;
    autoApprove?: boolean; // إذا كان المدير نفسه يعتمد تلقائياً
}

/**
 * DTO لإلغاء خصم الحضور
 */
export interface WaiveDeductionDto {
    employeeId: string;
    deductionType: 'LATE' | 'ABSENCE' | 'EARLY_DEPARTURE';
    originalAmount: number;
    reason: string;
    periodId?: string;
}

/**
 * DTO لتعديل مبلغ الخصم
 */
export interface ModifyDeductionDto {
    employeeId: string;
    deductionType: 'LATE' | 'ABSENCE' | 'EARLY_DEPARTURE';
    originalAmount: number;
    newAmount: number;
    reason: string;
    periodId?: string;
}

/**
 * DTO لتحويل الخصم لإجازة
 */
export interface ConvertToLeaveDto {
    employeeId: string;
    deductionType: 'LATE' | 'ABSENCE' | 'EARLY_DEPARTURE';
    originalAmount: number;
    leaveDays: number;
    leaveType: string;
    reason: string;
    periodId?: string;
}
