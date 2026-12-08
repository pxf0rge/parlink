<?php

declare(strict_types=1);

namespace Parlink\Services;

use Parlink\Models\LoanProgram;
use Parlink\Models\SupportRequest;
use Parlink\Models\SupportResource;
use PDO;
use RuntimeException;

/**
 * منابع حمایتی و درخواست‌های مردمی:
 *  - فهرست اسکان (رایگان/نیم‌بها) و منابع مالی
 *  - درخواست خودکار از اپ شهروندان + نظارت نماینده
 *  - بررسی اعتباری و تطبیق برنامه‌های وام (مثلاً وام مسکن روستایی)
 */
final class SupportService
{
    public function __construct(
        private readonly SupportResource $resources,
        private readonly SupportRequest $requests,
        private readonly LoanProgram $loans,
        private readonly PDO $db,
        private readonly ?NotificationService $notifications = null,
    ) {
    }

    public function resources(
        string $category,
        ?string $city = null,
        ?string $province = null,
        ?int $createdByUserId = null,
    ): array {
        if (!in_array($category, ['accommodation', 'financial'], true)) {
            throw new RuntimeException('SUPPORT_INVALID_CATEGORY');
        }
        $city = is_string($city) && trim($city) !== '' ? trim($city) : null;
        $province = is_string($province) && trim($province) !== '' ? trim($province) : null;
        return $this->resources->listByCategory($category, $city, $province, 80, $createdByUserId);
    }

    /**
     * ثبت دستی «مسکن» توسط نماینده/ادمین — نام، آدرس، استان، شهر، ظرفیت خالی و...
     * (منبع اسکان با ظرفیت عددی؛ برای درخواست‌های خودکار شهروندان.)
     */
    public function createResource(int $userId, array $body): array
    {
        $category = (string) ($body['category'] ?? 'accommodation');
        if ($category !== 'accommodation') {
            throw new RuntimeException('SUPPORT_INVALID_CATEGORY');
        }
        $title = trim((string) ($body['title'] ?? ''));
        if ($title === '') {
            throw new RuntimeException('RESOURCE_TITLE_REQUIRED');
        }
        $capacity = isset($body['capacity']) ? max(0, (int) $body['capacity']) : null;

        $id = $this->resources->create([
            'category' => $category,
            'subcategory' => trim((string) ($body['subcategory'] ?? 'مسکن معرفی‌شده')),
            'title' => $title,
            'description' => $body['description'] ?? null,
            'province' => trim((string) ($body['province'] ?? 'تهران')) ?: 'تهران',
            'city' => $body['city'] ?? null,
            'address' => $body['address'] ?? null,
            'phone' => $body['phone'] ?? null,
            'costLabel' => $body['costLabel'] ?? null,
            'capacity' => $capacity,
            'capacityLabel' => $capacity === null ? null : "ظرفیت {$capacity} نفر",
            'eligibility' => $body['eligibility'] ?? null,
            'createdByUserId' => $userId,
        ]);
        return $this->resources->findById($id) ?? [];
    }

    public function resourceDetail(int $id): array
    {
        $resource = $this->resources->findById($id);
        if ($resource === null) {
            throw new RuntimeException('RESOURCE_NOT_FOUND');
        }
        return $resource;
    }

    /** درخواست شهروند — ابتدا فقط برای بررسی ادمین (submitted). */
    public function createRequest(int $userId, array $body): array
    {
        $category = (string) ($body['category'] ?? '');
        if (!in_array($category, ['accommodation', 'financial'], true)) {
            throw new RuntimeException('SUPPORT_INVALID_CATEGORY');
        }

        $resourceId = isset($body['resourceId']) ? (int) $body['resourceId'] : null;
        $resource = $resourceId === null ? null : $this->resources->findById($resourceId);
        if ($resourceId !== null && $resource === null) {
            throw new RuntimeException('RESOURCE_NOT_FOUND');
        }

        $peopleCount = 1;
        if ($category === 'accommodation') {
            $peopleCount = max(1, (int) ($body['peopleCount'] ?? $body['formData']['peopleCount'] ?? 1));
            if ($resource !== null && isset($resource['capacity'])) {
                $capacity = (int) $resource['capacity'];
                if ($peopleCount > $capacity) {
                    throw new RuntimeException('RESOURCE_CAPACITY_FULL');
                }
            }
        }

        $trackingCode = $this->generateTrackingCode($category);
        $formData = $body['formData'] ?? null;
        if (is_array($formData)) {
            $formData['peopleCount'] = $peopleCount;
        }
        $id = $this->requests->create([
            'userId' => $userId,
            'resourceId' => $resourceId,
            'category' => $category,
            'peopleCount' => $peopleCount,
            'representativeId' => isset($body['representativeId']) ? (int) $body['representativeId'] : null,
            'formData' => $formData,
            'trackingCode' => $trackingCode,
            'status' => 'submitted',
        ]);
        $created = $this->requests->findById($id) ?? [];
        $repId = isset($body['representativeId']) ? (int) $body['representativeId'] : 0;
        if ($repId > 0) {
            $this->notifications?->notifyOfficeStaff(
                $repId,
                'citizens',
                'درخواست حمایتی جدید',
                $trackingCode,
                'support',
                (string) $id,
                'support:' . $id,
                'notifyOnRequests',
            );
        }
        return $created;
    }

    public function myRequests(int $userId): array
    {
        return $this->requests->listForUser($userId);
    }

    public function requestsForRepresentative(int $repUserId): array
    {
        return $this->requests->listForRepresentative($repUserId);
    }

    /**
     * رسیدگی نماینده — فقط روی درخواست‌هایی که ادمین قبلاً تأیید کرده (under_review).
     * تأیید اسکان → کاهش ظرفیت؛ رد باید با دلیل (note) باشد.
     */
    public function reviewRequest(int $repUserId, int $requestId, array $body): array
    {
        $request = $this->requests->findById($requestId);
        if ($request === null) {
            throw new RuntimeException('REQUEST_NOT_FOUND');
        }

        $current = (string) ($request['status'] ?? '');
        if ($current === 'submitted') {
            throw new RuntimeException('REQUEST_AWAITING_ADMIN');
        }
        if (in_array($current, ['rejected', 'completed'], true)) {
            throw new RuntimeException('REQUEST_ALREADY_CLOSED');
        }

        $status = (string) ($body['status'] ?? '');
        if (!in_array($status, ['under_review', 'approved', 'rejected', 'completed'], true)) {
            throw new RuntimeException('REQUEST_INVALID_STATUS');
        }

        $note = isset($body['note']) ? trim((string) $body['note']) : '';
        if ($status === 'rejected' && $note === '') {
            throw new RuntimeException('REJECT_REASON_REQUIRED');
        }

        // تأیید/رد نهایی فقط از صف under_review؛ از approved فقط completed مجاز است.
        if (in_array($status, ['approved', 'rejected'], true) && $current !== 'under_review') {
            throw new RuntimeException('REQUEST_INVALID_STATUS');
        }

        $previous = $current;
        $noteOrNull = $note !== '' ? $note : null;

        $consumesCapacity = $request['category'] === 'accommodation'
            && (int) ($request['people_count'] ?? 1) > 0
            && $request['resource_id'] !== null;
        $wasAlreadyApproved = in_array($previous, ['approved', 'completed'], true);

        if ($consumesCapacity && $status === 'approved' && !$wasAlreadyApproved) {
            $this->db->beginTransaction();
            try {
                $ok = $this->resources->decrementCapacity(
                    (int) $request['resource_id'],
                    (int) $request['people_count']
                );
                if (!$ok) {
                    $this->db->rollBack();
                    throw new RuntimeException('RESOURCE_CAPACITY_FULL');
                }
                $this->requests->updateRepDecision($requestId, $status, $noteOrNull);
                $this->db->commit();
            } catch (RuntimeException $e) {
                if ($this->db->inTransaction()) {
                    $this->db->rollBack();
                }
                throw $e;
            } catch (\Throwable $e) {
                if ($this->db->inTransaction()) {
                    $this->db->rollBack();
                }
                throw $e;
            }
        } else {
            $this->requests->updateRepDecision($requestId, $status, $noteOrNull);
        }

        // اولین نماینده‌ای که رسیدگی می‌کند، مالک صف می‌شود.
        $this->requests->claimRepresentative($requestId, $repUserId);

        $fresh = $this->requests->findById($requestId) ?? [];
        $citizenId = (int) ($fresh['user_id'] ?? 0);
        $statusFa = match ($status) {
            'under_review' => 'در حال بررسی',
            'approved' => 'تأیید شد',
            'rejected' => 'رد شد',
            'completed' => 'تکمیل شد',
            default => $status,
        };
        $this->notifications?->notifyUser(
            $citizenId,
            'citizens',
            'به‌روزرسانی درخواست حمایتی',
            $statusFa . ' — ' . (string) ($fresh['tracking_code'] ?? $requestId),
            'support',
            (string) $requestId,
            'support:' . $requestId . ':' . $status,
            'notifyOnRequests',
        );
        return $fresh;
    }

    // ------------------------------------------------------------------
    // وام: ارزیابی اعتباری سبک + تطبیق برنامه‌ها
    // ------------------------------------------------------------------

    /**
     * فاز دمو: رتبه اعتباری از روی الگوی سادهٔ داده‌های خوداظهاری ساخته می‌شود
     * و سپس برنامه‌های وامِ منطبق (مثلاً «وام مسکن روستایی») پیشنهاد می‌شوند.
     */
    public function loanCheck(int $userId, array $body): array
    {
        $activeLoans = max(0, (int) ($body['activeLoans'] ?? 0));
        $income = max(0, (int) ($body['monthlyIncome'] ?? 0));
        $isRural = !empty($body['isRuralResident']);
        $age = (int) ($body['age'] ?? 0);
        $repaidBefore = !empty($body['repaidLoanBefore']);

        // رتبه اعتباری دمو: پایه ۶۵۰ − جریمه وام فعال + امتیاز درآمد/سابقه
        $score = 650 - $activeLoans * 40 + ($repaidBefore ? 40 : 0);
        if ($income >= 20_000_000) {
            $score += 60;
        } elseif ($income >= 10_000_000) {
            $score += 30;
        } elseif ($income > 0) {
            $score += 10;
        }
        $score = max(300, min(850, $score));

        $this->loans->saveCreditProfile([
            'userId' => $userId,
            'creditScore' => $score,
            'activeLoans' => $activeLoans,
            'incomeMonthlyLabel' => $income > 0 ? number_format($income) . ' تومان' : null,
            'isRuralResident' => $isRural ? 1 : 0,
        ]);

        $eligible = [];
        foreach ($this->loans->listActive() as $program) {
            if ($score < (int) $program['min_credit_score']) {
                continue;
            }
            if ($activeLoans > (int) $program['max_active_loans']) {
                continue;
            }
            if ((int) $program['for_rural'] === 1 && !$isRural) {
                continue;
            }
            if ($age > 0 && ($age < (int) $program['min_age'] || $age > (int) $program['max_age'])) {
                continue;
            }
            $eligible[] = $program;
        }

        return [
            'creditScore' => $score,
            'activeLoans' => $activeLoans,
            'isRuralResident' => $isRural,
            'eligiblePrograms' => $eligible,
            'note' => $eligible === []
                ? 'در حال حاضر برنامه وام منطبقی پیدا نشد؛ با بهبود وضعیت اعتباری دوباره بررسی کنید.'
                : 'بر اساس بررسی اعتباری، این برنامه‌ها به شما تعلق می‌گیرد.',
        ];
    }

    public function loanPrograms(): array
    {
        return $this->loans->listActive();
    }

    public function creditProfile(int $userId): array
    {
        return $this->loans->getCreditProfile($userId) ?? [
            'credit_score' => null,
            'active_loans' => null,
            'assessed_at' => null,
        ];
    }

    private function generateTrackingCode(string $category): string
    {
        $prefix = $category === 'accommodation' ? 'SKN' : 'WAM';
        return $prefix . '-' . strtoupper(dechex(time() % 0xFFFFFF)) . '-' . random_int(100, 999);
    }
}
