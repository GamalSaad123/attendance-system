import { useState } from 'react';
import { useQuery, useMutation, useQueryClient } from '@tanstack/react-query';
import {
    Box,
    Card,
    CardContent,
    Typography,
    Button,
    TextField,
    Table,
    TableBody,
    TableCell,
    TableContainer,
    TableHead,
    TableRow,
    TablePagination,
    Chip,
    Avatar,
    CircularProgress,
    Alert,
    Dialog,
    DialogTitle,
    DialogContent,
    DialogActions,
    Grid,
    IconButton,
    Tooltip,
    Tabs,
    Tab,
    Divider,
    Paper,
    Snackbar,
    Badge,
    MenuItem,
    Select,
    FormControl,
    InputLabel,
    InputAdornment,
} from '@mui/material';
import {
    Visibility,
    ThumbUp,
    ThumbDown,
    AttachFile,
    Download,
    PictureAsPdf,
    Image as ImageIcon,
    Receipt,
    CalendarMonth,
    Inbox,
    SupervisorAccount,
    AccountBalance,
    Add,
    Send,
    CheckCircle,
    Payment,
    CloudUpload,
    Delete,
    Store,
    ReceiptLong,
} from '@mui/icons-material';
import { format } from 'date-fns';
import { ar } from 'date-fns/locale';
import { api } from '@/services/api.service';
import { API_CONFIG } from '@/config/api';

// ==================== Interfaces ====================

interface ExpenseCategory {
    id: string;
    name: string;
    nameAr: string;
    maxAmount?: number;
    requiresReceipt: boolean;
}

interface CostCenter {
    id: string;
    code: string;
    name: string;
}

interface Project {
    id: string;
    code: string;
    name: string;
}

interface AdvanceRequest {
    id: string;
    amount: number;
    remainingAmount: number;
    purpose: string;
    status: string;
}

interface ExpenseClaim {
    id: string;
    amount: number;
    currency: string;
    description: string;
    expenseDate: string;
    receipts?: string[];
    status: string;
    createdAt: string;
    approvedAmount?: number;
    category?: ExpenseCategory;
    costCenter?: CostCenter;
    project?: Project;
    advance?: AdvanceRequest;
    employee: {
        id: string;
        firstName: string;
        lastName: string;
        email: string;
        employeeCode?: string;
        department?: { name: string };
        branch?: { name: string };
    };
    managerApprover?: { firstName: string; lastName: string };
    hrApprover?: { firstName: string; lastName: string };
    financeApprover?: { firstName: string; lastName: string };
    managerNotes?: string;
    hrNotes?: string;
    financeNotes?: string;
    paidAt?: string;
    paymentMethod?: string;
}

// ==================== Helper Functions ====================

const getStatusColor = (status: string): 'default' | 'warning' | 'success' | 'error' | 'info' | 'primary' => {
    switch (status) {
        case 'DRAFT': return 'default';
        case 'PENDING_MANAGER': return 'warning';
        case 'PENDING_HR': return 'info';
        case 'PENDING_FINANCE': return 'primary';
        case 'APPROVED': return 'success';
        case 'PAID': return 'success';
        case 'REJECTED': return 'error';
        case 'CANCELLED': return 'default';
        default: return 'default';
    }
};

const getStatusLabel = (status: string): string => {
    switch (status) {
        case 'DRAFT': return 'مسودة';
        case 'PENDING_MANAGER': return 'بانتظار المدير';
        case 'PENDING_HR': return 'بانتظار HR';
        case 'PENDING_FINANCE': return 'بانتظار المالية';
        case 'APPROVED': return 'معتمد';
        case 'PAID': return 'مدفوع';
        case 'REJECTED': return 'مرفوض';
        case 'CANCELLED': return 'ملغى';
        default: return status;
    }
};

// ==================== Main Component ====================

export default function ExpenseClaimsPage() {
    const queryClient = useQueryClient();
    const [tabValue, setTabValue] = useState(0);
    const [page, setPage] = useState(0);
    const [rowsPerPage] = useState(10);
    const [selectedClaim, setSelectedClaim] = useState<ExpenseClaim | null>(null);
    const [dialogOpen, setDialogOpen] = useState(false);
    const [createDialogOpen, setCreateDialogOpen] = useState(false);
    const [decisionNotes, setDecisionNotes] = useState('');
    const [approvedAmount, setApprovedAmount] = useState<number | ''>('');
    const [snackbar, setSnackbar] = useState({ open: false, message: '', severity: 'success' as 'success' | 'error' });

    // Form state for new claim
    const [newClaim, setNewClaim] = useState({
        categoryId: '',
        title: '',
        amount: '',
        currency: 'SAR',
        description: '',
        expenseDate: format(new Date(), 'yyyy-MM-dd'),
        merchantName: '',
        invoiceNumber: '',
        // Relations محاسبية حقيقية
        costCenterId: '',
        projectId: '',
        advanceId: '',
        taxAmount: '',
        taxRate: '',
    });
    const [receiptFiles, setReceiptFiles] = useState<File[]>([]);
    const [uploading, setUploading] = useState(false);

    const isMyRequests = tabValue === 0;
    const isManagerInbox = tabValue === 1;
    const isHRInbox = tabValue === 2;
    const isFinanceInbox = tabValue === 3;

    // ==================== Queries ====================

    const { data: categories = [] } = useQuery({
        queryKey: ['expense-categories'],
        queryFn: () => api.get('/expense-claims/categories') as Promise<ExpenseCategory[]>,
    });

    // جلب مراكز التكلفة للشركة
    const { data: costCenters = [] } = useQuery({
        queryKey: ['cost-centers'],
        queryFn: () => api.get('/cost-centers') as Promise<CostCenter[]>,
    });

    // جلب المشاريع
    const { data: projects = [] } = useQuery({
        queryKey: ['projects'],
        queryFn: () => api.get('/projects') as Promise<Project[]>,
    });

    // جلب السلف المتاحة للموظف (المعتمدة والمتبقي بها رصيد)
    const { data: myAdvances = [] } = useQuery({
        queryKey: ['my-advances'],
        queryFn: async () => {
            const result = await api.get('/advance-requests/my-requests') as AdvanceRequest[];
            // فقط السلف المعتمدة والتي لها رصيد متبقي
            return result.filter(a => a.status === 'APPROVED' && a.remainingAmount > 0);
        },
    });

    const { data: myRequests = [], isLoading: loadingMy } = useQuery({
        queryKey: ['expense-claims', 'my-requests'],
        queryFn: () => api.get('/expense-claims/my-requests') as Promise<ExpenseClaim[]>,
        enabled: isMyRequests,
    });

    const { data: managerInbox = [], isLoading: loadingManager } = useQuery({
        queryKey: ['expense-claims', 'manager-inbox'],
        queryFn: () => api.get('/expense-claims/inbox/manager') as Promise<ExpenseClaim[]>,
        enabled: isManagerInbox,
    });

    const { data: hrInbox = [], isLoading: loadingHR } = useQuery({
        queryKey: ['expense-claims', 'hr-inbox'],
        queryFn: () => api.get('/expense-claims/inbox/hr') as Promise<ExpenseClaim[]>,
        enabled: isHRInbox,
    });

    const { data: financeInbox = [], isLoading: loadingFinance } = useQuery({
        queryKey: ['expense-claims', 'finance-inbox'],
        queryFn: () => api.get('/expense-claims/inbox/finance') as Promise<ExpenseClaim[]>,
        enabled: isFinanceInbox,
    });

    // ==================== Mutations ====================

    const createClaim = useMutation({
        mutationFn: async (data: typeof newClaim) => {
            // Upload receipts first if any
            let receiptUrls: string[] = [];
            if (receiptFiles.length > 0) {
                setUploading(true);
                try {
                    const formData = new FormData();
                    receiptFiles.forEach((file) => formData.append('files', file));
                    const uploadResult = await api.post('/upload/multiple', formData) as { urls: string[] };
                    receiptUrls = uploadResult.urls || [];
                } finally {
                    setUploading(false);
                }
            }

            return api.post('/expense-claims', {
                categoryId: data.categoryId || undefined,
                amount: Number(data.amount),
                currency: data.currency,
                description: `${data.title ? data.title + '\n' : ''}${data.description}${data.merchantName ? '\nالتاجر: ' + data.merchantName : ''}${data.invoiceNumber ? '\nرقم الفاتورة: ' + data.invoiceNumber : ''}`,
                expenseDate: data.expenseDate,
                receipts: receiptUrls.length > 0 ? receiptUrls : undefined,
                // Relations محاسبية حقيقية (FK IDs)
                costCenterId: data.costCenterId || undefined,
                projectId: data.projectId || undefined,
                advanceId: data.advanceId || undefined,
                taxAmount: data.taxAmount ? Number(data.taxAmount) : undefined,
                taxRate: data.taxRate ? Number(data.taxRate) : undefined,
            });
        },
        onSuccess: () => {
            queryClient.invalidateQueries({ queryKey: ['expense-claims'] });
            setCreateDialogOpen(false);
            setNewClaim({
                categoryId: '',
                title: '',
                amount: '',
                currency: 'SAR',
                description: '',
                expenseDate: format(new Date(), 'yyyy-MM-dd'),
                merchantName: '',
                invoiceNumber: '',
                costCenterId: '',
                projectId: '',
                advanceId: '',
                taxAmount: '',
                taxRate: '',
            });
            setReceiptFiles([]);
            setSnackbar({ open: true, message: 'تم إنشاء المطالبة بنجاح', severity: 'success' });
        },
        onError: () => {
            setSnackbar({ open: true, message: 'حدث خطأ في إنشاء المطالبة', severity: 'error' });
        },
    });

    const submitClaim = useMutation({
        mutationFn: async (id: string) => {
            return api.post(`/expense-claims/${id}/submit`, {});
        },
        onSuccess: () => {
            queryClient.invalidateQueries({ queryKey: ['expense-claims'] });
            setSnackbar({ open: true, message: 'تم تقديم المطالبة للموافقة', severity: 'success' });
        },
        onError: () => {
            setSnackbar({ open: true, message: 'حدث خطأ', severity: 'error' });
        },
    });

    const managerDecision = useMutation({
        mutationFn: async ({ id, decision, notes }: { id: string; decision: 'APPROVED' | 'REJECTED'; notes: string }) => {
            return api.post(`/expense-claims/${id}/manager-decision`, { decision, notes });
        },
        onSuccess: () => {
            queryClient.invalidateQueries({ queryKey: ['expense-claims'] });
            setDialogOpen(false);
            setDecisionNotes('');
            setSnackbar({ open: true, message: 'تم تسجيل القرار بنجاح', severity: 'success' });
        },
        onError: () => {
            setSnackbar({ open: true, message: 'حدث خطأ', severity: 'error' });
        },
    });

    const hrDecision = useMutation({
        mutationFn: async ({ id, decision, notes }: { id: string; decision: 'APPROVED' | 'REJECTED'; notes: string }) => {
            return api.post(`/expense-claims/${id}/hr-decision`, { decision, notes });
        },
        onSuccess: () => {
            queryClient.invalidateQueries({ queryKey: ['expense-claims'] });
            setDialogOpen(false);
            setDecisionNotes('');
            setSnackbar({ open: true, message: 'تم تسجيل القرار بنجاح', severity: 'success' });
        },
        onError: () => {
            setSnackbar({ open: true, message: 'حدث خطأ', severity: 'error' });
        },
    });

    const financeDecision = useMutation({
        mutationFn: async ({ id, decision, notes, approvedAmount }: { id: string; decision: 'APPROVED' | 'REJECTED'; notes: string; approvedAmount?: number }) => {
            return api.post(`/expense-claims/${id}/finance-decision`, { decision, notes, approvedAmount });
        },
        onSuccess: () => {
            queryClient.invalidateQueries({ queryKey: ['expense-claims'] });
            setDialogOpen(false);
            setDecisionNotes('');
            setApprovedAmount('');
            setSnackbar({ open: true, message: 'تم تسجيل القرار بنجاح', severity: 'success' });
        },
        onError: () => {
            setSnackbar({ open: true, message: 'حدث خطأ', severity: 'error' });
        },
    });

    // ==================== Handlers ====================

    const handleViewDetails = (claim: ExpenseClaim) => {
        setSelectedClaim(claim);
        setApprovedAmount(claim.amount);
        setDialogOpen(true);
    };

    const handleDecision = (decision: 'APPROVED' | 'REJECTED') => {
        if (!selectedClaim) return;

        if (isManagerInbox) {
            managerDecision.mutate({ id: selectedClaim.id, decision, notes: decisionNotes });
        } else if (isHRInbox) {
            hrDecision.mutate({ id: selectedClaim.id, decision, notes: decisionNotes });
        } else if (isFinanceInbox) {
            financeDecision.mutate({
                id: selectedClaim.id,
                decision,
                notes: decisionNotes,
                approvedAmount: approvedAmount !== '' ? approvedAmount : undefined,
            });
        }
    };

    const getCurrentData = () => {
        if (isMyRequests) return myRequests;
        if (isManagerInbox) return managerInbox;
        if (isHRInbox) return hrInbox;
        if (isFinanceInbox) return financeInbox;
        return [];
    };

    const isLoading = isMyRequests ? loadingMy : isManagerInbox ? loadingManager : isHRInbox ? loadingHR : loadingFinance;
    const currentData = getCurrentData();

    // ==================== Render ====================

    return (
        <Box>
            <Card sx={{ mb: 3 }}>
                <CardContent>
                    <Box display="flex" alignItems="center" justifyContent="space-between" mb={2}>
                        <Box display="flex" alignItems="center" gap={2}>
                            <Receipt color="primary" sx={{ fontSize: 40 }} />
                            <Box>
                                <Typography variant="h5" fontWeight="bold">مطالبات المصاريف</Typography>
                                <Typography variant="body2" color="text.secondary">
                                    إدارة ومراجعة مطالبات المصاريف
                                </Typography>
                            </Box>
                        </Box>
                        <Button
                            variant="contained"
                            startIcon={<Add />}
                            onClick={() => setCreateDialogOpen(true)}
                        >
                            مطالبة جديدة
                        </Button>
                    </Box>

                    <Tabs value={tabValue} onChange={(_, v) => setTabValue(v)} sx={{ borderBottom: 1, borderColor: 'divider' }}>
                        <Tab
                            icon={<Badge badgeContent={myRequests.length || 0} color="primary"><Receipt /></Badge>}
                            iconPosition="start"
                            label="مطالباتي"
                        />
                        <Tab
                            icon={<Badge badgeContent={managerInbox.length || 0} color="error"><Inbox /></Badge>}
                            iconPosition="start"
                            label="صندوق المدير"
                        />
                        <Tab
                            icon={<Badge badgeContent={hrInbox.length || 0} color="error"><SupervisorAccount /></Badge>}
                            iconPosition="start"
                            label="صندوق HR"
                        />
                        <Tab
                            icon={<Badge badgeContent={financeInbox.length || 0} color="error"><AccountBalance /></Badge>}
                            iconPosition="start"
                            label="صندوق المالية"
                        />
                    </Tabs>
                </CardContent>
            </Card>

            <Card>
                <CardContent>
                    {isLoading ? (
                        <Box display="flex" justifyContent="center" p={4}>
                            <CircularProgress />
                        </Box>
                    ) : currentData.length === 0 ? (
                        <Alert severity="info">لا توجد مطالبات</Alert>
                    ) : (
                        <>
                            <TableContainer>
                                <Table>
                                    <TableHead>
                                        <TableRow>
                                            <TableCell>الموظف</TableCell>
                                            <TableCell>الفئة</TableCell>
                                            <TableCell>المبلغ</TableCell>
                                            <TableCell>تاريخ المصروف</TableCell>
                                            <TableCell>الحالة</TableCell>
                                            <TableCell>تاريخ الطلب</TableCell>
                                            <TableCell>الإجراءات</TableCell>
                                        </TableRow>
                                    </TableHead>
                                    <TableBody>
                                        {currentData.slice(page * rowsPerPage, (page + 1) * rowsPerPage).map((claim) => (
                                            <TableRow key={claim.id} hover>
                                                <TableCell>
                                                    <Box display="flex" alignItems="center" gap={1}>
                                                        <Avatar sx={{ bgcolor: 'primary.main', width: 32, height: 32 }}>
                                                            {claim.employee.firstName?.[0]}
                                                        </Avatar>
                                                        <Box>
                                                            <Typography variant="body2" fontWeight="medium">
                                                                {claim.employee.firstName} {claim.employee.lastName}
                                                            </Typography>
                                                            <Typography variant="caption" color="text.secondary">
                                                                {claim.employee.employeeCode}
                                                            </Typography>
                                                        </Box>
                                                    </Box>
                                                </TableCell>
                                                <TableCell>
                                                    <Chip
                                                        size="small"
                                                        label={claim.category?.nameAr || 'غير محدد'}
                                                        color="secondary"
                                                        variant="outlined"
                                                    />
                                                </TableCell>
                                                <TableCell>
                                                    <Typography fontWeight="bold" color="primary.main">
                                                        {Number(claim.amount).toLocaleString()} {claim.currency}
                                                    </Typography>
                                                </TableCell>
                                                <TableCell>
                                                    {format(new Date(claim.expenseDate), 'dd/MM/yyyy', { locale: ar })}
                                                </TableCell>
                                                <TableCell>
                                                    <Chip
                                                        size="small"
                                                        label={getStatusLabel(claim.status)}
                                                        color={getStatusColor(claim.status)}
                                                    />
                                                </TableCell>
                                                <TableCell>
                                                    {format(new Date(claim.createdAt), 'dd/MM/yyyy', { locale: ar })}
                                                </TableCell>
                                                <TableCell>
                                                    <Tooltip title="عرض التفاصيل">
                                                        <IconButton size="small" onClick={() => handleViewDetails(claim)}>
                                                            <Visibility />
                                                        </IconButton>
                                                    </Tooltip>
                                                    {isMyRequests && claim.status === 'DRAFT' && (
                                                        <Tooltip title="تقديم للموافقة">
                                                            <IconButton
                                                                size="small"
                                                                color="primary"
                                                                onClick={() => submitClaim.mutate(claim.id)}
                                                                disabled={submitClaim.isPending}
                                                            >
                                                                <Send />
                                                            </IconButton>
                                                        </Tooltip>
                                                    )}
                                                </TableCell>
                                            </TableRow>
                                        ))}
                                    </TableBody>
                                </Table>
                            </TableContainer>
                            <TablePagination
                                component="div"
                                count={currentData.length}
                                page={page}
                                onPageChange={(_, p) => setPage(p)}
                                rowsPerPage={rowsPerPage}
                                rowsPerPageOptions={[10]}
                                labelRowsPerPage="صفوف في الصفحة"
                                labelDisplayedRows={({ from, to, count }) => `${from}-${to} من ${count}`}
                            />
                        </>
                    )}
                </CardContent>
            </Card>

            {/* ==================== Create Dialog ==================== */}
            <Dialog open={createDialogOpen} onClose={() => setCreateDialogOpen(false)} maxWidth="md" fullWidth>
                <DialogTitle>
                    <Box display="flex" alignItems="center" gap={2}>
                        <Add color="primary" />
                        <Typography variant="h6">مطالبة مصاريف جديدة</Typography>
                    </Box>
                </DialogTitle>
                <DialogContent dividers>
                    <Grid container spacing={2} sx={{ mt: 1 }}>
                        {/* عنوان المصروف */}
                        <Grid item xs={12}>
                            <TextField
                                label="عنوان المصروف *"
                                fullWidth
                                value={newClaim.title}
                                onChange={(e) => setNewClaim({ ...newClaim, title: e.target.value })}
                                placeholder="مثال: تذاكر طيران - رحلة عمل الرياض"
                                InputProps={{
                                    startAdornment: <InputAdornment position="start"><ReceiptLong /></InputAdornment>,
                                }}
                            />
                        </Grid>

                        {/* الفئة */}
                        <Grid item xs={12} md={6}>
                            <FormControl fullWidth>
                                <InputLabel>فئة المصروف</InputLabel>
                                <Select
                                    value={newClaim.categoryId}
                                    label="فئة المصروف"
                                    onChange={(e) => setNewClaim({ ...newClaim, categoryId: e.target.value })}
                                >
                                    <MenuItem value="">-- بدون فئة --</MenuItem>
                                    {categories.map((cat) => (
                                        <MenuItem key={cat.id} value={cat.id}>
                                            {cat.nameAr} {cat.maxAmount ? `(الحد: ${cat.maxAmount} ريال)` : ''}
                                        </MenuItem>
                                    ))}
                                </Select>
                            </FormControl>
                        </Grid>

                        {/* تاريخ المصروف */}
                        <Grid item xs={12} md={6}>
                            <TextField
                                label="تاريخ المصروف *"
                                type="date"
                                fullWidth
                                value={newClaim.expenseDate}
                                onChange={(e) => setNewClaim({ ...newClaim, expenseDate: e.target.value })}
                                InputLabelProps={{ shrink: true }}
                            />
                        </Grid>

                        {/* المبلغ */}
                        <Grid item xs={12} md={6}>
                            <TextField
                                label="المبلغ *"
                                type="number"
                                fullWidth
                                value={newClaim.amount}
                                onChange={(e) => setNewClaim({ ...newClaim, amount: e.target.value })}
                                InputProps={{
                                    endAdornment: <InputAdornment position="end">{newClaim.currency}</InputAdornment>,
                                }}
                            />
                        </Grid>

                        {/* العملة */}
                        <Grid item xs={12} md={6}>
                            <FormControl fullWidth>
                                <InputLabel>العملة</InputLabel>
                                <Select
                                    value={newClaim.currency}
                                    label="العملة"
                                    onChange={(e) => setNewClaim({ ...newClaim, currency: e.target.value })}
                                >
                                    <MenuItem value="SAR">ريال سعودي (SAR)</MenuItem>
                                    <MenuItem value="USD">دولار أمريكي (USD)</MenuItem>
                                    <MenuItem value="EUR">يورو (EUR)</MenuItem>
                                    <MenuItem value="AED">درهم إماراتي (AED)</MenuItem>
                                    <MenuItem value="EGP">جنيه مصري (EGP)</MenuItem>
                                </Select>
                            </FormControl>
                        </Grid>

                        <Grid item xs={12}>
                            <Divider sx={{ my: 1 }} />
                        </Grid>

                        {/* اسم التاجر/المورد */}
                        <Grid item xs={12} md={6}>
                            <TextField
                                label="اسم التاجر/المورد"
                                fullWidth
                                value={newClaim.merchantName}
                                onChange={(e) => setNewClaim({ ...newClaim, merchantName: e.target.value })}
                                placeholder="مثال: شركة الطيران السعودية"
                                InputProps={{
                                    startAdornment: <InputAdornment position="start"><Store /></InputAdornment>,
                                }}
                            />
                        </Grid>

                        {/* رقم الفاتورة */}
                        <Grid item xs={12} md={6}>
                            <TextField
                                label="رقم الفاتورة"
                                fullWidth
                                value={newClaim.invoiceNumber}
                                onChange={(e) => setNewClaim({ ...newClaim, invoiceNumber: e.target.value })}
                                placeholder="مثال: INV-2026-001234"
                            />
                        </Grid>

                        {/* قسم الحقول المحاسبية */}
                        <Grid item xs={12}>
                            <Divider sx={{ my: 1 }} />
                            <Typography variant="subtitle2" color="text.secondary" sx={{ mt: 1, mb: 1 }}>
                                📊 بيانات محاسبية (اختياري)
                            </Typography>
                        </Grid>

                        {/* مركز التكلفة - Dropdown */}
                        <Grid item xs={12} md={6}>
                            <FormControl fullWidth>
                                <InputLabel>مركز التكلفة</InputLabel>
                                <Select
                                    value={newClaim.costCenterId}
                                    label="مركز التكلفة"
                                    onChange={(e) => setNewClaim({ ...newClaim, costCenterId: e.target.value })}
                                >
                                    <MenuItem value="">-- بدون --</MenuItem>
                                    {costCenters.map((cc) => (
                                        <MenuItem key={cc.id} value={cc.id}>
                                            {cc.code} - {cc.name}
                                        </MenuItem>
                                    ))}
                                </Select>
                            </FormControl>
                        </Grid>

                        {/* المشروع - Dropdown */}
                        <Grid item xs={12} md={6}>
                            <FormControl fullWidth>
                                <InputLabel>المشروع</InputLabel>
                                <Select
                                    value={newClaim.projectId}
                                    label="المشروع"
                                    onChange={(e) => setNewClaim({ ...newClaim, projectId: e.target.value })}
                                >
                                    <MenuItem value="">-- بدون --</MenuItem>
                                    {projects.map((proj) => (
                                        <MenuItem key={proj.id} value={proj.id}>
                                            {proj.code} - {proj.name}
                                        </MenuItem>
                                    ))}
                                </Select>
                            </FormControl>
                        </Grid>

                        {/* السلفة للخصم منها - Dropdown */}
                        <Grid item xs={12} md={6}>
                            <FormControl fullWidth>
                                <InputLabel>خصم من سلفة</InputLabel>
                                <Select
                                    value={newClaim.advanceId}
                                    label="خصم من سلفة"
                                    onChange={(e) => setNewClaim({ ...newClaim, advanceId: e.target.value })}
                                >
                                    <MenuItem value="">-- بدون خصم --</MenuItem>
                                    {myAdvances.map((adv) => (
                                        <MenuItem key={adv.id} value={adv.id}>
                                            {adv.purpose} (متبقي: {adv.remainingAmount.toLocaleString()} ريال)
                                        </MenuItem>
                                    ))}
                                </Select>
                            </FormControl>
                        </Grid>

                        {/* الضريبة */}
                        <Grid item xs={12} md={6}>
                            <TextField
                                label="نسبة الضريبة %"
                                type="number"
                                fullWidth
                                value={newClaim.taxRate}
                                onChange={(e) => setNewClaim({ ...newClaim, taxRate: e.target.value })}
                                placeholder="مثال: 15"
                                InputProps={{
                                    endAdornment: <InputAdornment position="end">%</InputAdornment>,
                                }}
                            />
                        </Grid>

                        <Grid item xs={12} md={6}>
                            <TextField
                                label="قيمة الضريبة"
                                type="number"
                                fullWidth
                                value={newClaim.taxAmount}
                                onChange={(e) => setNewClaim({ ...newClaim, taxAmount: e.target.value })}
                                placeholder="سيحسب تلقائياً أو أدخل يدوياً"
                                InputProps={{
                                    endAdornment: <InputAdornment position="end">{newClaim.currency}</InputAdornment>,
                                }}
                            />
                        </Grid>

                        {/* الوصف التفصيلي */}
                        <Grid item xs={12}>
                            <TextField
                                label="وصف تفصيلي للمصروف *"
                                multiline
                                rows={3}
                                fullWidth
                                value={newClaim.description}
                                onChange={(e) => setNewClaim({ ...newClaim, description: e.target.value })}
                                placeholder="اشرح سبب المصروف وتفاصيله..."
                            />
                        </Grid>

                        {/* رفع الإيصالات */}
                        <Grid item xs={12}>
                            <Paper variant="outlined" sx={{ p: 2, bgcolor: 'grey.50' }}>
                                <Typography variant="subtitle2" gutterBottom sx={{ display: 'flex', alignItems: 'center', gap: 1 }}>
                                    <AttachFile /> إرفاق الإيصالات والفواتير
                                </Typography>
                                <Box sx={{ display: 'flex', gap: 2, flexWrap: 'wrap', mt: 1 }}>
                                    <Button
                                        variant="outlined"
                                        component="label"
                                        startIcon={<CloudUpload />}
                                        disabled={uploading}
                                    >
                                        اختر الملفات
                                        <input
                                            type="file"
                                            hidden
                                            multiple
                                            accept="image/*,.pdf"
                                            onChange={(e) => {
                                                if (e.target.files) {
                                                    setReceiptFiles([...receiptFiles, ...Array.from(e.target.files)]);
                                                }
                                            }}
                                        />
                                    </Button>
                                </Box>
                                {receiptFiles.length > 0 && (
                                    <Box sx={{ mt: 2 }}>
                                        <Typography variant="caption" color="text.secondary" gutterBottom>
                                            الملفات المحددة ({receiptFiles.length}):
                                        </Typography>
                                        {receiptFiles.map((file, index) => (
                                            <Chip
                                                key={index}
                                                label={file.name}
                                                size="small"
                                                onDelete={() => setReceiptFiles(receiptFiles.filter((_, i) => i !== index))}
                                                sx={{ m: 0.5 }}
                                                icon={file.type.includes('pdf') ? <PictureAsPdf /> : <ImageIcon />}
                                            />
                                        ))}
                                    </Box>
                                )}
                            </Paper>
                        </Grid>
                    </Grid>
                </DialogContent>
                <DialogActions sx={{ p: 2, gap: 1 }}>
                    <Button onClick={() => setCreateDialogOpen(false)} disabled={uploading}>إلغاء</Button>
                    <Button
                        variant="contained"
                        onClick={() => createClaim.mutate(newClaim)}
                        disabled={!newClaim.title || !newClaim.amount || !newClaim.description || createClaim.isPending || uploading}
                        startIcon={uploading ? <CircularProgress size={16} /> : null}
                    >
                        {uploading ? 'جاري الرفع...' : 'إنشاء المطالبة'}
                    </Button>
                </DialogActions>
            </Dialog>

            {/* ==================== Details Dialog ==================== */}
            <Dialog open={dialogOpen} onClose={() => setDialogOpen(false)} maxWidth="md" fullWidth>
                <DialogTitle>
                    <Box display="flex" alignItems="center" gap={2}>
                        <Receipt color="primary" />
                        <Typography variant="h6">تفاصيل مطالبة المصاريف</Typography>
                    </Box>
                </DialogTitle>
                <DialogContent dividers>
                    {selectedClaim && (
                        <Grid container spacing={3}>
                            {/* بيانات الموظف */}
                            <Grid item xs={12}>
                                <Paper variant="outlined" sx={{ p: 2 }}>
                                    <Typography variant="subtitle2" color="primary" gutterBottom>
                                        بيانات الموظف
                                    </Typography>
                                    <Grid container spacing={2}>
                                        <Grid item xs={6} md={3}>
                                            <Typography variant="caption" color="text.secondary">الاسم</Typography>
                                            <Typography>{selectedClaim.employee.firstName} {selectedClaim.employee.lastName}</Typography>
                                        </Grid>
                                        <Grid item xs={6} md={3}>
                                            <Typography variant="caption" color="text.secondary">الرقم الوظيفي</Typography>
                                            <Typography>{selectedClaim.employee.employeeCode}</Typography>
                                        </Grid>
                                        <Grid item xs={6} md={3}>
                                            <Typography variant="caption" color="text.secondary">القسم</Typography>
                                            <Typography>{selectedClaim.employee.department?.name || '-'}</Typography>
                                        </Grid>
                                        <Grid item xs={6} md={3}>
                                            <Typography variant="caption" color="text.secondary">الفرع</Typography>
                                            <Typography>{selectedClaim.employee.branch?.name || '-'}</Typography>
                                        </Grid>
                                    </Grid>
                                </Paper>
                            </Grid>

                            {/* تفاصيل المطالبة */}
                            <Grid item xs={12}>
                                <Paper variant="outlined" sx={{ p: 2 }}>
                                    <Typography variant="subtitle2" color="primary" gutterBottom>
                                        تفاصيل المطالبة
                                    </Typography>
                                    <Grid container spacing={2}>
                                        <Grid item xs={6} md={3}>
                                            <Typography variant="caption" color="text.secondary">الفئة</Typography>
                                            <Typography>{selectedClaim.category?.nameAr || 'غير محدد'}</Typography>
                                        </Grid>
                                        <Grid item xs={6} md={3}>
                                            <Typography variant="caption" color="text.secondary">المبلغ المطلوب</Typography>
                                            <Typography fontWeight="bold" color="primary.main">
                                                {Number(selectedClaim.amount).toLocaleString()} {selectedClaim.currency}
                                            </Typography>
                                        </Grid>
                                        <Grid item xs={6} md={3}>
                                            <Typography variant="caption" color="text.secondary">تاريخ المصروف</Typography>
                                            <Typography>{format(new Date(selectedClaim.expenseDate), 'dd/MM/yyyy')}</Typography>
                                        </Grid>
                                        <Grid item xs={6} md={3}>
                                            <Typography variant="caption" color="text.secondary">الحالة</Typography>
                                            <Chip size="small" label={getStatusLabel(selectedClaim.status)} color={getStatusColor(selectedClaim.status)} />
                                        </Grid>
                                        <Grid item xs={12}>
                                            <Typography variant="caption" color="text.secondary">الوصف</Typography>
                                            <Typography>{selectedClaim.description}</Typography>
                                        </Grid>
                                    </Grid>
                                </Paper>
                            </Grid>

                            {/* المبلغ المعتمد - للمالية فقط */}
                            {isFinanceInbox && (
                                <Grid item xs={12}>
                                    <Paper variant="outlined" sx={{ p: 2, bgcolor: 'info.lighter' }}>
                                        <Typography variant="subtitle2" color="info.main" gutterBottom>
                                            المبلغ المعتمد (اختياري)
                                        </Typography>
                                        <TextField
                                            label="المبلغ المعتمد"
                                            type="number"
                                            value={approvedAmount}
                                            onChange={(e) => setApprovedAmount(Number(e.target.value))}
                                            InputProps={{ endAdornment: 'ريال' }}
                                            size="small"
                                        />
                                    </Paper>
                                </Grid>
                            )}

                            {/* ملاحظات القرار */}
                            {(isManagerInbox || isHRInbox || isFinanceInbox) && (
                                <Grid item xs={12}>
                                    <TextField
                                        label="ملاحظات القرار"
                                        multiline
                                        rows={2}
                                        fullWidth
                                        value={decisionNotes}
                                        onChange={(e) => setDecisionNotes(e.target.value)}
                                        placeholder="أضف ملاحظاتك هنا..."
                                    />
                                </Grid>
                            )}
                        </Grid>
                    )}
                </DialogContent>
                <DialogActions sx={{ p: 2 }}>
                    <Button onClick={() => setDialogOpen(false)}>إغلاق</Button>
                    {(isManagerInbox || isHRInbox || isFinanceInbox) && (
                        <>
                            <Button
                                variant="contained"
                                color="error"
                                startIcon={<ThumbDown />}
                                onClick={() => handleDecision('REJECTED')}
                                disabled={managerDecision.isPending || hrDecision.isPending || financeDecision.isPending}
                            >
                                رفض
                            </Button>
                            <Button
                                variant="contained"
                                color="success"
                                startIcon={<ThumbUp />}
                                onClick={() => handleDecision('APPROVED')}
                                disabled={managerDecision.isPending || hrDecision.isPending || financeDecision.isPending}
                            >
                                موافقة
                            </Button>
                        </>
                    )}
                </DialogActions>
            </Dialog>

            <Snackbar
                open={snackbar.open}
                autoHideDuration={4000}
                onClose={() => setSnackbar({ ...snackbar, open: false })}
                anchorOrigin={{ vertical: 'bottom', horizontal: 'center' }}
            >
                <Alert severity={snackbar.severity} onClose={() => setSnackbar({ ...snackbar, open: false })}>
                    {snackbar.message}
                </Alert>
            </Snackbar>
        </Box>
    );
}
