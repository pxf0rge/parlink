<?php

declare(strict_types=1);

namespace Parlink\Services;

use PDO;
use RuntimeException;
use InvalidArgumentException;
use Parlink\Models\SharafParliamentPacket;
use Parlink\Models\SharafRecord;
use Parlink\Models\SharafIssue;
use Parlink\Models\SharafUser;

final class SharafParliamentService
{
    private readonly SharafParliamentPacket $packetModel;
    private readonly SharafRecord $recordModel;
    private readonly SharafIssue $issueModel;
    private readonly SharafUser $userModel;

    public function __construct(private readonly PDO $db)
    {
        $this->packetModel = new SharafParliamentPacket($this->db);
        $this->recordModel = new SharafRecord($this->db);
        $this->issueModel = new SharafIssue($this->db);
        $this->userModel = new SharafUser($this->db);
    }

    public function getPipeline(string $issueId): array
    {
        $issue = $this->issueModel->findById($issueId);
        if (!$issue) {
            throw new RuntimeException("مسئله راهبردی مورد نظر یافت نشد.");
        }

        $rawRecords = $this->recordModel->getByIssue($issueId);
        $allRecords = array_values(array_filter(
            $rawRecords,
            static fn (array $r): bool => !in_array((string) ($r['status'] ?? ''), ['draft', 'archived'], true)
        ));
        $submittedCount = count($allRecords);

        $approvedRecords = array_values(array_filter(
            $allRecords,
            static fn (array $r): bool => in_array((string) ($r['status'] ?? ''), ['approved', 'packet_ready'], true)
        ));
        foreach ($approvedRecords as &$rec) {
            if (((string) ($rec['author_role'] ?? '')) === 'school') {
                $rec['author_name'] = 'دانش‌آموز پژوهشگر';
                $rec['author_org'] = 'مدرسه';
            }
        }
        unset($rec);
        $approvedCount = count($approvedRecords);

        $packet = $this->packetModel->findByIssue($issueId);

        $step1 = [
            'step' => 1,
            'title' => 'مشارکت‌های ثبت‌شده نخبگان و متخصصان',
            'status' => $submittedCount > 0 ? 'completed' : 'in_progress',
            'count' => $submittedCount,
        ];

        $step2 = [
            'step' => 2,
            'title' => 'داوری و ارزیابی کارگروه‌های تخصصی',
            'status' => $approvedCount > 0 ? 'completed' : ($submittedCount > 0 ? 'in_progress' : 'waiting'),
            'count' => $approvedCount,
        ];

        $step3 = [
            'step' => 3,
            'title' => 'تلفیق بسته سیاستی توسط دبیرخانه شبکه',
            'status' => $packet ? 'completed' : ($approvedCount > 0 ? 'in_progress' : 'waiting'),
            'packet_ref' => $packet['packet_ref'] ?? null,
            'packet_id' => $packet['id'] ?? null,
        ];

        $step4 = [
            'step' => 4,
            'title' => 'ارزیابی دفتر نماینده و کمیسیون مجلس',
            'status' => !empty($packet['mp_question_text']) || in_array((string) ($packet['status'] ?? ''), ['submitted_to_commission', 'question_received', 'reviewed_by_mp', 'incorporated'], true) ? 'completed' : ($packet ? 'in_progress' : 'waiting'),
            'has_inquiry' => !empty($packet['mp_question_text']),
        ];

        $step5 = [
            'step' => 5,
            'title' => 'ابلاغ بازخورد کمیسیون و اعلام اثرگذاری',
            'status' => !empty($packet['mp_feedback_text']) || ((string) ($packet['status'] ?? '')) === 'incorporated' ? 'completed' : 'waiting',
            'feedback' => $packet['mp_feedback_text'] ?? null,
        ];

        $stepsList = [$step1, $step2, $step3, $step4, $step5];

        return [
            'issue' => [
                'id' => $issue['id'],
                'title' => $issue['title_fa'],
                'title_fa' => $issue['title_fa'],
                'commission_name' => $issue['commission_name'],
            ],
            'issue_id' => $issue['id'],
            'issue_title' => $issue['title_fa'],
            'pipeline_steps' => $stepsList,
            'steps' => $stepsList,
            'packet' => $packet,
            'approved_records' => $approvedRecords,
            'records_summary' => [
                'total_submitted' => $submittedCount,
                'total_approved' => $approvedCount,
            ],
            'digest_pdf_url' => "/api/sharaf/parliament/digest/{$issueId}.pdf",
        ];
    }

    public function compilePacket(array $user, array $data): array
    {
        $role = (string) ($user['role_id'] ?? '');
        $allowed = ['workgroup_lead', 'network_secretary', 'mp_office', 'admin'];

        if (!in_array($role, $allowed, true) && empty($user['is_coordinator'])) {
            throw new RuntimeException("تنها دبیران کارگروه و دبیرخانه شبکه شرف مجاز به تلفیق بسته مجلس هستند.");
        }

        $issueId = trim((string) ($data['issue_id'] ?? ''));
        $title = trim((string) ($data['title'] ?? ''));
        $summary = trim((string) ($data['summary'] ?? ''));
        $recordIds = (array) ($data['record_ids'] ?? []);

        if ($issueId === '' || $title === '' || empty($recordIds)) {
            throw new InvalidArgumentException("شناسه مسئله، عنوان بسته و حداقل یک رکورد مشارکت تایید شده الزامی است.");
        }

        $this->db->beginTransaction();
        try {
            $packetId = $this->packetModel->createPacket($issueId, $title, $summary, $recordIds);

            // Update records status to 'packet_ready' and award authors 'parliament_bridge' badge
            foreach ($recordIds as $recId) {
                $this->recordModel->setStatus((string) $recId, 'packet_ready');
                $rec = $this->recordModel->findById((string) $recId);
                if ($rec) {
                    $authorId = (int) $rec['user_id'];
                    $this->userModel->awardBadge($authorId, 'parliament_bridge');
                    $this->userModel->addImpactPoints($authorId, 30);
                }
            }

            $this->db->commit();

            $created = $this->packetModel->findByIssue($issueId);

            return [
                'success' => true,
                'message' => 'بسته رسمی سیاستی مجلس با موفقیت تدوین و کد رهگیری یکتا صادر گردید.',
                'packet_id' => $packetId,
                'packet_ref' => $created['packet_ref'] ?? null,
                'included_count' => count($recordIds),
            ];
        } catch (\Throwable $e) {
            $this->db->rollBack();
            throw $e;
        }
    }

    public function submitMpInquiry(array $user, string $packetId, string $questionText): array
    {
        $role = (string) ($user['role_id'] ?? '');
        $allowed = ['mp_office', 'mp_rep', 'workgroup_lead', 'network_secretary', 'admin'];
        if (!in_array($role, $allowed, true) && empty($user['is_coordinator'])) {
            throw new RuntimeException("تنها دفتر نماینده، کمیسیون تخصصی و دبیرخانه مجاز به ثبت استعلام نظارتی روی بسته هستند.");
        }

        $question = trim($questionText);
        if ($question === '') {
            throw new InvalidArgumentException("متن پرسش یا درخواست شفاف‌سازی نماینده الزامی است.");
        }

        $success = $this->packetModel->attachMpQuestion($packetId, $question);
        if (!$success) {
            throw new RuntimeException("بسته سیاستی مورد نظر یافت نشد.");
        }

        return [
            'success' => true,
            'message' => 'پرسش تکمیلی نماینده با موفقیت ثبت شد و به کارگروه ارجاع گردید.',
            'packet_id' => $packetId,
            'status' => 'question_received',
        ];
    }
}
