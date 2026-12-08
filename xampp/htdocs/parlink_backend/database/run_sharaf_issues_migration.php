<?php

declare(strict_types=1);

/**
 * مهاجرت ایمن و تکرارپذیر جدول مسائل راهبردی پارلینک شرف (sharaf_issues)
 * و تکمیل فراداده‌های واقعی، کارگروه‌ها و فراخوان‌های مرتبط.
 */

require_once __DIR__ . '/../core/Database.php';

use Parlink\Core\Database;

$config = require __DIR__ . '/../config/config.php';
if (is_file(__DIR__ . '/../config/config.local.php')) {
    $config = array_replace_recursive($config, require __DIR__ . '/../config/config.local.php');
}

$pdo = Database::connection($config);
echo "Running Sharaf Issues enrichment migration...\n";

function sharafIssueColumnExists(PDO $pdo, string $table, string $column): bool
{
    $stmt = $pdo->prepare(
        'SELECT 1 FROM INFORMATION_SCHEMA.COLUMNS
         WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = :t AND COLUMN_NAME = :c LIMIT 1'
    );
    $stmt->execute(['t' => $table, 'c' => $column]);
    return (bool) $stmt->fetchColumn();
}

$columnsToAdd = [
    'summary_fa' => 'ALTER TABLE sharaf_issues ADD COLUMN summary_fa TEXT NULL AFTER subtitle_fa',
    'expected_output_fa' => 'ALTER TABLE sharaf_issues ADD COLUMN expected_output_fa VARCHAR(255) NULL AFTER description_fa',
    'owner_name_fa' => 'ALTER TABLE sharaf_issues ADD COLUMN owner_name_fa VARCHAR(150) NULL AFTER expected_output_fa',
    'visibility_note_fa' => 'ALTER TABLE sharaf_issues ADD COLUMN visibility_note_fa VARCHAR(255) NULL AFTER owner_name_fa',
    'timeframe_fa' => 'ALTER TABLE sharaf_issues ADD COLUMN timeframe_fa VARCHAR(120) NULL AFTER visibility_note_fa',
    'skills_json' => 'ALTER TABLE sharaf_issues ADD COLUMN skills_json JSON NULL AFTER timeframe_fa',
    'role_reasons_json' => 'ALTER TABLE sharaf_issues ADD COLUMN role_reasons_json JSON NULL AFTER skills_json',
    'sort_order' => 'ALTER TABLE sharaf_issues ADD COLUMN sort_order INT NOT NULL DEFAULT 100 AFTER is_active',
    'updated_at' => 'ALTER TABLE sharaf_issues ADD COLUMN updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP AFTER created_at',
];

foreach ($columnsToAdd as $col => $sql) {
    if (!sharafIssueColumnExists($pdo, 'sharaf_issues', $col)) {
        $pdo->exec($sql);
        echo "  + Added column sharaf_issues.{$col}\n";
    }
}

$seedIssues = [
    [
        'id' => 'water',
        'title_fa' => 'حکمرانی آب',
        'subtitle_fa' => 'چالش‌های فرونشست و مدیریت یکپارچه حوضه‌های آبریز',
        'summary_fa' => 'برای بررسی موانع اجرایی و ارائهٔ پیشنهادهای قابل‌بررسی در مدیریت مصرف و بازچرخانی آب، یک گروه چندتخصصی شکل می‌گیرد.',
        'commission_name' => 'کمیسیون کشاورزی، آب و منابع طبیعی',
        'description_fa' => 'بررسی شیوه‌های نوین مصرف، بازچرخانی پساب و اصلاح ساختار توزیع عادلانه آب در بخش کشاورزی، صنعت و شرب کشور.',
        'expected_output_fa' => 'یادداشت مشترک دربارهٔ موانع و پیشنهادهای اجرایی',
        'owner_name_fa' => 'دبیر گروه آب و منابع طبیعی',
        'visibility_note_fa' => 'اطلاعات عمومی مسئله؛ محتوای کارگروه مخصوص اعضاست.',
        'timeframe_fa' => 'دو هفته پس از تشکیل گروه',
        'skills_json' => json_encode(['پژوهش', 'حقوق', 'فناوری', 'تجربهٔ محلی'], JSON_UNESCAPED_UNICODE),
        'priority_level' => 'urgent',
        'icon' => 'target',
        'sort_order' => 10,
        'only_enrich_missing' => true,
    ],
    [
        'id' => 'access',
        'title_fa' => 'دسترسی بهتر به فضاهای عمومی',
        'subtitle_fa' => 'بهبود تجربه شهروندان و دسترس‌پذیری فضاهای عمومی',
        'summary_fa' => 'شناخت تجربهٔ استفاده از فضای عمومی و پیشنهاد اقدام‌های قابل‌ارزیابی برای بهبود دسترسی.',
        'commission_name' => 'اجتماعی و شهری',
        'description_fa' => 'بررسی موانع کالبدی، حقوقی و اجرایی در دسترسی عادلانه شهروندان، سالمندان و توان‌یابان به فضاهای عمومی و تدوین پیشنهادهای قابل‌ارزیابی.',
        'expected_output_fa' => 'گزارش کوتاه از مانع‌ها و پیشنهادهای اجرایی بهبود دسترسی',
        'owner_name_fa' => 'دبیر گروه اجتماعی و شهری',
        'visibility_note_fa' => 'اطلاعات عمومی مسئله؛ نام و جزئیات شخصی افراد ثبت نمی‌شود.',
        'timeframe_fa' => 'دو هفته پس از تشکیل گروه',
        'skills_json' => json_encode(['شهرسازی', 'حقوق', 'تجربهٔ میدانی'], JSON_UNESCAPED_UNICODE),
        'priority_level' => 'high',
        'icon' => 'target',
        'sort_order' => 20,
        'only_enrich_missing' => true,
    ],
    [
        'id' => 'innovation',
        'title_fa' => 'موانع اجرای راهکارهای نوآورانه',
        'subtitle_fa' => 'تسهیل اجرای آزمایشی فناوری‌ها در دستگاه‌ها و صنایع',
        'summary_fa' => 'بررسی شرایط اجرای آزمایشی راهکارهای فناورانه و موانع اجرایی پیش روی مجموعه‌ها.',
        'commission_name' => 'فناوری و کسب‌وکار',
        'description_fa' => 'تحلیل گلوگاه‌های مقرراتی، خرید دولتی و استانداردسازی برای اجرای آزمایشی راهکارهای دانش‌بنیان و فناورانه در مسائل عمومی و زیرساختی.',
        'expected_output_fa' => 'پیشنهاد یک چارچوب اجرای آزمایشی محدود',
        'owner_name_fa' => 'دبیر گروه فناوری و نوآوری',
        'visibility_note_fa' => 'خلاصهٔ مسئله عمومی است؛ پیشنهاد تفصیلی برای مسئول بررسی ارسال می‌شود.',
        'timeframe_fa' => 'دو هفته پس از تشکیل گروه',
        'skills_json' => json_encode(['فناوری', 'ارزیابی', 'مدیریت'], JSON_UNESCAPED_UNICODE),
        'priority_level' => 'high',
        'icon' => 'bulb',
        'sort_order' => 30,
        'only_enrich_missing' => true,
    ],
    [
        'id' => 'energy',
        'title_fa' => 'ناترازی انرژی و سوخت',
        'subtitle_fa' => 'مدیریت مصرف برق، گاز و حامل‌های سوخت',
        'summary_fa' => 'بررسی راهکارهای کاهش تلفات شبکه، بهینه‌سازی مصرف صنایع پرمصرف و توسعه نیروگاه‌های تجدیدپذیر.',
        'commission_name' => 'کمیسیون انرژی',
        'description_fa' => 'بررسی راهکارهای کاهش تلفات شبکه، بهینه‌سازی مصرف صنایع پرمصرف و توسعه نیروگاه‌های تجدیدپذیر.',
        'expected_output_fa' => 'یادداشت سیاستی مدیریت مصرف و اصلاح الگوی انرژی',
        'owner_name_fa' => 'دبیر گروه انرژی و صنعت',
        'visibility_note_fa' => 'اطلاعات عمومی مسئله؛ جزئیات کارگروه مخصوص اعضای پذیرفته‌شده است.',
        'timeframe_fa' => 'سه هفته پس از تشکیل گروه',
        'skills_json' => json_encode(['فناوری', 'اقتصاد انرژی', 'تجربهٔ اجرایی'], JSON_UNESCAPED_UNICODE),
        'priority_level' => 'high',
        'icon' => 'bulb',
        'sort_order' => 40,
        'only_enrich_missing' => true,
    ],
];

$checkStmt = $pdo->prepare('SELECT * FROM sharaf_issues WHERE id = :id LIMIT 1');
$insertStmt = $pdo->prepare(
    'INSERT INTO sharaf_issues (
        id, title_fa, subtitle_fa, summary_fa, commission_name, description_fa,
        expected_output_fa, owner_name_fa, visibility_note_fa, timeframe_fa,
        skills_json, priority_level, icon, is_active, sort_order
    ) VALUES (
        :id, :title_fa, :subtitle_fa, :summary_fa, :commission_name, :description_fa,
        :expected_output_fa, :owner_name_fa, :visibility_note_fa, :timeframe_fa,
        :skills_json, :priority_level, :icon, 1, :sort_order
    )'
);
$enrichStmt = $pdo->prepare(
    'UPDATE sharaf_issues SET
        summary_fa = COALESCE(NULLIF(summary_fa, ""), :summary_fa),
        expected_output_fa = COALESCE(NULLIF(expected_output_fa, ""), :expected_output_fa),
        owner_name_fa = COALESCE(NULLIF(owner_name_fa, ""), :owner_name_fa),
        visibility_note_fa = COALESCE(NULLIF(visibility_note_fa, ""), :visibility_note_fa),
        timeframe_fa = COALESCE(NULLIF(timeframe_fa, ""), :timeframe_fa),
        skills_json = COALESCE(skills_json, :skills_json),
        sort_order = CASE WHEN sort_order = 100 THEN :sort_order ELSE sort_order END
     WHERE id = :id'
);

foreach ($seedIssues as $seed) {
    $checkStmt->execute(['id' => $seed['id']]);
    $existing = $checkStmt->fetch(PDO::FETCH_ASSOC);
    if (!$existing) {
        $insertStmt->execute([
            'id' => $seed['id'],
            'title_fa' => $seed['title_fa'],
            'subtitle_fa' => $seed['subtitle_fa'],
            'summary_fa' => $seed['summary_fa'],
            'commission_name' => $seed['commission_name'],
            'description_fa' => $seed['description_fa'],
            'expected_output_fa' => $seed['expected_output_fa'],
            'owner_name_fa' => $seed['owner_name_fa'],
            'visibility_note_fa' => $seed['visibility_note_fa'],
            'timeframe_fa' => $seed['timeframe_fa'],
            'skills_json' => $seed['skills_json'],
            'priority_level' => $seed['priority_level'],
            'icon' => $seed['icon'],
            'sort_order' => $seed['sort_order'],
        ]);
        echo "  + Inserted issue '{$seed['id']}'\n";
    } else {
        $enrichStmt->execute([
            'id' => $seed['id'],
            'summary_fa' => $seed['summary_fa'],
            'expected_output_fa' => $seed['expected_output_fa'],
            'owner_name_fa' => $seed['owner_name_fa'],
            'visibility_note_fa' => $seed['visibility_note_fa'],
            'timeframe_fa' => $seed['timeframe_fa'],
            'skills_json' => $seed['skills_json'],
            'sort_order' => $seed['sort_order'],
        ]);
        echo "  * Enriched existing issue '{$seed['id']}'\n";
    }
}

// Seed default workgroups & invitations for access and innovation if missing
$wgCheck = $pdo->prepare('SELECT COUNT(*) FROM sharaf_workgroups WHERE issue_id = :id');
$wgInsert = $pdo->prepare(
    'INSERT INTO sharaf_workgroups (issue_id, name_fa, lead_name, target_role, status)
     VALUES (:issue_id, :name_fa, :lead_name, :target_role, "active")'
);
$seedWorkgroups = [
    ['issue_id' => 'access', 'name_fa' => 'کارگروه مناسب‌سازی معابر و فضای شهری', 'lead_name' => 'دکتر مریم کریمی', 'target_role' => 'ngo'],
    ['issue_id' => 'innovation', 'name_fa' => 'کارگروه سندباکس و پایلوت فناوری‌های شهری', 'lead_name' => 'مهندس پارسا تابش', 'target_role' => 'innovation'],
];
foreach ($seedWorkgroups as $wg) {
    $wgCheck->execute(['id' => $wg['issue_id']]);
    if ((int) $wgCheck->fetchColumn() === 0) {
        $wgInsert->execute($wg);
        echo "  + Seeded workgroup for '{$wg['issue_id']}'\n";
    }
}

$invCheck = $pdo->prepare('SELECT COUNT(*) FROM sharaf_invitations WHERE issue_id = :id');
$invInsert = $pdo->prepare(
    'INSERT INTO sharaf_invitations (issue_id, target_role_id, title_fa, task_description_fa, required_skills, status)
     VALUES (:issue_id, :target_role_id, :title_fa, :task_description_fa, :required_skills, "open")'
);
$seedInvitations = [
    [
        'issue_id' => 'access',
        'target_role_id' => 'academia',
        'title_fa' => 'فراخوان ارزیابی استانداردهای دسترسی‌پذیری فضاهای عمومی',
        'task_description_fa' => 'مرور شاخص‌های حقوقی و شهرسازی دسترسی‌پذیری برای سالمندان و توان‌یابان و ارائه پیشنهادهای اصلاح آیین‌نامه.',
        'required_skills' => 'شهرسازی، حقوق شهری، تجربهٔ میدانی',
    ],
    [
        'issue_id' => 'access',
        'target_role_id' => 'student',
        'title_fa' => 'مشارکت در مستندسازی نقاط حادثه‌خیز و موانع پیاده‌روها',
        'task_description_fa' => 'بررسی دو محدوده پرتردد و ثبت مشاهدات کوتاه درباره موانع دسترسی عمومی.',
        'required_skills' => 'مشاهده میدانی، گزارش‌نویسی',
    ],
    [
        'issue_id' => 'innovation',
        'target_role_id' => 'innovation',
        'title_fa' => 'فراخوان طراحی پایلوت راهکارهای فناورانه بدون نیاز به تغییر قانون',
        'task_description_fa' => 'شناسایی موانع تدارکات و استاندارد برای اجرای آزمایشی راهکارهای دانش‌بنیان در دستگاه‌های اجرایی.',
        'required_skills' => 'فناوری، ارزیابی، مدیریت پروژه',
    ],
    [
        'issue_id' => 'innovation',
        'target_role_id' => 'student',
        'title_fa' => 'تحلیل تجربهٔ استارتاپ‌ها در تعامل با مقررات دستگاه‌های عمومی',
        'task_description_fa' => 'مقایسه دو مانع پرتکرار پیش روی شرکت‌های نوپا و طرح پرسش دقیق برای کارگروه.',
        'required_skills' => 'پژوهش، تحلیل، فناوری',
    ],
];
foreach ($seedInvitations as $inv) {
    $invCheck->execute(['id' => $inv['issue_id']]);
    if ((int) $invCheck->fetchColumn() === 0) {
        $invInsert->execute($inv);
        echo "  + Seeded invitations for '{$inv['issue_id']}'\n";
    }
}

echo "Sharaf Issues enrichment migration finished successfully.\n";
