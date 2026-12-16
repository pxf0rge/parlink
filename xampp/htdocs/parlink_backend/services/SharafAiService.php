<?php

declare(strict_types=1);

namespace Parlink\Services;

use PDO;
use Throwable;
use RuntimeException;
use InvalidArgumentException;
use JsonException;

final class SharafAiService
{
    private readonly GapGptClient $gptClient;

    public function __construct(
        private readonly PDO $db,
        private readonly array $config,
        ?GapGptClient $gptClient = null
    ) {
        $this->gptClient = $gptClient ?? new GapGptClient($this->config);
    }

    private const ALLOWED_KINDS = [
        'research',
        'pilot',
        'lesson',
        'field',
        'assignment',
        'question',
        'issue',
        'output',
        'support',
    ];

    public function generate(int $userId, array $data): array
    {
        $issueId = trim((string) ($data['issue_id'] ?? 'water'));
        if ($issueId === '') {
            $issueId = 'water';
        }
        $mode = (int) ($data['mode'] ?? 0);
        if ($mode < 0 || $mode > 2) {
            $mode = 0;
        }
        $topic = trim((string) ($data['topic'] ?? ''));
        $text = trim((string) ($data['text'] ?? ''));
        $roleId = trim((string) ($data['role_id'] ?? 'university_prof'));
        $requestedModeTitle = trim((string) ($data['mode_title'] ?? ''));

        if ($topic === '' || $text === '') {
            throw new InvalidArgumentException("موضوع و متن اولیه پیشنهاد یا مشاهده الزامی است.");
        }

        $issueCtx = $this->resolveIssueContext($issueId);
        $roleMeta = $this->resolveRoleMeta($roleId);

        $promptsConfig = require __DIR__ . '/../config/ai_prompts.php';
        $modeConfig = $promptsConfig['modes'][$mode] ?? $promptsConfig['modes'][0];
        $systemPrompt = $modeConfig['system_prompt'];
        $modeLabel = $requestedModeTitle !== '' ? $requestedModeTitle : (string) $modeConfig['name'];

        $userPrompt = implode("\n", [
            "نقش کاربر در شبکه شرف: {$roleMeta['title']}",
            "مسئله راهبردی: {$issueCtx['title']} (شناسه: {$issueId} - {$issueCtx['commission']})",
            "حالت تحلیل درخواستی: {$modeLabel}",
            "موضوع کار: {$topic}",
            "متن، مشاهده یا پرسش ورودی کاربر:\n{$text}",
        ]);

        // Call official GapGPT client directly (no alternative provider or fabricated fallback)
        $engine = 'gapgpt';
        try {
            $rawResponse = $this->gptClient->chat([
                ['role' => 'system', 'content' => $systemPrompt],
                ['role' => 'user', 'content' => $userPrompt],
            ], null, 2000);
            $structured = $this->parseJsonResponse($rawResponse);
        } catch (Throwable $e) {
            error_log('SharafAiService error: GapGPT call failed (' . $e->getMessage() . ')');
            throw new RuntimeException(
                'سرویس هوش مصنوعی GapGPT در حال حاضر در دسترس نیست. لطفاً کمی بعد دوباره تلاش کنید.',
                503,
                $e
            );
        }

        if (empty($structured['recommended_kind']) || !in_array((string) $structured['recommended_kind'], self::ALLOWED_KINDS, true)) {
            $structured['recommended_kind'] = $roleMeta['kind'];
        }
        if (empty($structured['evidence_gap'])) {
            $structured['evidence_gap'] = $this->defaultEvidenceGap($text, $topic);
        }

        $structured['engine'] = $engine;
        $structured['role_id'] = $roleMeta['id'];

        // Save into sharaf_ai_drafts table
        $stmt = $this->db->prepare(
            'INSERT INTO sharaf_ai_drafts (
                user_id, issue_id, mode, topic, prompt_text, generated_result
            ) VALUES (
                :user_id, :issue_id, :mode, :topic, :prompt_text, :generated_result
            )'
        );
        $stmt->execute([
            'user_id' => $userId,
            'issue_id' => $issueId,
            'mode' => $mode,
            'topic' => $topic,
            'prompt_text' => $text,
            'generated_result' => json_encode($structured, JSON_UNESCAPED_UNICODE),
        ]);

        $draftId = (int) $this->db->lastInsertId();

        return [
            'success' => true,
            'draft_id' => $draftId,
            'issue_id' => $issueId,
            'issue_title' => $issueCtx['title'],
            'mode' => $mode,
            'mode_name' => $modeLabel,
            'result' => $structured,
        ];
    }

    public function getSavedDrafts(int $userId): array
    {
        $stmt = $this->db->prepare(
            'SELECT d.*, COALESCE(i.title_fa, d.issue_id) AS issue_title
             FROM sharaf_ai_drafts d
             LEFT JOIN sharaf_issues i ON i.id = d.issue_id
             WHERE d.user_id = :u
             ORDER BY d.created_at DESC, d.id DESC'
        );
        $stmt->execute(['u' => $userId]);
        $rows = $stmt->fetchAll(PDO::FETCH_ASSOC);

        foreach ($rows as &$r) {
            $r['id'] = (int) $r['id'];
            $r['user_id'] = (int) $r['user_id'];
            $r['mode'] = (int) $r['mode'];
            $r['generated_result'] = json_decode((string) ($r['generated_result'] ?? '{}'), true) ?: [];
        }
        return $rows;
    }

    public function deleteSavedDraft(int $userId, int $draftId): void
    {
        if ($draftId <= 0) {
            throw new InvalidArgumentException("شناسه پیش‌نویس نامعتبر است.");
        }

        $stmt = $this->db->prepare(
            'DELETE FROM sharaf_ai_drafts WHERE id = :id AND user_id = :u'
        );
        $stmt->execute([
            'id' => $draftId,
            'u' => $userId,
        ]);

        if ($stmt->rowCount() === 0) {
            throw new RuntimeException("پیش‌نویس مورد نظر یافت نشد یا متعلق به شما نیست.");
        }
    }

    private function resolveIssueContext(string $issueId): array
    {
        $stmt = $this->db->prepare(
            'SELECT id, title_fa, commission_name FROM sharaf_issues WHERE id = :id LIMIT 1'
        );
        $stmt->execute(['id' => $issueId]);
        $row = $stmt->fetch(PDO::FETCH_ASSOC);

        if ($row) {
            return [
                'id' => (string) $row['id'],
                'title' => (string) $row['title_fa'],
                'commission' => (string) ($row['commission_name'] ?? 'کمیسیون تخصصی مجلس'),
            ];
        }

        return [
            'id' => $issueId,
            'title' => $issueId,
            'commission' => 'شبکه راهبردی فرهیختگان مجلس',
        ];
    }

    private function resolveRoleMeta(string $roleId): array
    {
        return match ($roleId) {
            'university_prof', 'academia' => [
                'id' => 'university_prof',
                'title' => 'استاد و هیئت علمی دانشگاه',
                'kind' => 'research',
            ],
            'specialist', 'expert', 'retired_expert' => [
                'id' => 'specialist',
                'title' => 'کارشناس و متخصص ارشد اجرایی',
                'kind' => 'lesson',
            ],
            'young_innovator', 'innovation', 'tech_company' => [
                'id' => 'young_innovator',
                'title' => 'نوآور و مجموعه فناور و دانش‌بنیان',
                'kind' => 'pilot',
            ],
            'civic_lead', 'ngo', 'civil_activist' => [
                'id' => 'civic_lead',
                'title' => 'تشکل، سمن و دیده‌بان اجتماعی',
                'kind' => 'field',
            ],
            'press_rep', 'media', 'journalist' => [
                'id' => 'press_rep',
                'title' => 'خبرنگار و تحلیل‌گر رسانه‌ای',
                'kind' => 'question',
            ],
            'student', 'school', 'school_student' => [
                'id' => 'student',
                'title' => 'دانشجو و پژوهشگر جوان',
                'kind' => 'assignment',
            ],
            'mp_rep', 'mp_office' => [
                'id' => 'mp_rep',
                'title' => 'نماینده و دفتر تقنینی مجلس',
                'kind' => 'issue',
            ],
            default => [
                'id' => 'university_prof',
                'title' => 'عضو شبکه راهبردی فرهیختگان',
                'kind' => 'research',
            ],
        };
    }

    private function defaultEvidenceGap(string $text, string $topic): string
    {
        if (preg_match('/منبع|شاهد|پژوهش|مشاهده|آمار|گزارش/u', $text) === 1) {
            return "متن شما به شاهد یا منبع اشاره دارد؛ دامنه زمانی، روش اندازه‌گیری و محدودیت‌های تعمیم آن پیرامون «{$topic}» باید پیش از ارسال نهایی روشن شود.";
        }
        return "در متن ورودی، منبع مستند یا شاهد کمی/میدانی مشخص نشده است؛ پیش از ثبت نهایی، مرجع استناد و موارد نامعلوم پیرامون «{$topic}» را اضافه کنید.";
    }

    private function parseJsonResponse(string $raw): array
    {
        $clean = preg_replace('/^```(?:json)?\s*/i', '', trim($raw));
        $clean = preg_replace('/\s*```$/', '', (string) $clean);

        try {
            $parsed = json_decode((string) $clean, true, 512, JSON_THROW_ON_ERROR);
            if (is_array($parsed) && !empty($parsed['structured_title'])) {
                return $parsed;
            }
        } catch (JsonException) {
            // Check regex extraction below
        }

        if (preg_match('/\{[\s\S]*"structured_title"[\s\S]*\}/u', $raw, $m)) {
            $extracted = json_decode($m[0], true);
            if (is_array($extracted) && !empty($extracted['structured_title'])) {
                return $extracted;
            }
        }

        throw new RuntimeException('GAPGPT_MALFORMED_STRUCTURED_RESPONSE');
    }
}
