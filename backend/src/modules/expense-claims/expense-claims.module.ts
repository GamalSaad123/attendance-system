import { Module } from '@nestjs/common';
import { ExpenseClaimsController } from './expense-claims.controller';
import { ExpenseClaimsService } from './expense-claims.service';
import { PrismaModule } from '../../common/prisma/prisma.module';
import { NotificationsModule } from '../notifications/notifications.module';

@Module({
    imports: [PrismaModule, NotificationsModule],
    controllers: [ExpenseClaimsController],
    providers: [ExpenseClaimsService],
    exports: [ExpenseClaimsService],
})
export class ExpenseClaimsModule { }
