#!/bin/bash

# Payroll Direct Deployment Script
# Usage: ./deploy_payroll_direct.sh

set -e

VPS_HOST="72.61.239.170"
VPS_USER="root"
VPS_PASS="GamalSaad35@#"
PROJECT_PATH="/var/www/attendance-system"

echo "🚀 بدء نقل تحديثات الرواتب مباشرة إلى VPS..."
echo ""

# دالة لرفع ملف إلى VPS باستخدام sshpass و rsync
upload_file() {
    local local_file="$1"
    local remote_file="$2"
    echo "📤 رفع: $local_file"
    SSHPASS="${VPS_PASS}" sshpass -e rsync -az -e "ssh -o StrictHostKeyChecking=no" "$local_file" "${VPS_USER}@${VPS_HOST}:${remote_file}"
}

# دالة لتنفيذ أوامر على VPS باستخدام expect
run_on_vps() {
    local command="$1"
    expect <<EOF
set timeout 300
spawn ssh -o StrictHostKeyChecking=no ${VPS_USER}@${VPS_HOST} "$command"
expect {
    "password:" {
        send "${VPS_PASS}\r"
        exp_continue
    }
    eof
}
EOF
}

# 1. رفع ملفات الـ Backend
upload_file "backend/src/modules/employee-debt/employee-debt.service.ts" "${PROJECT_PATH}/backend/src/modules/employee-debt/employee-debt.service.ts"
upload_file "backend/src/modules/payroll-calculation/payroll-calculation.service.ts" "${PROJECT_PATH}/backend/src/modules/payroll-calculation/payroll-calculation.service.ts"
upload_file "backend/src/modules/payroll-runs/payroll-runs.service.ts" "${PROJECT_PATH}/backend/src/modules/payroll-runs/payroll-runs.service.ts"
upload_file "backend/src/modules/payroll-adjustments/payroll-adjustments.service.ts" "${PROJECT_PATH}/backend/src/modules/payroll-adjustments/payroll-adjustments.service.ts"

# 2. رفع ملفات الـ Frontend
upload_file "web-admin/src/pages/payroll/BonusManagementPage.tsx" "${PROJECT_PATH}/web-admin/src/pages/payroll/BonusManagementPage.tsx"

echo ""
echo "📦 تم رفع الملفات. جاري بناء المشروع على السيرفر..."
echo ""

# 3. بناء الـ Backend وإعادة التشغيل
echo "🔨 بناء Backend..."
run_on_vps "cd ${PROJECT_PATH}/backend && npm run build && pm2 restart backend || pm2 restart all"

# 4. بناء الـ Frontend وإعادة التشغيل
echo "🔨 بناء Dashboard..."
run_on_vps "cd ${PROJECT_PATH}/web-admin && npm run build && pm2 restart web-admin || pm2 restart all"

echo ""
echo "✅ اكتمل التحديث والنشر بنجاح!"
