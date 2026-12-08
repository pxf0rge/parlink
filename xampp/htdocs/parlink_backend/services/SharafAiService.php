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
    private array $aiConfig;

    public function __construct(
        private readonly PDO $db,
        private readonly array $config
    ) {
        $this->aiConfig = $this->resolveAiConfig($config);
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

        // Call configured upstream LLM directly, falling back cleanly if upstream fails
        $engine = 'parlink_ai_nemotron';
        try {
            $rawResponse = $this->callUpstreamLlm($systemPrompt, $userPrompt);
            $structured = $this->parseJsonResponse($rawResponse, $topic, $text, $mode, $roleMeta);
        } catch (Throwable $e) {
            error_log("SharafAiService warning: LLM upstream unavailable ({$e->getMessage()}), using policy heuristic fallback.");
            $engine = 'policy_heuristic_fallback';
            $structured = $this->buildHeuristicFallback($topic, $text, $mode, $roleMeta);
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

    private function callUpstreamLlm(string $systemPrompt, string $userPrompt): string
    {
        $ai = is_array($this->aiConfig['ai'] ?? null) ? $this->aiConfig['ai'] : $this->aiConfig;
        $baseUrl = rtrim((string) ($ai['base_url'] ?? 'https://nproxy.pxforge.workers.dev/v1'), '/');
        $endpoint = str_ends_with($baseUrl, '/chat/completions')
            ? $baseUrl
            : $baseUrl . '/chat/completions';

        $payload = json_encode([
            'model' => (string) ($ai['model'] ?? 'nvidia/nemotron-3.5-lightning-30b-a3b'),
            'messages' => [
                ['role' => 'system', 'content' => $systemPrompt],
                ['role' => 'user', 'content' => $userPrompt],
            ],
            'max_tokens' => 2000,
            'temperature' => 0.35,
            'chat_template_kwargs' => ['enable_thinking' => false],
        ], JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES);

        $ch = curl_init($endpoint);
        curl_setopt_array($ch, [
            CURLOPT_POST => true,
            CURLOPT_POSTFIELDS => $payload,
            CURLOPT_HTTPHEADER => [
                'Authorization: Bearer ' . (string) ($ai['api_key'] ?? ''),
                'Content-Type: application/json; charset=utf-8',
                'Accept: application/json',
                'User-Agent: Parlink-Backend-SharafAi/2.0',
            ],
            CURLOPT_RETURNTRANSFER => true,
            CURLOPT_TIMEOUT => (int) ($ai['timeout_seconds'] ?? 45),
            CURLOPT_CONNECTTIMEOUT => 15,
            CURLOPT_SSL_VERIFYPEER => true,
        ]);

        $responseBody = curl_exec($ch);
        $curlErrno = curl_errno($ch);
        $curlError = curl_error($ch);
        $httpCode = (int) curl_getinfo($ch, CURLINFO_HTTP_CODE);
        curl_close($ch);

        if ($curlErrno !== 0 || $responseBody === false || $httpCode >= 400) {
            throw new RuntimeException("AI upstream error (HTTP {$httpCode}): {$curlError}");
        }

        $decoded = json_decode((string) $responseBody, true);
        $message = $decoded['choices'][0]['message'] ?? null;
        if (!is_array($message)) {
            throw new RuntimeException("Invalid AI upstream response payload.");
        }

        $content = trim((string) ($message['content'] ?? ''));
        if ($content === '') {
            throw new RuntimeException("Empty structured content from AI upstream.");
        }

        return $content;
    }

    private function buildHeuristicFallback(string $topic, string $text, int $mode, array $roleMeta): array
    {
        $summaryPrefix = match ($mode) {
            1 => 'پالایش و ساختاربندی شواهد: ',
            2 => 'نقد اجرایی و پرسش تکمیلی: ',
            default => 'صورت‌بندی اولیه مسئله: ',
        };

        $points = match ($mode) {
            1 => [
                'تفکیک مشاهدات مستند و گزارش‌های محلی از تحلیل و برداشت کارشناسی درباره ' . $topic,
                'تطبیق داده‌های ورودی با محدوده مکانی، زمانی و صلاحیت دستگاه متولی',
                'مشخص‌کردن شاخص‌های قابل‌سنجش برای ارزیابی اثرگذاری در کارگروه',
            ],
            2 => [
                'بررسی گره‌های هماهنگی بین‌دستگاهی و موانع آیین‌نامه‌ای در موضوع ' . $topic,
                'ارزیابی بار مالی، ذی‌نفعان درگیر و شرایط توقف یا اصلاح اجرا',
                'تدوین پرسش دقیق برای طرح در نشست تخصصی یا استعلام از مسئول گروه',
            ],
            default => [
                'شناسایی ابعاد راهبردی و اولویت‌های تقنینی مسئله ' . $topic,
                'بررسی ظرفیت‌های اجرایی دستگاه‌های متولی و ارزیابی خلأهای قانونی موجود',
                'ضرورت مشارکت نخبگان و ارائه شواهد میدانی مستند به کارگروه تخصصی',
            ],
        };

        return [
            'structured_title' => 'صورت‌بندی سیاستی: ' . mb_substr($topic, 0, 60),
            'summary' => $summaryPrefix . mb_substr($text, 0, 320),
            'key_points' => $points,
            'evidence_gap' => $this->defaultEvidenceGap($text, $topic),
            'recommended_kind' => $roleMeta['kind'],
            'policy_implications' => 'تنظیم یادداشت کارشناسی و پیگیری مستند در کارگروه تخصصی جهت انعکاس در بسته سیاستی مجلس شورای اسلامی',
        ];
    }

    private function defaultEvidenceGap(string $text, string $topic): string
    {
        if (preg_match('/منبع|شاهد|پژوهش|مشاهده|آمار|گزارش/u', $text) === 1) {
            return "متن شما به شاهد یا منبع اشاره دارد؛ دامنه زمانی، روش اندازه‌گیری و محدودیت‌های تعمیم آن پیرامون «{$topic}» باید پیش از ارسال نهایی روشن شود.";
        }
        return "در متن ورودی، منبع مستند یا شاهد کمی/میدانی مشخص نشده است؛ پیش از ثبت نهایی، مرجع استناد و موارد نامعلوم پیرامون «{$topic}» را اضافه کنید.";
    }

    private function parseJsonResponse(string $raw, string $fallbackTopic, string $fallbackText, int $mode, array $roleMeta): array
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

        $fallback = $this->buildHeuristicFallback($fallbackTopic, $fallbackText, $mode, $roleMeta);
        $cleanText = trim((string) $clean);
        // Only surface raw prose as summary when it contains Persian text and not raw English reasoning traces
        if ($cleanText !== '' && preg_match('/[\x{0600}-\x{06FF}]/u', $cleanText) === 1 && !str_contains($cleanText, 'thinking process')) {
            $fallback['summary'] = $cleanText;
        }
        return $fallback;
    }

    private function resolveAiConfig(array $config): array
    {
        $ai = $config['ai'] ?? [];
        $apiKey = trim((string) ($ai['api_key'] ?? ''));

        if ($apiKey === '' || str_starts_with($apiKey, 'sk-')) {
            $envKey = getenv('AI_UPSTREAM_KEY');
            $apiKey = trim((string) ($envKey !== false ? $envKey : ($_ENV['AI_UPSTREAM_KEY'] ?? '')));
        }

        $baseUrl = trim((string) ($ai['base_url'] ?? ''));
        if ($baseUrl === '' || str_contains($baseUrl, 'gapgpt.app')) {
            $baseUrl = (string) (getenv('AI_UPSTREAM_URL') ?: 'https://nproxy.pxforge.workers.dev/v1');
        }

        $model = trim((string) ($ai['model'] ?? ''));
        if ($model === '' || str_contains(strtolower($model), 'gapgpt') || str_contains(strtolower($model), 'gpt-5')) {
            $model = 'nvidia/nemotron-3.5-lightning-30b-a3b';
        }

        $ai['api_key'] = $apiKey;
        $ai['base_url'] = $baseUrl;
        $ai['model'] = $model;
        $ai['provider'] = 'nvidia_nemotron';
        $ai['timeout_seconds'] = (int) ($ai['timeout_seconds'] ?? 60);

        $newConfig = $config;
        $newConfig['ai'] = $ai;
        return $newConfig;
    }
}
