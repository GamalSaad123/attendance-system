import { Injectable, NotFoundException, ForbiddenException, BadRequestException } from '@nestjs/common';
import { PrismaService } from '../../common/prisma/prisma.service';
import { NotificationsService } from '../notifications/notifications.service';
import {
    CreateExpenseCategoryDto,
    CreateExpenseClaimDto,
    ManagerDecisionDto,
    HRDecisionDto,
    FinanceDecisionDto,
    MarkAsPaidDto
} from './dto/expense-claims.dto';
import { ApprovalDecision, ExpenseClaimStatus, NotificationType } from '@prisma/client';

@Injectable()
export class ExpenseClaimsService {
    constructor(
        private prisma: PrismaService,
        private notificationsService: NotificationsService,
    ) { }

    // ==================== فئات المصاريف ====================

    async createCategory(companyId: string, dto: CreateExpenseCategoryDto) {
        return this.prisma.expenseCategory.create({
            data: {
                companyId,
                ...dto,
            },
        });
    }

    async getCategories(companyId: string, includeInactive = false) {
        return this.prisma.expenseCategory.findMany({
            where: {
                companyId,
                ...(includeInactive ? {} : { isActive: true }),
            },
            orderBy: { name: 'asc' },
        });
    }

    async updateCategory(categoryId: string, companyId: string, dto: Partial<CreateExpenseCategoryDto>) {
        const category = await this.prisma.expenseCategory.findFirst({
            where: { id: categoryId, companyId },
        });
        if (!category) throw new NotFoundException('الفئة غير موجودة');

        return this.prisma.expenseCategory.update({
            where: { id: categoryId },
            data: dto,
        });
    }

    async deleteCategory(categoryId: string, companyId: string) {
        const category = await this.prisma.expenseCategory.findFirst({
            where: { id: categoryId, companyId },
        });
        if (!category) throw new NotFoundException('الفئة غير موجودة');

        // Soft delete
        return this.prisma.expenseCategory.update({
            where: { id: categoryId },
            data: { isActive: false },
        });
    }

    // ==================== مطالبات المصاريف ====================

    async createClaim(employeeId: string, companyId: string, dto: CreateExpenseClaimDto) {
        // التحقق من الفئة إن وجدت
        if (dto.categoryId) {
            const category = await this.prisma.expenseCategory.findFirst({
                where: { id: dto.categoryId, companyId, isActive: true },
            });
            if (!category) throw new NotFoundException('فئة المصروف غير موجودة');

            // التحقق من الحد الأقصى
            if (category.maxAmount && dto.amount > Number(category.maxAmount)) {
                throw new BadRequestException(`المبلغ يتجاوز الحد الأقصى للفئة (${category.maxAmount} ريال)`);
            }
        }

        return this.prisma.expenseClaim.create({
            data: {
                companyId,
                employeeId,
                categoryId: dto.categoryId,
                amount: dto.amount,
                currency: dto.currency || 'SAR',
                description: dto.description,
                expenseDate: new Date(dto.expenseDate),
                receipts: dto.receipts,
                status: ExpenseClaimStatus.DRAFT,
                // Relations حقيقية (IDs)
                costCenterId: dto.costCenterId,
                projectId: dto.projectId,
                advanceId: dto.advanceId,
                taxAmount: dto.taxAmount,
                taxRate: dto.taxRate,
            },
            include: {
                category: true,
                employee: {
                    select: { id: true, firstName: true, lastName: true, email: true },
                },
            },
        });
    }

    async submitClaim(claimId: string, employeeId: string, companyId: string) {
        const claim = await this.prisma.expenseClaim.findFirst({
            where: { id: claimId, employeeId, companyId },
            include: { employee: true },
        });

        if (!claim) throw new NotFoundException('المطالبة غير موجودة');
        if (claim.status !== ExpenseClaimStatus.DRAFT) {
            throw new BadRequestException('لا يمكن تقديم هذه المطالبة');
        }

        // الحصول على المدير المباشر
        const employee = await this.prisma.user.findUnique({
            where: { id: employeeId },
            select: { managerId: true },
        });

        const updatedClaim = await this.prisma.expenseClaim.update({
            where: { id: claimId },
            data: { status: ExpenseClaimStatus.PENDING_MANAGER },
        });

        // إرسال إشعار للمدير
        if (employee?.managerId) {
            await this.notificationsService.create({
                userId: employee.managerId,
                type: NotificationType.APPROVAL_REQUEST,
                title: 'طلب مطالبة مصاريف جديد',
                body: `قدم ${claim.employee.firstName} ${claim.employee.lastName} مطالبة مصاريف بقيمة ${claim.amount} ريال`,
                data: { claimId },
            });
        }

        return updatedClaim;
    }

    async getMyRequests(employeeId: string, companyId: string) {
        return this.prisma.expenseClaim.findMany({
            where: { employeeId, companyId },
            include: {
                category: true,
            },
            orderBy: { createdAt: 'desc' },
        });
    }

    async getRequestDetails(claimId: string, companyId: string, requesterId: string) {
        const claim = await this.prisma.expenseClaim.findFirst({
            where: { id: claimId, companyId },
            include: {
                category: true,
                employee: {
                    select: { id: true, firstName: true, lastName: true, email: true, employeeCode: true },
                },
                managerApprover: {
                    select: { id: true, firstName: true, lastName: true },
                },
                hrApprover: {
                    select: { id: true, firstName: true, lastName: true },
                },
                financeApprover: {
                    select: { id: true, firstName: true, lastName: true },
                },
            },
        });

        if (!claim) throw new NotFoundException('المطالبة غير موجودة');
        return claim;
    }

    // ==================== صندوق الموافقات ====================

    async getManagerInbox(managerId: string, companyId: string) {
        // البحث عن موظفي هذا المدير
        const subordinates = await this.prisma.user.findMany({
            where: { managerId, companyId },
            select: { id: true },
        });
        const subordinateIds = subordinates.map(s => s.id);

        return this.prisma.expenseClaim.findMany({
            where: {
                companyId,
                employeeId: { in: subordinateIds },
                status: ExpenseClaimStatus.PENDING_MANAGER,
            },
            include: {
                category: true,
                employee: {
                    select: { id: true, firstName: true, lastName: true, employeeCode: true },
                },
            },
            orderBy: { createdAt: 'asc' },
        });
    }

    async managerDecision(claimId: string, companyId: string, managerId: string, dto: ManagerDecisionDto) {
        const claim = await this.prisma.expenseClaim.findFirst({
            where: { id: claimId, companyId, status: ExpenseClaimStatus.PENDING_MANAGER },
            include: { employee: true },
        });

        if (!claim) throw new NotFoundException('المطالبة غير موجودة أو لا تنتظر موافقة المدير');

        // التحقق من أن المدير هو المدير المباشر للموظف
        if (claim.employee.managerId !== managerId) {
            throw new ForbiddenException('غير مصرح لك بمراجعة هذه المطالبة');
        }

        const newStatus = dto.decision === 'APPROVED'
            ? ExpenseClaimStatus.PENDING_HR
            : ExpenseClaimStatus.REJECTED;

        const updatedClaim = await this.prisma.expenseClaim.update({
            where: { id: claimId },
            data: {
                managerApproverId: managerId,
                managerDecision: dto.decision as ApprovalDecision,
                managerDecisionAt: new Date(),
                managerNotes: dto.notes,
                status: newStatus,
            },
        });

        // إشعار الموظف
        await this.notificationsService.create({
            userId: claim.employeeId,
            type: dto.decision === 'APPROVED' ? NotificationType.APPROVAL_UPDATE : NotificationType.REQUEST_REJECTED,
            title: dto.decision === 'APPROVED' ? 'تمت موافقة المدير' : 'تم رفض المطالبة',
            body: dto.decision === 'APPROVED'
                ? 'تمت موافقة المدير على مطالبة المصاريف وهي الآن في انتظار HR'
                : `تم رفض مطالبة المصاريف: ${dto.notes || 'لا يوجد سبب'}`,
            data: { claimId },
        });

        return updatedClaim;
    }

    async getHRInbox(hrId: string, companyId: string) {
        return this.prisma.expenseClaim.findMany({
            where: {
                companyId,
                status: ExpenseClaimStatus.PENDING_HR,
            },
            include: {
                category: true,
                employee: {
                    select: { id: true, firstName: true, lastName: true, employeeCode: true },
                },
                managerApprover: {
                    select: { id: true, firstName: true, lastName: true },
                },
            },
            orderBy: { managerDecisionAt: 'asc' },
        });
    }

    async hrDecision(claimId: string, companyId: string, hrId: string, dto: HRDecisionDto) {
        const claim = await this.prisma.expenseClaim.findFirst({
            where: { id: claimId, companyId, status: ExpenseClaimStatus.PENDING_HR },
        });

        if (!claim) throw new NotFoundException('المطالبة غير موجودة أو لا تنتظر موافقة HR');

        const newStatus = dto.decision === 'APPROVED'
            ? ExpenseClaimStatus.PENDING_FINANCE
            : ExpenseClaimStatus.REJECTED;

        const updatedClaim = await this.prisma.expenseClaim.update({
            where: { id: claimId },
            data: {
                hrApproverId: hrId,
                hrDecision: dto.decision as ApprovalDecision,
                hrDecisionAt: new Date(),
                hrNotes: dto.notes,
                status: newStatus,
            },
        });

        // إشعار الموظف
        await this.notificationsService.create({
            userId: claim.employeeId,
            type: dto.decision === 'APPROVED' ? NotificationType.APPROVAL_UPDATE : NotificationType.REQUEST_REJECTED,
            title: dto.decision === 'APPROVED' ? 'تمت موافقة HR' : 'تم رفض المطالبة من HR',
            body: dto.decision === 'APPROVED'
                ? 'تمت موافقة HR على مطالبة المصاريف وهي الآن في انتظار المالية'
                : `تم رفض مطالبة المصاريف: ${dto.notes || 'لا يوجد سبب'}`,
            data: { claimId },
        });

        return updatedClaim;
    }

    async getFinanceInbox(financeId: string, companyId: string) {
        return this.prisma.expenseClaim.findMany({
            where: {
                companyId,
                status: ExpenseClaimStatus.PENDING_FINANCE,
            },
            include: {
                category: true,
                employee: {
                    select: { id: true, firstName: true, lastName: true, employeeCode: true },
                },
                managerApprover: {
                    select: { id: true, firstName: true, lastName: true },
                },
                hrApprover: {
                    select: { id: true, firstName: true, lastName: true },
                },
            },
            orderBy: { hrDecisionAt: 'asc' },
        });
    }

    async financeDecision(claimId: string, companyId: string, financeId: string, dto: FinanceDecisionDto) {
        const claim = await this.prisma.expenseClaim.findFirst({
            where: { id: claimId, companyId, status: ExpenseClaimStatus.PENDING_FINANCE },
            include: {
                advance: true,  // جلب السلفة المرتبطة
                project: true,  // جلب المشروع المرتبط
            },
        });

        if (!claim) throw new NotFoundException('المطالبة غير موجودة أو لا تنتظر موافقة المالية');

        const newStatus = dto.decision === 'APPROVED'
            ? ExpenseClaimStatus.APPROVED
            : ExpenseClaimStatus.REJECTED;

        const approvedAmount = dto.approvedAmount || Number(claim.amount);

        // استخدام transaction لضمان التكامل
        const result = await this.prisma.$transaction(async (tx) => {
            // 1. تحديث المطالبة
            const updatedClaim = await tx.expenseClaim.update({
                where: { id: claimId },
                data: {
                    financeApproverId: financeId,
                    financeDecision: dto.decision as ApprovalDecision,
                    financeDecisionAt: new Date(),
                    financeNotes: dto.notes,
                    approvedAmount,
                    status: newStatus,
                },
            });

            // 2. إذا موافقة ومرتبطة بسلفة → خصم من السلفة
            if (dto.decision === 'APPROVED' && claim.advanceId && claim.advance) {
                await tx.loanPayment.create({
                    data: {
                        advanceId: claim.advanceId,
                        amount: approvedAmount,
                        paymentDate: new Date(),
                        paymentType: 'EXPENSE_CLAIM_DEDUCTION',
                        notes: `خصم من مطالبة مصاريف #${claimId}`,
                    },
                });
            }

            // 3. إذا موافقة ومرتبطة بمشروع → تحديث ميزانية المشروع
            if (dto.decision === 'APPROVED' && claim.projectId) {
                await tx.project.update({
                    where: { id: claim.projectId },
                    data: {
                        actualBudget: {
                            increment: approvedAmount,
                        },
                    },
                });
            }

            return updatedClaim;
        });

        // إشعار الموظف
        await this.notificationsService.create({
            userId: claim.employeeId,
            type: dto.decision === 'APPROVED' ? NotificationType.REQUEST_APPROVED : NotificationType.REQUEST_REJECTED,
            title: dto.decision === 'APPROVED' ? 'تمت الموافقة على مطالبة المصاريف!' : 'تم رفض المطالبة',
            body: dto.decision === 'APPROVED'
                ? `تمت الموافقة على مطالبة المصاريف بقيمة ${approvedAmount} ريال`
                : `تم رفض مطالبة المصاريف: ${dto.notes || 'لا يوجد سبب'}`,
            data: { claimId },
        });

        return result;
    }

    async markAsPaid(claimId: string, companyId: string, paidBy: string, dto: MarkAsPaidDto) {
        const claim = await this.prisma.expenseClaim.findFirst({
            where: { id: claimId, companyId, status: ExpenseClaimStatus.APPROVED },
        });

        if (!claim) throw new NotFoundException('المطالبة غير موجودة أو غير معتمدة');

        const updatedClaim = await this.prisma.expenseClaim.update({
            where: { id: claimId },
            data: {
                status: ExpenseClaimStatus.PAID,
                paidAt: new Date(),
                paidBy,
                paymentMethod: dto.paymentMethod,
                paymentReference: dto.paymentReference,
            },
        });

        // إشعار الموظف
        await this.notificationsService.create({
            userId: claim.employeeId,
            type: NotificationType.INFO,
            title: 'تم صرف مطالبة المصاريف',
            body: `تم صرف مطالبة المصاريف بقيمة ${claim.approvedAmount || claim.amount} ريال`,
            data: { claimId },
        });

        return updatedClaim;
    }

    // ==================== الإحصائيات ====================

    async getStats(companyId: string, startDate?: Date, endDate?: Date) {
        const where: any = { companyId };
        if (startDate && endDate) {
            where.createdAt = { gte: startDate, lte: endDate };
        }

        const [total, pending, approved, rejected, paid, totalAmount] = await Promise.all([
            this.prisma.expenseClaim.count({ where }),
            this.prisma.expenseClaim.count({ where: { ...where, status: { in: [ExpenseClaimStatus.PENDING_MANAGER, ExpenseClaimStatus.PENDING_HR, ExpenseClaimStatus.PENDING_FINANCE] } } }),
            this.prisma.expenseClaim.count({ where: { ...where, status: ExpenseClaimStatus.APPROVED } }),
            this.prisma.expenseClaim.count({ where: { ...where, status: ExpenseClaimStatus.REJECTED } }),
            this.prisma.expenseClaim.count({ where: { ...where, status: ExpenseClaimStatus.PAID } }),
            this.prisma.expenseClaim.aggregate({
                where: { ...where, status: ExpenseClaimStatus.PAID },
                _sum: { approvedAmount: true },
            }),
        ]);

        return {
            total,
            pending,
            approved,
            rejected,
            paid,
            totalPaidAmount: totalAmount._sum.approvedAmount || 0,
        };
    }
}
