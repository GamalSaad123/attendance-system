import { IsString, IsNumber, IsOptional, IsEnum, IsDateString, IsArray } from 'class-validator';
import { Type } from 'class-transformer';
import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';

export class CreateExpenseCategoryDto {
    @ApiProperty({ description: 'اسم الفئة بالعربية' })
    @IsString()
    name: string;

    @ApiProperty({ description: 'اسم الفئة بالعربية' })
    @IsString()
    nameAr: string;

    @ApiPropertyOptional({ description: 'كود الفئة' })
    @IsOptional()
    @IsString()
    code?: string;

    @ApiPropertyOptional({ description: 'الوصف' })
    @IsOptional()
    @IsString()
    description?: string;

    @ApiPropertyOptional({ description: 'الحد الأقصى للمطالبة' })
    @IsOptional()
    @IsNumber()
    @Type(() => Number)
    maxAmount?: number;

    @ApiPropertyOptional({ description: 'يتطلب إيصال', default: true })
    @IsOptional()
    requiresReceipt?: boolean;

    @ApiPropertyOptional({ description: 'يتطلب موافقة', default: true })
    @IsOptional()
    requiresApproval?: boolean;
}

export class CreateExpenseClaimDto {
    @ApiPropertyOptional({ description: 'معرف الفئة' })
    @IsOptional()
    @IsString()
    categoryId?: string;

    @ApiProperty({ description: 'المبلغ المطلوب' })
    @IsNumber()
    @Type(() => Number)
    amount: number;

    @ApiPropertyOptional({ description: 'العملة', default: 'SAR' })
    @IsOptional()
    @IsString()
    currency?: string;

    @ApiProperty({ description: 'وصف المصروف' })
    @IsString()
    description: string;

    @ApiProperty({ description: 'تاريخ المصروف' })
    @IsDateString()
    expenseDate: string;

    @ApiPropertyOptional({ description: 'روابط الإيصالات' })
    @IsOptional()
    @IsArray()
    receipts?: string[];

    // Relations حقيقية (IDs)
    @ApiPropertyOptional({ description: 'معرف مركز التكلفة' })
    @IsOptional()
    @IsString()
    costCenterId?: string;

    @ApiPropertyOptional({ description: 'معرف المشروع' })
    @IsOptional()
    @IsString()
    projectId?: string;

    @ApiPropertyOptional({ description: 'معرف السلفة للخصم منها' })
    @IsOptional()
    @IsString()
    advanceId?: string;

    @ApiPropertyOptional({ description: 'قيمة الضريبة' })
    @IsOptional()
    @IsNumber()
    @Type(() => Number)
    taxAmount?: number;

    @ApiPropertyOptional({ description: 'نسبة الضريبة %' })
    @IsOptional()
    @IsNumber()
    @Type(() => Number)
    taxRate?: number;
}

export class SubmitExpenseClaimDto {
    @ApiProperty({ description: 'معرف المطالبة' })
    @IsString()
    claimId: string;
}

export class ManagerDecisionDto {
    @ApiProperty({ description: 'القرار', enum: ['APPROVED', 'REJECTED'] })
    @IsEnum(['APPROVED', 'REJECTED'])
    decision: 'APPROVED' | 'REJECTED';

    @ApiPropertyOptional({ description: 'ملاحظات المدير' })
    @IsOptional()
    @IsString()
    notes?: string;
}

export class HRDecisionDto {
    @ApiProperty({ description: 'القرار', enum: ['APPROVED', 'REJECTED'] })
    @IsEnum(['APPROVED', 'REJECTED'])
    decision: 'APPROVED' | 'REJECTED';

    @ApiPropertyOptional({ description: 'ملاحظات HR' })
    @IsOptional()
    @IsString()
    notes?: string;
}

export class FinanceDecisionDto {
    @ApiProperty({ description: 'القرار', enum: ['APPROVED', 'REJECTED'] })
    @IsEnum(['APPROVED', 'REJECTED'])
    decision: 'APPROVED' | 'REJECTED';

    @ApiPropertyOptional({ description: 'المبلغ المعتمد' })
    @IsOptional()
    @IsNumber()
    @Type(() => Number)
    approvedAmount?: number;

    @ApiPropertyOptional({ description: 'ملاحظات المالية' })
    @IsOptional()
    @IsString()
    notes?: string;
}

export class MarkAsPaidDto {
    @ApiProperty({ description: 'طريقة الدفع', enum: ['BANK_TRANSFER', 'CASH', 'SALARY_ADD'] })
    @IsEnum(['BANK_TRANSFER', 'CASH', 'SALARY_ADD'])
    paymentMethod: 'BANK_TRANSFER' | 'CASH' | 'SALARY_ADD';

    @ApiPropertyOptional({ description: 'مرجع الدفع' })
    @IsOptional()
    @IsString()
    paymentReference?: string;
}
