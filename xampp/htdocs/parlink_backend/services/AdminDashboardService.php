<?php

declare(strict_types=1);

namespace Parlink\Services;

use PDO;

final class AdminDashboardService
{
    public function __construct(private readonly PDO $db)
    {
    }

    public function summary(): array
    {
        return [
            'generatedAt' => date('c'),
            'counts' => $this->counts(),
            'queues' => $this->queues(),
            'lawGame' => $this->lawGameSnapshot(),
            'sharaf' => $this->sharafSnapshot(),
            'recent' => $this->recentActivity(),
            'roadmap' => $this->roadmapModules(),
            'server' => $this->serverStatus(),
        ];
    }

    /** @return array<string, int> */
    private function counts(): array
    {
        return [
            'citizens' => $this->countUsers('citizen'),
            'representativesUsers' => $this->countUsers('representative'),
            'admins' => $this->countUsers('admin'),
            'activeUsers' => $this->scalarInt(
                "SELECT COUNT(*) FROM users WHERE is_active = 1 AND deleted_at IS NULL"
            ),
            'representativesCatalog' => $this->tableExists('representatives')
                ? $this->scalarInt('SELECT COUNT(*) FROM representatives')
                : 0,
            'laws' => $this->tableExists('laws')
                ? $this->scalarInt('SELECT COUNT(*) FROM laws')
                : 0,
            'suggestions' => $this->tableExists('suggestions')
                ? $this->scalarInt('SELECT COUNT(*) FROM suggestions')
                : 0,
            'suggestionsHot' => $this->tableExists('suggestions')
                ? $this->scalarInt('SELECT COUNT(*) FROM suggestions WHERE support_count >= 10')
                : 0,
            'mediaOrganizations' => $this->tableExists('media_organizations')
                ? $this->scalarInt('SELECT COUNT(*) FROM media_organizations')
                : 0,
            'mediaApproved' => $this->tableExists('media_organizations')
                ? $this->scalarInt(
                    "SELECT COUNT(*) FROM media_organizations WHERE verification_status = 'approved'"
                )
                : 0,
            'supportRequests' => $this->tableExists('support_requests')
                ? $this->scalarInt('SELECT COUNT(*) FROM support_requests')
                : 0,
            'networkMessages' => $this->tableExists('network_messages')
                ? $this->scalarInt('SELECT COUNT(*) FROM network_messages')
                : 0,
            'lawGameQuestions' => $this->tableExists('law_game_questions')
                ? $this->scalarInt('SELECT COUNT(*) FROM law_game_questions')
                : 0,
            'lawGameAttempts' => $this->tableExists('law_game_attempts')
                ? $this->scalarInt('SELECT COUNT(*) FROM law_game_attempts')
                : 0,
        ];
    }

    /** @return array<string, int> */
    private function queues(): array
    {
        return [
            'mediaPending' => $this->tableExists('media_organizations')
                ? $this->scalarInt(
                    "SELECT COUNT(*) FROM media_organizations WHERE verification_status = 'pending'"
                )
                : 0,
            'supportOpen' => $this->tableExists('support_requests')
                ? $this->scalarInt(
                    "SELECT COUNT(*) FROM support_requests
                     WHERE status IN ('submitted','under_review')"
                )
                : 0,
            'mediaInterviewsPending' => $this->tableExists('media_interview_requests')
                ? $this->scalarInt(
                    "SELECT COUNT(*) FROM media_interview_requests WHERE status = 'pending'"
                )
                : 0,
            'sharafRecordsPending' => $this->tableExists('sharaf_records')
                ? $this->scalarInt(
                    "SELECT COUNT(*) FROM sharaf_records
                     WHERE kind NOT IN ('assignment', 'student', 'mission')
                       AND status IN ('submitted', 'reviewing')"
                )
                : 0,
            'sharafStudentPending' => $this->tableExists('sharaf_records')
                ? $this->scalarInt(
                    "SELECT COUNT(*) FROM sharaf_records
                     WHERE kind IN ('assignment', 'student', 'mission')
                       AND status IN ('submitted', 'reviewing')"
                )
                : 0,
            'sharafCollabsPending' => $this->tableExists('sharaf_collaborations')
                ? $this->scalarInt(
                    "SELECT COUNT(*) FROM sharaf_collaborations WHERE join_status = 'pending'"
                )
                : 0,
        ];
    }

    /** @return array<string, int> */
    private function sharafSnapshot(): array
    {
        $hasRecords = $this->tableExists('sharaf_records');
        $hasPackets = $this->tableExists('sharaf_parliament_packets');

        $recordsPending = $hasRecords
            ? $this->scalarInt(
                "SELECT COUNT(*) FROM sharaf_records
                 WHERE kind NOT IN ('assignment', 'student', 'mission')
                   AND status IN ('submitted', 'reviewing')"
            )
            : 0;
        $studentPending = $hasRecords
            ? $this->scalarInt(
                "SELECT COUNT(*) FROM sharaf_records
                 WHERE kind IN ('assignment', 'student', 'mission')
                   AND status IN ('submitted', 'reviewing')"
            )
            : 0;

        return [
            'membersTotal' => $this->tableExists('sharaf_users')
                ? $this->scalarInt('SELECT COUNT(*) FROM sharaf_users')
                : 0,
            'activeIssues' => $this->tableExists('sharaf_issues')
                ? $this->scalarInt('SELECT COUNT(*) FROM sharaf_issues WHERE is_active = 1')
                : 0,
            'recordsSubmittedPending' => $recordsPending,
            'studentMissionsPending' => $studentPending,
            'pendingReviewTotal' => $recordsPending + $studentPending,
            'pendingCollaborations' => $this->tableExists('sharaf_collaborations')
                ? $this->scalarInt("SELECT COUNT(*) FROM sharaf_collaborations WHERE join_status = 'pending'")
                : 0,
            'openInvitations' => $this->tableExists('sharaf_invitations')
                ? $this->scalarInt("SELECT COUNT(*) FROM sharaf_invitations WHERE status = 'open'")
                : 0,
            'approvedRecords' => $hasRecords
                ? $this->scalarInt("SELECT COUNT(*) FROM sharaf_records WHERE status IN ('approved', 'packet_ready')")
                : 0,
            'parliamentPackets' => $hasPackets
                ? $this->scalarInt('SELECT COUNT(*) FROM sharaf_parliament_packets')
                : 0,
            'incorporatedPackets' => $hasPackets
                ? $this->scalarInt("SELECT COUNT(*) FROM sharaf_parliament_packets WHERE status = 'incorporated'")
                : 0,
            'activeEvents' => $this->tableExists('sharaf_events')
                ? $this->scalarInt('SELECT COUNT(*) FROM sharaf_events WHERE is_active = 1')
                : 0,
            'workspaceMessages' => $this->tableExists('sharaf_workspace_messages')
                ? $this->scalarInt('SELECT COUNT(*) FROM sharaf_workspace_messages')
                : 0,
        ];
    }

    /** @return array<string, int|float> */
    private function lawGameSnapshot(): array
    {
        if (!$this->tableExists('law_game_attempts')) {
            return [
                'attempts' => 0,
                'completed' => 0,
                'avgCombo' => 0,
                'categories' => 0,
            ];
        }
        $attempts = $this->scalarInt('SELECT COUNT(*) FROM law_game_attempts');
        $completed = $this->scalarInt(
            "SELECT COUNT(*) FROM law_game_attempts WHERE status = 'completed'"
        );
        $avgCombo = (float) $this->db->query(
            'SELECT COALESCE(AVG(combo_max), 0) FROM law_game_attempts'
        )->fetchColumn();
        $categories = $this->tableExists('law_game_categories')
            ? $this->scalarInt('SELECT COUNT(*) FROM law_game_categories')
            : 0;

        return [
            'attempts' => $attempts,
            'completed' => $completed,
            'avgCombo' => round($avgCombo, 1),
            'categories' => $categories,
        ];
    }

    /** @return list<array{type:string,title:string,meta:string,at:string}> */
    private function recentActivity(): array
    {
        $items = [];

        if ($this->tableExists('suggestions')) {
            $stmt = $this->db->query(
                'SELECT id, title, status, support_count, created_at
                 FROM suggestions ORDER BY id DESC LIMIT 5'
            );
            foreach ($stmt->fetchAll() ?: [] as $row) {
                $items[] = [
                    'id' => (int) $row['id'],
                    'type' => 'suggestion',
                    'title' => (string) $row['title'],
                    'meta' => sprintf(
                        'پیشنهاد · %s · حمایت %d',
                        (string) $row['status'],
                        (int) $row['support_count']
                    ),
                    'at' => (string) $row['created_at'],
                    'sort' => strtotime((string) $row['created_at']) ?: 0,
                ];
            }
        }

        if ($this->tableExists('media_organizations')) {
            $stmt = $this->db->query(
                'SELECT id, name, verification_status, created_at
                 FROM media_organizations ORDER BY id DESC LIMIT 5'
            );
            foreach ($stmt->fetchAll() ?: [] as $row) {
                $items[] = [
                    'id' => (int) $row['id'],
                    'type' => 'media',
                    'title' => (string) $row['name'],
                    'meta' => 'رسانه · ' . (string) $row['verification_status'],
                    'at' => (string) $row['created_at'],
                    'sort' => strtotime((string) $row['created_at']) ?: 0,
                ];
            }
        }

        if ($this->tableExists('support_requests')) {
            $stmt = $this->db->query(
                'SELECT id, tracking_code, category, status, created_at
                 FROM support_requests ORDER BY id DESC LIMIT 5'
            );
            foreach ($stmt->fetchAll() ?: [] as $row) {
                $items[] = [
                    'id' => (int) $row['id'],
                    'type' => 'support',
                    'title' => 'درخواست ' . (string) $row['tracking_code'],
                    'meta' => sprintf(
                        'پشتیبانی · %s · %s',
                        (string) $row['category'],
                        (string) $row['status']
                    ),
                    'at' => (string) $row['created_at'],
                    'sort' => strtotime((string) $row['created_at']) ?: 0,
                ];
            }
        }

        if ($this->tableExists('media_interview_requests')) {
            $stmt = $this->db->query(
                'SELECT id, subject, status, created_at
                 FROM media_interview_requests ORDER BY id DESC LIMIT 5'
            );
            foreach ($stmt->fetchAll() ?: [] as $row) {
                $items[] = [
                    'id' => (int) $row['id'],
                    'type' => 'interview',
                    'title' => 'مصاحبه: ' . (string) $row['subject'],
                    'meta' => 'مصاحبه با نماینده · ' . (string) $row['status'],
                    'at' => (string) $row['created_at'],
                    'sort' => strtotime((string) $row['created_at']) ?: 0,
                ];
            }
        }

        if ($this->tableExists('meetings')) {
            $stmt = $this->db->query(
                'SELECT id, subject, status, created_at
                 FROM meetings ORDER BY id DESC LIMIT 5'
            );
            foreach ($stmt->fetchAll() ?: [] as $row) {
                $items[] = [
                    'id' => (int) $row['id'],
                    'type' => 'meeting',
                    'title' => 'ملاقات: ' . (string) $row['subject'],
                    'meta' => 'ملاقات مردمی · ' . (string) $row['status'],
                    'at' => (string) $row['created_at'],
                    'sort' => strtotime((string) $row['created_at']) ?: 0,
                ];
            }
        }

        if ($this->tableExists('law_game_attempts')) {
            $stmt = $this->db->query(
                'SELECT id, user_id, level_id, status, xp_earned, created_at
                 FROM law_game_attempts ORDER BY id DESC LIMIT 5'
            );
            foreach ($stmt->fetchAll() ?: [] as $row) {
                $items[] = [
                    'id' => (int) $row['id'],
                    'type' => 'law_game',
                    'title' => 'تلاش بازی قوانین #' . (int) $row['id'],
                    'meta' => sprintf(
                        'مرحله %d · %s · XP %d',
                        (int) $row['level_id'],
                        (string) $row['status'],
                        (int) $row['xp_earned']
                    ),
                    'at' => (string) $row['created_at'],
                    'sort' => strtotime((string) $row['created_at']) ?: 0,
                ];
            }
        }

        if ($this->tableExists('rep_posts')) {
            $stmt = $this->db->query(
                'SELECT id, title, kind, scope, created_at
                 FROM rep_posts ORDER BY id DESC LIMIT 5'
            );
            foreach ($stmt->fetchAll() ?: [] as $row) {
                $items[] = [
                    'id' => (int) $row['id'],
                    'type' => 'rep_post',
                    'title' => (string) ($row['title'] ?: ('پست نماینده #' . $row['id'])),
                    'meta' => sprintf(
                        'فعالیت نماینده · %s · %s',
                        (string) ($row['kind'] ?? 'پست'),
                        (string) ($row['scope'] ?? 'عمومی')
                    ),
                    'at' => (string) $row['created_at'],
                    'sort' => strtotime((string) $row['created_at']) ?: 0,
                ];
            }
        }

        if ($this->tableExists('virtual_sessions')) {
            $stmt = $this->db->query(
                'SELECT id, title, status, created_at
                 FROM virtual_sessions ORDER BY id DESC LIMIT 5'
            );
            foreach ($stmt->fetchAll() ?: [] as $row) {
                $items[] = [
                    'id' => (int) $row['id'],
                    'type' => 'virtual_session',
                    'title' => 'جلسه مجازی: ' . (string) ($row['title'] ?? ''),
                    'meta' => 'جلسه مجازی · ' . (string) ($row['status'] ?? ''),
                    'at' => (string) $row['created_at'],
                    'sort' => strtotime((string) $row['created_at']) ?: 0,
                ];
            }
        }

        if ($this->tableExists('sharaf_records')) {
            $stmt = $this->db->query(
                'SELECT id, issue_id, kind, title, status, created_at
                 FROM sharaf_records
                 WHERE status <> "draft"
                 ORDER BY created_at DESC
                 LIMIT 5'
            );
            foreach ($stmt->fetchAll() ?: [] as $row) {
                $kind = (string) ($row['kind'] ?? 'research');
                $route = $kind === 'mission'
                    ? 'sharaf-school-missions'
                    : (in_array($kind, ['assignment', 'student'], true) ? 'sharaf-student-tasks' : 'sharaf-submissions');
                $items[] = [
                    'id' => (string) $row['id'],
                    'type' => 'sharaf_record',
                    'route' => $route,
                    'title' => 'شرف: ' . (string) ($row['title'] ?? ''),
                    'meta' => sprintf(
                        'پارلینک شرف · %s · %s',
                        $kind,
                        (string) ($row['status'] ?? '')
                    ),
                    'at' => (string) $row['created_at'],
                    'sort' => strtotime((string) $row['created_at']) ?: 0,
                ];
            }
        }

        if ($this->tableExists('sharaf_parliament_packets')) {
            $stmt = $this->db->query(
                'SELECT id, packet_ref, title_fa, status, created_at
                 FROM sharaf_parliament_packets
                 ORDER BY created_at DESC
                 LIMIT 3'
            );
            foreach ($stmt->fetchAll() ?: [] as $row) {
                $items[] = [
                    'id' => (string) $row['id'],
                    'type' => 'sharaf_packet',
                    'route' => 'sharaf-parliament',
                    'title' => 'بسته مجلس: ' . (string) ($row['title_fa'] ?? ''),
                    'meta' => sprintf(
                        'بسته %s · %s',
                        (string) ($row['packet_ref'] ?? ''),
                        (string) ($row['status'] ?? '')
                    ),
                    'at' => (string) $row['created_at'],
                    'sort' => strtotime((string) $row['created_at']) ?: 0,
                ];
            }
        }

        if ($this->tableExists('sharaf_workspace_messages')) {
            $stmt = $this->db->query(
                'SELECT id, issue_id, author_name, message_text, created_at
                 FROM sharaf_workspace_messages
                 ORDER BY id DESC
                 LIMIT 3'
            );
            foreach ($stmt->fetchAll() ?: [] as $row) {
                $items[] = [
                    'id' => (int) $row['id'],
                    'type' => 'sharaf_workspace',
                    'route' => 'sharaf-content',
                    'title' => 'میز کار: ' . (string) ($row['author_name'] ?? ''),
                    'meta' => 'گفت‌وگوی مسئله ' . (string) ($row['issue_id'] ?? '') . ' · ' . mb_substr((string) ($row['message_text'] ?? ''), 0, 40),
                    'at' => (string) $row['created_at'],
                    'sort' => strtotime((string) $row['created_at']) ?: 0,
                ];
            }
        }

        usort($items, static fn (array $a, array $b): int => $b['sort'] <=> $a['sort']);
        $items = array_slice($items, 0, 12);
        foreach ($items as &$item) {
            unset($item['sort']);
        }

        return array_values($items);
    }


    /** @return list<array{id:string,label:string,phase:int,ready:bool}> */
    private function roadmapModules(): array
    {
        return [
            ['id' => 'dashboard', 'label' => 'داشبورد', 'phase' => 2, 'ready' => true],
            ['id' => 'law-game', 'label' => 'بازی قوانین', 'phase' => 2, 'ready' => true],
            ['id' => 'citizens', 'label' => 'شهروندان', 'phase' => 3, 'ready' => true],
            ['id' => 'representatives', 'label' => 'نمایندگان', 'phase' => 3, 'ready' => true],
            ['id' => 'suggestions', 'label' => 'پیشنهادها', 'phase' => 3, 'ready' => true],
            ['id' => 'network', 'label' => 'شبکه', 'phase' => 3, 'ready' => true],
            ['id' => 'support', 'label' => 'پشتیبانی', 'phase' => 3, 'ready' => true],
            ['id' => 'home-cms', 'label' => 'CMS خانه', 'phase' => 3, 'ready' => true],
            ['id' => 'media', 'label' => 'رسانه', 'phase' => 4, 'ready' => true],
            ['id' => 'laws', 'label' => 'قوانین', 'phase' => 4, 'ready' => true],
            ['id' => 'audit', 'label' => 'ممیزی', 'phase' => 5, 'ready' => true],
            ['id' => 'sharaf-student-tasks', 'label' => 'شرف · فعالیت دانشجویی', 'phase' => 6, 'ready' => true],
            ['id' => 'sharaf-school-missions', 'label' => 'شرف · مأموریت دانش‌آموزی', 'phase' => 6, 'ready' => true],
            ['id' => 'sharaf-issues', 'label' => 'شرف · مسائل و کارگروه‌ها', 'phase' => 6, 'ready' => true],
            ['id' => 'sharaf-invitations', 'label' => 'شرف · دعوت‌نامه‌های همکاری', 'phase' => 6, 'ready' => true],
            ['id' => 'sharaf-submissions', 'label' => 'شرف · پژوهش‌ها و ارسال‌ها', 'phase' => 6, 'ready' => true],
            ['id' => 'sharaf-parliament', 'label' => 'شرف · بسته‌های سیاستی مجلس', 'phase' => 6, 'ready' => true],
            ['id' => 'sharaf-members', 'label' => 'شرف · اعضا و نشان‌ها', 'phase' => 6, 'ready' => true],
            ['id' => 'sharaf-content', 'label' => 'شرف · رویدادها، رسانه و میز کار', 'phase' => 6, 'ready' => true],
        ];
    }

    private function countUsers(string $role): int
    {
        $stmt = $this->db->prepare(
            'SELECT COUNT(*) FROM users
             WHERE role = :role AND deleted_at IS NULL'
        );
        $stmt->execute(['role' => $role]);
        return (int) $stmt->fetchColumn();
    }

    private function scalarInt(string $sql): int
    {
        return (int) $this->db->query($sql)->fetchColumn();
    }

    /** @var array<string, bool>|null */
    private ?array $existingTables = null;

    private function tableExists(string $table): bool
    {
        if ($this->existingTables === null) {
            $this->existingTables = [];
            $rows = $this->db->query('SHOW TABLES')->fetchAll(PDO::FETCH_NUM) ?: [];
            foreach ($rows as $row) {
                if (isset($row[0])) {
                    $this->existingTables[(string) $row[0]] = true;
                }
            }
        }
        return isset($this->existingTables[$table]);
    }
    /** @return array<string, mixed> */
    private function serverStatus(): array
    {
        $ram = [
            'totalMb' => 0,
            'usedMb' => 0,
            'freeMb' => 0,
            'percent' => 0.0,
        ];
        $cpu = [
            'percent' => 0.0,
            'cores' => 1,
            'load1' => 0.0,
            'load5' => 0.0,
            'load15' => 0.0,
        ];

        // 1. Memory usage
        if (is_readable('/proc/meminfo')) {
            $mem = @file_get_contents('/proc/meminfo') ?: '';
            preg_match('/MemTotal:\s+(\d+)\s+kB/', $mem, $totalM);
            preg_match('/MemAvailable:\s+(\d+)\s+kB/', $mem, $availM);
            if (!$availM) {
                preg_match('/MemFree:\s+(\d+)\s+kB/', $mem, $availM);
            }
            $totalKb = (int) ($totalM[1] ?? 0);
            $availKb = (int) ($availM[1] ?? 0);
            if ($totalKb > 0) {
                $usedKb = max(0, $totalKb - $availKb);
                $ram['totalMb'] = (int) round($totalKb / 1024);
                $ram['usedMb'] = (int) round($usedKb / 1024);
                $ram['freeMb'] = (int) round($availKb / 1024);
                $ram['percent'] = round(($usedKb / $totalKb) * 100, 1);
            }
        }
        if ($ram['totalMb'] === 0 && function_exists('memory_get_usage')) {
            $usedBytes = memory_get_usage(true);
            $ram['usedMb'] = max(32, (int) round($usedBytes / (1024 * 1024)));
            $ram['totalMb'] = 4096;
            $ram['freeMb'] = max(0, 4096 - $ram['usedMb']);
            $ram['percent'] = round(($ram['usedMb'] / 4096) * 100, 1);
        }

        // 2. CPU load
        if (is_readable('/proc/cpuinfo')) {
            $cpuinfo = @file_get_contents('/proc/cpuinfo') ?: '';
            $cpu['cores'] = max(1, substr_count($cpuinfo, 'processor'));
        }
        if (function_exists('sys_getloadavg')) {
            $loads = sys_getloadavg() ?: [0.0, 0.0, 0.0];
            $cpu['load1'] = round((float) ($loads[0] ?? 0), 2);
            $cpu['load5'] = round((float) ($loads[1] ?? 0), 2);
            $cpu['load15'] = round((float) ($loads[2] ?? 0), 2);
            $cpu['percent'] = min(100.0, max(1.0, round(($cpu['load1'] / $cpu['cores']) * 100, 1)));
        } else {
            $cpu['percent'] = 5.0;
        }

        // 3. Uptime
        $uptimeSec = 0;
        if (is_readable('/proc/uptime')) {
            $up = @file_get_contents('/proc/uptime') ?: '';
            $parts = explode(' ', trim($up));
            $uptimeSec = (int) ($parts[0] ?? 0);
        }

        return [
            'ram' => $ram,
            'cpu' => $cpu,
            'uptimeSec' => $uptimeSec,
            'phpVersion' => PHP_VERSION,
            'os' => PHP_OS,
            'serverTime' => date('c'),
        ];
    }

}
