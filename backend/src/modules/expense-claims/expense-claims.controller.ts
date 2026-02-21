import {
    Controller,
    Get,
    Post,
    Put,
    Delete,
    Body,
    Param,
    Query,
    UseGuards,
    Request,
} from '@nestjs/common';
import { ApiTags, ApiOperation, ApiBearerAuth, ApiQuery } from '@nestjs/swagger';
import { JwtAuthGuard } from '../auth/guards/jwt-auth.guard';
import { RolesGuard } from '../auth/guards/roles.guard';
import { Roles } from '../auth/decorators/roles.decorator';
import { ExpenseClaimsService } from './expense-claims.service';
import {
    CreateExpenseCategoryDto,
    CreateExpenseClaimDto,
    ManagerDecisionDto,
    HRDecisionDto,
    FinanceDecisionDto,
    MarkAsPaidDto,
} from './dto/expense-claims.dto';
import { Role } from '@prisma/client';

@ApiTags('Expense Claims - مطالبات المصاريف')
@ApiBearerAuth()
@UseGuards(JwtAuthGuard, RolesGuard)
@Controller('expense-claims')
export class ExpenseClaimsController {
    constructor(private readonly expenseClaimsService: ExpenseClaimsService) { }

    // ==================== فئات المصاريف (Admin/HR) ====================

    @Post('categories')
    @Roles(Role.ADMIN, Role.HR)
    @ApiOperation({ summary: 'إنشاء فئة مصاريف جديدة' })
    async createCategory(@Request() req, @Body() dto: CreateExpenseCategoryDto) {
        return this.expenseClaimsService.createCategory(req.user.companyId, dto);
    }

    @Get('categories')
    @ApiOperation({ summary: 'جلب فئات المصاريف' })
    @ApiQuery({ name: 'includeInactive', required: false, type: Boolean })
    async getCategories(@Request() req, @Query('includeInactive') includeInactive?: string) {
        return this.expenseClaimsService.getCategories(
            req.user.companyId,
            includeInactive === 'true',
        );
    }

    @Put('categories/:id')
    @Roles(Role.ADMIN, Role.HR)
    @ApiOperation({ summary: 'تحديث فئة مصاريف' })
    async updateCategory(
        @Request() req,
        @Param('id') categoryId: string,
        @Body() dto: Partial<CreateExpenseCategoryDto>,
    ) {
        return this.expenseClaimsService.updateCategory(categoryId, req.user.companyId, dto);
    }

    @Delete('categories/:id')
    @Roles(Role.ADMIN, Role.HR)
    @ApiOperation({ summary: 'حذف فئة مصاريف (Soft Delete)' })
    async deleteCategory(@Request() req, @Param('id') categoryId: string) {
        return this.expenseClaimsService.deleteCategory(categoryId, req.user.companyId);
    }

    // ==================== مطالبات الموظف ====================

    @Post()
    @ApiOperation({ summary: 'إنشاء مطالبة مصاريف جديدة' })
    async createClaim(@Request() req, @Body() dto: CreateExpenseClaimDto) {
        return this.expenseClaimsService.createClaim(req.user.id, req.user.companyId, dto);
    }

    @Post(':id/submit')
    @ApiOperation({ summary: 'تقديم المطالبة للموافقة' })
    async submitClaim(@Request() req, @Param('id') claimId: string) {
        return this.expenseClaimsService.submitClaim(claimId, req.user.id, req.user.companyId);
    }

    @Get('my-requests')
    @ApiOperation({ summary: 'جلب مطالباتي' })
    async getMyRequests(@Request() req) {
        return this.expenseClaimsService.getMyRequests(req.user.id, req.user.companyId);
    }

    // ==================== صندوق المدير ====================

    @Get('inbox/manager')
    @Roles(Role.MANAGER, Role.ADMIN)
    @ApiOperation({ summary: 'صندوق المدير - المطالبات المعلقة' })
    async getManagerInbox(@Request() req) {
        return this.expenseClaimsService.getManagerInbox(req.user.id, req.user.companyId);
    }

    @Post(':id/manager-decision')
    @Roles(Role.MANAGER, Role.ADMIN)
    @ApiOperation({ summary: 'قرار المدير على المطالبة' })
    async managerDecision(
        @Request() req,
        @Param('id') claimId: string,
        @Body() dto: ManagerDecisionDto,
    ) {
        return this.expenseClaimsService.managerDecision(
            claimId,
            req.user.companyId,
            req.user.id,
            dto,
        );
    }

    // ==================== صندوق HR ====================

    @Get('inbox/hr')
    @Roles(Role.HR, Role.ADMIN)
    @ApiOperation({ summary: 'صندوق HR - المطالبات المعلقة' })
    async getHRInbox(@Request() req) {
        return this.expenseClaimsService.getHRInbox(req.user.id, req.user.companyId);
    }

    @Post(':id/hr-decision')
    @Roles(Role.HR, Role.ADMIN)
    @ApiOperation({ summary: 'قرار HR على المطالبة' })
    async hrDecision(
        @Request() req,
        @Param('id') claimId: string,
        @Body() dto: HRDecisionDto,
    ) {
        return this.expenseClaimsService.hrDecision(claimId, req.user.companyId, req.user.id, dto);
    }

    // ==================== صندوق المالية ====================

    @Get('inbox/finance')
    @Roles(Role.ADMIN)
    @ApiOperation({ summary: 'صندوق المالية - المطالبات المعلقة' })
    async getFinanceInbox(@Request() req) {
        return this.expenseClaimsService.getFinanceInbox(req.user.id, req.user.companyId);
    }

    @Post(':id/finance-decision')
    @Roles(Role.ADMIN)
    @ApiOperation({ summary: 'قرار المالية على المطالبة' })
    async financeDecision(
        @Request() req,
        @Param('id') claimId: string,
        @Body() dto: FinanceDecisionDto,
    ) {
        return this.expenseClaimsService.financeDecision(
            claimId,
            req.user.companyId,
            req.user.id,
            dto,
        );
    }

    @Post(':id/mark-paid')
    @Roles(Role.ADMIN)
    @ApiOperation({ summary: 'تسجيل الدفع' })
    async markAsPaid(
        @Request() req,
        @Param('id') claimId: string,
        @Body() dto: MarkAsPaidDto,
    ) {
        return this.expenseClaimsService.markAsPaid(claimId, req.user.companyId, req.user.id, dto);
    }

    // ==================== الإحصائيات ====================

    @Get('stats/overview')
    @Roles(Role.ADMIN, Role.HR)
    @ApiOperation({ summary: 'إحصائيات مطالبات المصاريف' })
    @ApiQuery({ name: 'startDate', required: false })
    @ApiQuery({ name: 'endDate', required: false })
    async getStats(
        @Request() req,
        @Query('startDate') startDate?: string,
        @Query('endDate') endDate?: string,
    ) {
        return this.expenseClaimsService.getStats(
            req.user.companyId,
            startDate ? new Date(startDate) : undefined,
            endDate ? new Date(endDate) : undefined,
        );
    }

    // ==================== تفاصيل مطالبة (يجب أن يكون آخر GET route) ====================

    @Get(':id')
    @ApiOperation({ summary: 'تفاصيل مطالبة' })
    async getRequestDetails(@Request() req, @Param('id') claimId: string) {
        return this.expenseClaimsService.getRequestDetails(claimId, req.user.companyId, req.user.id);
    }
}
