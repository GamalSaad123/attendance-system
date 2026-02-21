import { Controller, Get, Query, Request, UseGuards, Param } from '@nestjs/common';
import { ApiTags, ApiOperation, ApiResponse, ApiBearerAuth } from '@nestjs/swagger';
import { JwtAuthGuard } from '../../auth/guards/jwt-auth.guard';
import { RolesGuard } from '../../auth/guards/roles.guard';
import { Roles } from '../../auth/decorators/roles.decorator';
import { ExtendedReportsService } from '../services/extended-reports.service';
import {
    ExtendedReportQueryDto,
    AttendanceDetailedQueryDto,
    LateReportQueryDto,
    OvertimeReportQueryDto,
    PayrollReportQueryDto,
    LeaveReportQueryDto,
    EmployeeReportQueryDto,
    ContractExpiryQueryDto,
    CustodyReportQueryDto,
    DisciplinaryReportQueryDto,
} from '../dto/extended-report.dto';

@ApiTags('executive-reports')
@ApiBearerAuth()
@UseGuards(JwtAuthGuard)
@Controller('reports')
export class ExtendedReportsController {
    constructor(private readonly service: ExtendedReportsService) { }

    // ===================== REPORTS CATALOG =====================

    @Get('catalog')
    @ApiOperation({ summary: 'قائمة جميع التقارير المتاحة' })
    getCatalog() {
        return this.service.getReportsCatalog();
    }

    // ===================== ATTENDANCE REPORTS =====================

    @Get('attendance/daily')
    @ApiOperation({ summary: 'تقرير الحضور اليومي' })
    getDailyAttendance(@Request() req: any, @Query() query: AttendanceDetailedQueryDto) {
        return this.service.getDailyAttendance(req.user.companyId, query);
    }

    @Get('attendance/late-detailed')
    @ApiOperation({ summary: 'تقرير التأخيرات التفصيلي' })
    getLateDetails(@Request() req: any, @Query() query: LateReportQueryDto) {
        return this.service.getLateDetailsReport(req.user.companyId, query);
    }

    @Get('attendance/absence')
    @ApiOperation({ summary: 'تقرير الغياب' })
    getAbsence(@Request() req: any, @Query() query: ExtendedReportQueryDto) {
        return this.service.getAbsenceReport(req.user.companyId, query);
    }

    @Get('attendance/early-leave')
    @ApiOperation({ summary: 'تقرير الانصراف المبكر' })
    getEarlyLeave(@Request() req: any, @Query() query: ExtendedReportQueryDto) {
        return this.service.getEarlyLeaveReport(req.user.companyId, query);
    }

    @Get('attendance/overtime')
    @ApiOperation({ summary: 'تقرير العمل الإضافي' })
    getOvertime(@Request() req: any, @Query() query: OvertimeReportQueryDto) {
        return this.service.getOvertimeReport(req.user.companyId, query);
    }

    @Get('attendance/work-from-home')
    @ApiOperation({ summary: 'تقرير العمل من المنزل' })
    getWorkFromHome(@Request() req: any, @Query() query: ExtendedReportQueryDto) {
        return this.service.getWorkFromHomeReport(req.user.companyId, query);
    }

    @Get('attendance/by-branch')
    @ApiOperation({ summary: 'ملخص الحضور حسب الفرع' })
    getByBranch(@Request() req: any, @Query() query: ExtendedReportQueryDto) {
        return this.service.getAttendanceByBranch(req.user.companyId, query);
    }

    @Get('attendance/by-department')
    @ApiOperation({ summary: 'ملخص الحضور حسب القسم' })
    getByDepartment(@Request() req: any, @Query() query: ExtendedReportQueryDto) {
        return this.service.getAttendanceByDepartment(req.user.companyId, query);
    }

    @Get('attendance/compliance')
    @ApiOperation({ summary: 'تقرير الالتزام بالدوام' })
    getCompliance(@Request() req: any, @Query() query: ExtendedReportQueryDto) {
        return this.service.getComplianceReport(req.user.companyId, query);
    }

    @Get('attendance/suspicious')
    @ApiOperation({ summary: 'تقرير المحاولات المشبوهة' })
    getSuspicious(@Request() req: any, @Query() query: ExtendedReportQueryDto) {
        return this.service.getSuspiciousAttemptsReport(req.user.companyId, query);
    }

    // ===================== PAYROLL REPORTS =====================

    @Get('payroll/summary')
    @UseGuards(RolesGuard)
    @Roles('ADMIN', 'HR', 'FINANCE')
    @ApiOperation({ summary: 'ملخص الرواتب الشهري' })
    getPayrollSummary(@Request() req: any, @Query() query: PayrollReportQueryDto) {
        return this.service.getPayrollSummary(req.user.companyId, query);
    }

    @Get('payroll/gosi')
    @UseGuards(RolesGuard)
    @Roles('ADMIN', 'HR', 'FINANCE')
    @ApiOperation({ summary: 'تقرير التأمينات GOSI' })
    getGosi(@Request() req: any, @Query() query: PayrollReportQueryDto) {
        return this.service.getGosiReport(req.user.companyId, query);
    }

    @Get('payroll/advances')
    @UseGuards(RolesGuard)
    @Roles('ADMIN', 'HR', 'FINANCE')
    @ApiOperation({ summary: 'تقرير السلف والقروض' })
    getAdvances(@Request() req: any, @Query() query: ExtendedReportQueryDto) {
        return this.service.getAdvancesReport(req.user.companyId, query);
    }

    // ===================== HR REPORTS =====================

    @Get('hr/employees')
    @UseGuards(RolesGuard)
    @Roles('ADMIN', 'HR', 'MANAGER')
    @ApiOperation({ summary: 'سجل الموظفين' })
    getEmployees(@Request() req: any, @Query() query: EmployeeReportQueryDto) {
        return this.service.getEmployeeList(req.user.companyId, query);
    }

    @Get('hr/contract-expiry')
    @UseGuards(RolesGuard)
    @Roles('ADMIN', 'HR')
    @ApiOperation({ summary: 'انتهاء العقود' })
    getContractExpiry(@Request() req: any, @Query() query: ContractExpiryQueryDto) {
        return this.service.getContractExpiryReport(req.user.companyId, query);
    }

    @Get('hr/iqama-expiry')
    @UseGuards(RolesGuard)
    @Roles('ADMIN', 'HR')
    @ApiOperation({ summary: 'انتهاء الإقامات' })
    getIqamaExpiry(@Request() req: any, @Query() query: ContractExpiryQueryDto) {
        return this.service.getIqamaExpiryReport(req.user.companyId, query);
    }

    @Get('hr/nationalities')
    @UseGuards(RolesGuard)
    @Roles('ADMIN', 'HR')
    @ApiOperation({ summary: 'تحليل الجنسيات (السعودة)' })
    getNationalities(@Request() req: any) {
        return this.service.getNationalityAnalysis(req.user.companyId);
    }

    // ===================== LEAVE REPORTS =====================

    @Get('leaves/balance')
    @ApiOperation({ summary: 'رصيد الإجازات' })
    getLeaveBalance(@Request() req: any, @Query() query: LeaveReportQueryDto) {
        return this.service.getLeaveBalanceReport(req.user.companyId, query);
    }

    @Get('leaves/requests')
    @ApiOperation({ summary: 'طلبات الإجازات' })
    getLeaveRequests(@Request() req: any, @Query() query: LeaveReportQueryDto) {
        return this.service.getLeaveRequestsReport(req.user.companyId, query);
    }

    @Get('leaves/sick')
    @ApiOperation({ summary: 'الإجازات المرضية' })
    getSickLeaves(@Request() req: any, @Query() query: LeaveReportQueryDto) {
        return this.service.getSickLeavesReport(req.user.companyId, query);
    }

    @Get('leaves/by-type')
    @ApiOperation({ summary: 'الإجازات حسب النوع' })
    getLeavesByType(@Request() req: any, @Query() query: LeaveReportQueryDto) {
        return this.service.getLeavesByTypeReport(req.user.companyId, query);
    }

    // ===================== ADDITIONAL PAYROLL REPORTS =====================

    @Get('payroll/payslips')
    @UseGuards(RolesGuard)
    @Roles('ADMIN', 'FINANCE')
    @ApiOperation({ summary: 'تفاصيل قسائم الرواتب' })
    getPayslipDetails(@Request() req: any, @Query() query: PayrollReportQueryDto) {
        return this.service.getPayslipDetails(req.user.companyId, query);
    }

    @Get('payroll/late-deductions')
    @UseGuards(RolesGuard)
    @Roles('ADMIN', 'FINANCE')
    @ApiOperation({ summary: 'خصومات التأخير' })
    getLateDeductions(@Request() req: any, @Query() query: PayrollReportQueryDto) {
        return this.service.getLateDeductionsReport(req.user.companyId, query);
    }

    @Get('payroll/absence-deductions')
    @UseGuards(RolesGuard)
    @Roles('ADMIN', 'FINANCE')
    @ApiOperation({ summary: 'خصومات الغياب' })
    getAbsenceDeductions(@Request() req: any, @Query() query: PayrollReportQueryDto) {
        return this.service.getAbsenceDeductionsReport(req.user.companyId, query);
    }

    @Get('payroll/overtime-allowances')
    @UseGuards(RolesGuard)
    @Roles('ADMIN', 'FINANCE')
    @ApiOperation({ summary: 'بدلات العمل الإضافي' })
    getOvertimeAllowances(@Request() req: any, @Query() query: PayrollReportQueryDto) {
        return this.service.getOvertimeAllowancesReport(req.user.companyId, query);
    }

    // ===================== ADDITIONAL HR REPORTS =====================

    @Get('hr/new-hires')
    @UseGuards(RolesGuard)
    @Roles('ADMIN', 'HR')
    @ApiOperation({ summary: 'الموظفين الجدد' })
    getNewHires(@Request() req: any, @Query() query: EmployeeReportQueryDto) {
        return this.service.getNewHiresReport(req.user.companyId, query);
    }

    @Get('hr/distribution')
    @UseGuards(RolesGuard)
    @Roles('ADMIN', 'HR')
    @ApiOperation({ summary: 'توزيع الموظفين' })
    getEmployeeDistribution(@Request() req: any) {
        return this.service.getEmployeeDistribution(req.user.companyId);
    }

    @Get('hr/turnover')
    @UseGuards(RolesGuard)
    @Roles('ADMIN', 'HR')
    @ApiOperation({ summary: 'معدل دوران الموظفين' })
    getTurnover(@Request() req: any, @Query() query: ExtendedReportQueryDto) {
        return this.service.getTurnoverReport(req.user.companyId, query);
    }

    // ===================== CUSTODY REPORTS =====================

    @Get('custody/inventory')
    @UseGuards(RolesGuard)
    @Roles('ADMIN', 'HR', 'MANAGER')
    @ApiOperation({ summary: 'جرد العهد' })
    getCustodyInventory(@Request() req: any, @Query() query: CustodyReportQueryDto) {
        return this.service.getCustodyInventory(req.user.companyId, query);
    }

    @Get('custody/by-employee')
    @UseGuards(RolesGuard)
    @Roles('ADMIN', 'HR', 'MANAGER')
    @ApiOperation({ summary: 'العهد حسب الموظف' })
    getCustodyByEmployee(@Request() req: any, @Query() query: CustodyReportQueryDto) {
        return this.service.getCustodyByEmployee(req.user.companyId, query);
    }

    @Get('custody/returns')
    @UseGuards(RolesGuard)
    @Roles('ADMIN', 'HR', 'MANAGER')
    @ApiOperation({ summary: 'إرجاع العهد' })
    getCustodyReturns(@Request() req: any, @Query() query: CustodyReportQueryDto) {
        return this.service.getCustodyReturns(req.user.companyId, query);
    }

    @Get('custody/maintenance')
    @UseGuards(RolesGuard)
    @Roles('ADMIN', 'HR', 'MANAGER')
    @ApiOperation({ summary: 'العهد بحاجة للصيانة' })
    getCustodyMaintenance(@Request() req: any, @Query() query: CustodyReportQueryDto) {
        return this.service.getCustodyMaintenanceReport(req.user.companyId, query);
    }

    @Get('custody/value')
    @UseGuards(RolesGuard)
    @Roles('ADMIN', 'HR', 'MANAGER')
    @ApiOperation({ summary: 'قيمة الأصول' })
    getAssetValue(@Request() req: any, @Query() query: CustodyReportQueryDto) {
        return this.service.getAssetValueReport(req.user.companyId, query);
    }

    // ===================== ADDITIONAL PAYROLL REPORTS =====================

    @Get('payroll/wps')
    @UseGuards(RolesGuard)
    @Roles('ADMIN', 'FINANCE')
    @ApiOperation({ summary: 'تقرير WPS' })
    getWpsReport(@Request() req: any, @Query() query: PayrollReportQueryDto) {
        return this.service.getWpsReport(req.user.companyId, query);
    }

    @Get('payroll/raises')
    @UseGuards(RolesGuard)
    @Roles('ADMIN', 'FINANCE')
    @ApiOperation({ summary: 'تقرير الزيادات' })
    getRaisesReport(@Request() req: any, @Query() query: ExtendedReportQueryDto) {
        return this.service.getRaisesReport(req.user.companyId, query);
    }

    @Get('payroll/comparison')
    @UseGuards(RolesGuard)
    @Roles('ADMIN', 'FINANCE')
    @ApiOperation({ summary: 'مقارنة الرواتب' })
    getPayrollComparison(@Request() req: any, @Query() query: PayrollReportQueryDto) {
        return this.service.getPayrollComparison(req.user.companyId, query);
    }

    @Get('payroll/employee-cost')
    @UseGuards(RolesGuard)
    @Roles('ADMIN', 'FINANCE')
    @ApiOperation({ summary: 'تكلفة الموظف' })
    getEmployeeCost(@Request() req: any, @Query() query: PayrollReportQueryDto) {
        return this.service.getEmployeeCostReport(req.user.companyId, query);
    }

    @Get('payroll/retro')
    @UseGuards(RolesGuard)
    @Roles('ADMIN', 'FINANCE')
    @ApiOperation({ summary: 'التسويات بأثر رجعي' })
    getRetroPay(@Request() req: any, @Query() query: PayrollReportQueryDto) {
        return this.service.getRetroPayReport(req.user.companyId, query);
    }

    // ===================== ADDITIONAL LEAVE REPORTS =====================

    @Get('leaves/consumption')
    @ApiOperation({ summary: 'استهلاك الإجازات' })
    getLeaveConsumption(@Request() req: any, @Query() query: LeaveReportQueryDto) {
        return this.service.getLeaveConsumptionReport(req.user.companyId, query);
    }

    @Get('leaves/unjustified')
    @ApiOperation({ summary: 'الغياب غير المبرر' })
    getUnjustifiedAbsence(@Request() req: any, @Query() query: LeaveReportQueryDto) {
        return this.service.getUnjustifiedAbsenceReport(req.user.companyId, query);
    }

    @Get('leaves/carried-forward')
    @ApiOperation({ summary: 'الإجازات المتراكمة' })
    getCarriedForward(@Request() req: any, @Query() query: LeaveReportQueryDto) {
        return this.service.getCarriedForwardReport(req.user.companyId, query);
    }

    @Get('leaves/forecast')
    @ApiOperation({ summary: 'توقعات الإجازات' })
    getLeaveForecast(@Request() req: any, @Query() query: LeaveReportQueryDto) {
        return this.service.getLeaveForecastReport(req.user.companyId, query);
    }

    // ===================== ADDITIONAL HR REPORTS =====================

    @Get('hr/passport-expiry')
    @UseGuards(RolesGuard)
    @Roles('ADMIN', 'HR')
    @ApiOperation({ summary: 'انتهاء الجوازات' })
    getPassportExpiry(@Request() req: any, @Query() query: ContractExpiryQueryDto) {
        return this.service.getPassportExpiryReport(req.user.companyId, query);
    }

    @Get('hr/promotions')
    @UseGuards(RolesGuard)
    @Roles('ADMIN', 'HR')
    @ApiOperation({ summary: 'تقرير الترقيات' })
    getPromotions(@Request() req: any, @Query() query: ExtendedReportQueryDto) {
        return this.service.getPromotionsReport(req.user.companyId, query);
    }

    @Get('hr/demographics')
    @UseGuards(RolesGuard)
    @Roles('ADMIN', 'HR')
    @ApiOperation({ summary: 'التحليل الديموغرافي' })
    getDemographics(@Request() req: any) {
        return this.service.getDemographicsReport(req.user.companyId);
    }

    // ===================== DISCIPLINARY REPORTS =====================

    @Get('disciplinary/cases')
    @UseGuards(RolesGuard)
    @Roles('ADMIN', 'HR')
    @ApiOperation({ summary: 'القضايا التأديبية' })
    getDisciplinaryCases(@Request() req: any, @Query() query: DisciplinaryReportQueryDto) {
        return this.service.getDisciplinaryCases(req.user.companyId, query);
    }

    @Get('disciplinary/violations')
    @UseGuards(RolesGuard)
    @Roles('ADMIN', 'HR')
    @ApiOperation({ summary: 'المخالفات حسب النوع' })
    getViolationsByType(@Request() req: any, @Query() query: DisciplinaryReportQueryDto) {
        return this.service.getViolationsByType(req.user.companyId, query);
    }

    @Get('disciplinary/penalties')
    @UseGuards(RolesGuard)
    @Roles('ADMIN', 'HR')
    @ApiOperation({ summary: 'العقوبات المطبقة' })
    getPenalties(@Request() req: any, @Query() query: DisciplinaryReportQueryDto) {
        return this.service.getPenaltiesReport(req.user.companyId, query);
    }

    @Get('disciplinary/investigations')
    @UseGuards(RolesGuard)
    @Roles('ADMIN', 'HR')
    @ApiOperation({ summary: 'تقرير التحقيقات' })
    getInvestigations(@Request() req: any, @Query() query: DisciplinaryReportQueryDto) {
        return this.service.getInvestigationsReport(req.user.companyId, query);
    }

    @Get('disciplinary/employee-record')
    @UseGuards(RolesGuard)
    @Roles('ADMIN', 'HR')
    @ApiOperation({ summary: 'السجل التأديبي للموظف' })
    getEmployeeDisciplinaryRecord(@Request() req: any, @Query() query: DisciplinaryReportQueryDto) {
        return this.service.getEmployeeDisciplinaryRecord(req.user.companyId, query);
    }

    @Get('disciplinary/warnings')
    @UseGuards(RolesGuard)
    @Roles('ADMIN', 'HR')
    @ApiOperation({ summary: 'تقرير الإنذارات' })
    getWarnings(@Request() req: any, @Query() query: DisciplinaryReportQueryDto) {
        return this.service.getWarningsReport(req.user.companyId, query);
    }

    // ===================== EXECUTIVE REPORTS =====================

    @Get('executive/dashboard')
    @UseGuards(RolesGuard)
    @Roles('ADMIN')
    @ApiOperation({ summary: 'لوحة التحكم التنفيذية' })
    getExecutiveDashboard(@Request() req: any) {
        return this.service.getExecutiveDashboard(req.user.companyId);
    }

    @Get('executive/alerts')
    @UseGuards(RolesGuard)
    @Roles('ADMIN')
    @ApiOperation({ summary: 'تنبيهات المخاطر' })
    getRiskAlerts(@Request() req: any) {
        return this.service.getRiskAlerts(req.user.companyId);
    }

    @Get('executive/kpis')
    @UseGuards(RolesGuard)
    @Roles('ADMIN')
    @ApiOperation({ summary: 'مؤشرات الأداء' })
    getKpis(@Request() req: any) {
        return this.service.getKpisReport(req.user.companyId);
    }

    @Get('executive/compliance')
    @UseGuards(RolesGuard)
    @Roles('ADMIN')
    @ApiOperation({ summary: 'تقرير الامتثال' })
    getExecutiveCompliance(@Request() req: any) {
        return this.service.getExecutiveComplianceReport(req.user.companyId);
    }
}
