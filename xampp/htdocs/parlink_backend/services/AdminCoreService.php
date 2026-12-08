<?php

declare(strict_types=1);

namespace Parlink\Services;

use PDO;
use RuntimeException;

/**
 * لایه مدیریت هسته ادمین (فاز ۳) — لیست/جستجو/تغییر وضعیت روی داده واقعی.
 */
final class AdminCoreService
{
    private const SUGGESTION_STATUSES = [
        'pending', 'under_review', 'published', 'rejected', 'closed', 'archived',
    ];

    private const SUPPORT_STATUSES = [
        'submitted', 'under_review', 'approved', 'rejected', 'completed',
    ];

    private const HOT_TOPIC_STATUSES = ['open', 'in_review', 'escalated'];

    private const USER_ROLES = ['citizen', 'representative', 'council_member', 'admin', 'office_chief'];

    public function __construct(
        private readonly PDO $db,
        private readonly ?NetworkService $network = null,
        private readonly array $config = [],
        private readonly ?PointsService $points = null,
    ) {
    }

    // ------------------------------------------------------------------ users
    public function listUsers(array $q): array
    {
        $page = max(1, (int) ($q['page'] ?? 1));
        $perPage = min(100, max(1, (int) ($q['perPage'] ?? 20)));
        $offset = ($page - 1) * $perPage;
        $search = trim((string) ($q['q'] ?? ''));
        $role = trim((string) ($q['role'] ?? ''));
        $active = $q['isActive'] ?? null;

        $where = ['deleted_at IS NULL'];
        $params = [];
        if ($search !== '') {
            $where[] = '(first_name LIKE :s OR last_name LIKE :s2 OR phone_number LIKE :s3 OR email LIKE :s4 OR username LIKE :s5)';
            $like = '%' . $search . '%';
            $params['s'] = $like;
            $params['s2'] = $like;
            $params['s3'] = $like;
            $params['s4'] = $like;
            $params['s5'] = $like;
        }
        if ($role !== '' && in_array($role, self::USER_ROLES, true)) {
            $where[] = 'role = :role';
            $params['role'] = $role;
        }
        if ($active !== null && $active !== '') {
            $where[] = 'is_active = :active';
            $params['active'] = ((string) $active === '1' || $active === true || $active === 'true') ? 1 : 0;
        }
        $sqlWhere = implode(' AND ', $where);

        $countStmt = $this->db->prepare("SELECT COUNT(*) FROM users WHERE {$sqlWhere}");
        $countStmt->execute($params);
        $total = (int) $countStmt->fetchColumn();

        $stmt = $this->db->prepare(
            "SELECT id, first_name, last_name, phone_number, username, email, role, city_id,
                    profile_completed, is_active, created_at, updated_at
             FROM users WHERE {$sqlWhere}
             ORDER BY id DESC LIMIT {$perPage} OFFSET {$offset}"
        );
        $stmt->execute($params);
        $items = array_map([$this, 'serializeUser'], $stmt->fetchAll() ?: []);

        return [
            'items' => $items,
            'page' => $page,
            'perPage' => $perPage,
            'total' => $total,
            'totalPages' => (int) max(1, ceil($total / $perPage)),
        ];
    }

    public function getUser(int $id): array
    {
        $stmt = $this->db->prepare(
            'SELECT u.id, u.first_name, u.last_name, u.phone_number, u.username, u.email, u.role, u.city_id,
                    u.electoral_district, u.representation_period, u.profile_completed, u.is_active, u.avatar_url,
                    u.gender, u.birth_date, u.bio, u.created_at, u.updated_at, u.deleted_at,
                    u.supervisor_user_id,
                    c.name AS city_name, p.name AS province_name, c.province_id AS city_province_id,
                    (u.password_hash IS NOT NULL AND u.password_hash <> \'\') AS has_password,
                    TRIM(CONCAT(COALESCE(s.first_name, \'\'), \' \', COALESCE(s.last_name, \'\'))) AS supervisor_full_name
             FROM users u
             LEFT JOIN cities c ON c.id = u.city_id
             LEFT JOIN provinces p ON p.id = c.province_id
             LEFT JOIN users s ON s.id = u.supervisor_user_id AND s.deleted_at IS NULL
             WHERE u.id = :id LIMIT 1'
        );
        $stmt->execute(['id' => $id]);
        $row = $stmt->fetch();
        if (!$row) {
            throw new RuntimeException('USER_NOT_FOUND');
        }
        return $this->serializeUser($row, true);
    }

    public function patchUser(int $id, array $input): array
    {
        $user = $this->getUser($id);
        if (!empty($user['deletedAt'])) {
            throw new RuntimeException('USER_DELETED');
        }

        $fields = [];
        $params = ['id' => $id];
        if (array_key_exists('isActive', $input)) {
            $fields[] = 'is_active = :is_active';
            $params['is_active'] = !empty($input['isActive']) ? 1 : 0;
        } elseif (array_key_exists('is_active', $input)) {
            $fields[] = 'is_active = :is_active';
            $params['is_active'] = !empty($input['is_active']) ? 1 : 0;
        }

        if (isset($input['role'])) {
            $role = (string) $input['role'];
            if (!in_array($role, self::USER_ROLES, true)) {
                throw new RuntimeException('INVALID_ROLE');
            }
            // جلوگیری از حذف آخرین ادمین
            if ($user['role'] === 'admin' && $role !== 'admin') {
                $admins = (int) $this->db->query(
                    "SELECT COUNT(*) FROM users WHERE role='admin' AND deleted_at IS NULL AND is_active=1"
                )->fetchColumn();
                if ($admins <= 1) {
                    throw new RuntimeException('LAST_ADMIN');
                }
            }
            $fields[] = 'role = :role';
            $params['role'] = $role;
        }

        if (isset($input['firstName'])) {
            $fields[] = 'first_name = :first_name';
            $params['first_name'] = trim((string) $input['firstName']);
        } elseif (isset($input['first_name'])) {
            $fields[] = 'first_name = :first_name';
            $params['first_name'] = trim((string) $input['first_name']);
        }

        if (isset($input['lastName'])) {
            $fields[] = 'last_name = :last_name';
            $params['last_name'] = trim((string) $input['lastName']);
        } elseif (isset($input['last_name'])) {
            $fields[] = 'last_name = :last_name';
            $params['last_name'] = trim((string) $input['last_name']);
        }

        if (isset($input['phoneNumber'])) {
            $fields[] = 'phone_number = :phone_number';
            $params['phone_number'] = trim((string) $input['phoneNumber']) ?: null;
        } elseif (isset($input['phone_number'])) {
            $fields[] = 'phone_number = :phone_number';
            $params['phone_number'] = trim((string) $input['phone_number']) ?: null;
        }

        if (isset($input['email'])) {
            $fields[] = 'email = :email';
            $params['email'] = trim((string) $input['email']) ?: null;
        }

        if (isset($input['username'])) {
            $fields[] = 'username = :username';
            $params['username'] = trim((string) $input['username']) ?: null;
        }

        if (isset($input['cityId'])) {
            $fields[] = 'city_id = :city_id';
            $params['city_id'] = $input['cityId'] ? (int) $input['cityId'] : null;
        } elseif (isset($input['city_id'])) {
            $fields[] = 'city_id = :city_id';
            $params['city_id'] = $input['city_id'] ? (int) $input['city_id'] : null;
        }

        if (isset($input['avatarUrl'])) {
            $fields[] = 'avatar_url = :avatar_url';
            $params['avatar_url'] = trim((string) $input['avatarUrl']) ?: null;
        } elseif (isset($input['avatar_url'])) {
            $fields[] = 'avatar_url = :avatar_url';
            $params['avatar_url'] = trim((string) $input['avatar_url']) ?: null;
        }

        if (isset($input['gender'])) {
            $gender = (string) $input['gender'];
            $fields[] = 'gender = :gender';
            $params['gender'] = in_array($gender, ['male', 'female', 'other'], true) ? $gender : null;
        }

        if (isset($input['bio'])) {
            $fields[] = 'bio = :bio';
            $params['bio'] = trim((string) $input['bio']) ?: null;
        }

        if (isset($input['electoralDistrict'])) {
            $fields[] = 'electoral_district = :electoral_district';
            $params['electoral_district'] = trim((string) $input['electoralDistrict']) ?: null;
        } elseif (isset($input['electoral_district'])) {
            $fields[] = 'electoral_district = :electoral_district';
            $params['electoral_district'] = trim((string) $input['electoral_district']) ?: null;
        }

        if (isset($input['representationPeriod'])) {
            $fields[] = 'representation_period = :representation_period';
            $params['representation_period'] = trim((string) $input['representationPeriod']) ?: null;
        } elseif (isset($input['representation_period'])) {
            $fields[] = 'representation_period = :representation_period';
            $params['representation_period'] = trim((string) $input['representation_period']) ?: null;
        }

        if (array_key_exists('supervisorUserId', $input)) {
            $fields[] = 'supervisor_user_id = :supervisor_user_id';
            $params['supervisor_user_id'] = $input['supervisorUserId'] ? (int) $input['supervisorUserId'] : null;
        } elseif (array_key_exists('supervisor_user_id', $input)) {
            $fields[] = 'supervisor_user_id = :supervisor_user_id';
            $params['supervisor_user_id'] = $input['supervisor_user_id'] ? (int) $input['supervisor_user_id'] : null;
        }

        if (!empty($input['password'])) {
            $fields[] = 'password_hash = :password_hash';
            $params['password_hash'] = password_hash((string) $input['password'], PASSWORD_BCRYPT);
        }
        if ($fields === []) {
            throw new RuntimeException('VALIDATION');
        }
        $sql = 'UPDATE users SET ' . implode(', ', $fields) . ' WHERE id = :id';
        $this->db->prepare($sql)->execute($params);
        return $this->getUser($id);
    }

    // -------------------------------------------------- representative accounts
    public function listRepresentativeAccounts(array $q): array
    {
        $page = max(1, (int) ($q['page'] ?? 1));
        $perPage = min(100, max(1, (int) ($q['perPage'] ?? 20)));
        $offset = ($page - 1) * $perPage;
        $search = trim((string) ($q['q'] ?? ''));
        $roleFilter = trim((string) ($q['role'] ?? 'all'));

        $where = ['u.deleted_at IS NULL'];
        $params = [];
        if ($roleFilter === 'representative' || $roleFilter === 'office_chief') {
            $where[] = 'u.role = :role';
            $params['role'] = $roleFilter;
        } else {
            $where[] = "u.role IN ('representative','office_chief')";
        }
        if ($search !== '') {
            $where[] = '(u.first_name LIKE :s OR u.last_name LIKE :s2 OR u.phone_number LIKE :s3 OR u.username LIKE :s4)';
            $like = '%' . $search . '%';
            $params['s'] = $like;
            $params['s2'] = $like;
            $params['s3'] = $like;
            $params['s4'] = $like;
        }
        $sqlWhere = implode(' AND ', $where);

        $countStmt = $this->db->prepare("SELECT COUNT(*) FROM users u WHERE {$sqlWhere}");
        $countStmt->execute($params);
        $total = (int) $countStmt->fetchColumn();

        $stmt = $this->db->prepare(
            "SELECT u.id, u.first_name, u.last_name, u.phone_number, u.username, u.email, u.role,
                    u.city_id, u.electoral_district, u.representation_period, u.profile_completed, u.is_active,
                    u.avatar_url, u.created_at, u.updated_at, u.supervisor_user_id,
                    c.name AS city_name, p.name AS province_name, c.province_id AS city_province_id,
                    (u.password_hash IS NOT NULL AND u.password_hash <> '') AS has_password,
                    TRIM(CONCAT(COALESCE(s.first_name, ''), ' ', COALESCE(s.last_name, ''))) AS supervisor_full_name
             FROM users u
             LEFT JOIN cities c ON c.id = u.city_id
             LEFT JOIN provinces p ON p.id = c.province_id
             LEFT JOIN users s ON s.id = u.supervisor_user_id AND s.deleted_at IS NULL
             WHERE {$sqlWhere}
             ORDER BY u.id DESC LIMIT {$perPage} OFFSET {$offset}"
        );
        $stmt->execute($params);
        $items = array_map(fn (array $row) => $this->serializeUser($row, true), $stmt->fetchAll() ?: []);

        return [
            'items' => $items,
            'page' => $page,
            'perPage' => $perPage,
            'total' => $total,
            'totalPages' => (int) max(1, ceil($total / $perPage)),
        ];
    }

    /**
     * ساخت اکانت نماینده / مسئول دفتر توسط ادمین.
     *
     * @param array<string, mixed> $input
     * @param array<string, mixed> $avatarFile از $_FILES
     * @return array{user: array<string,mixed>, plainPassword: string, credentials: array<string,string>}
     */
    public function createRepresentativeAccount(array $input, array $avatarFile = []): array
    {
        $firstName = trim((string) ($input['firstName'] ?? $input['first_name'] ?? ''));
        $lastName = trim((string) ($input['lastName'] ?? $input['last_name'] ?? ''));
        $phoneRaw = (string) ($input['phoneNumber'] ?? $input['phone_number'] ?? '');
        $usernameRaw = (string) ($input['username'] ?? '');
        $password = (string) ($input['password'] ?? '');
        $cityId = (int) ($input['cityId'] ?? $input['city_id'] ?? 0);
        $district = trim((string) ($input['electoralDistrict'] ?? $input['electoral_district'] ?? $input['activityField'] ?? ''));
        $period = trim((string) ($input['representationPeriod'] ?? $input['representation_period'] ?? $input['period'] ?? ''));
        $role = (string) ($input['role'] ?? 'representative');
        $supervisorUserId = (int) ($input['supervisorUserId'] ?? $input['supervisor_user_id'] ?? $input['representativeUserId'] ?? 0);

        if ($firstName === '' || $lastName === '') {
            throw new RuntimeException('VALIDATION');
        }
        if (!in_array($role, ['representative', 'office_chief'], true)) {
            throw new RuntimeException('INVALID_ROLE');
        }

        $supervisor = null;
        if ($role === 'office_chief') {
            if ($supervisorUserId <= 0) {
                throw new RuntimeException('SUPERVISOR_REQUIRED');
            }
            $supStmt = $this->db->prepare(
                "SELECT id, first_name, last_name, electoral_district, city_id, role
                 FROM users
                 WHERE id = :id AND deleted_at IS NULL AND role = 'representative' AND is_active = 1
                 LIMIT 1"
            );
            $supStmt->execute(['id' => $supervisorUserId]);
            $supervisor = $supStmt->fetch();
            if (!$supervisor) {
                throw new RuntimeException('SUPERVISOR_NOT_FOUND');
            }
            if ($district === '') {
                $district = (string) ($supervisor['electoral_district'] ?? '');
            }
            if ($cityId <= 0 && !empty($supervisor['city_id'])) {
                $cityId = (int) $supervisor['city_id'];
            }
        } else {
            $supervisorUserId = 0;
        }

        $phone = \Parlink\Utils\Validator::normalizeIranPhone($phoneRaw);
        if ($phone === null) {
            throw new RuntimeException('INVALID_PHONE');
        }

        $username = \Parlink\Utils\Validator::normalizeUsername($usernameRaw);
        if ($username === null) {
            throw new RuntimeException('INVALID_USERNAME');
        }

        if ($password === '' || strtolower($password) === 'autogen' || $password === '__AUTO__') {
            $password = \Parlink\Utils\Validator::generateSimplePassword(8);
        }
        if (!\Parlink\Utils\Validator::isAcceptablePassword($password)) {
            throw new RuntimeException('INVALID_PASSWORD');
        }

        if ($cityId <= 0) {
            throw new RuntimeException('CITY_NOT_FOUND');
        }
        $cityStmt = $this->db->prepare(
            'SELECT c.id, c.electoral_district, c.name AS city_name, p.name AS province_name
             FROM cities c
             LEFT JOIN provinces p ON p.id = c.province_id
             WHERE c.id = :id AND c.is_active = 1 LIMIT 1'
        );
        $cityStmt->execute(['id' => $cityId]);
        $city = $cityStmt->fetch();
        if (!$city) {
            throw new RuntimeException('CITY_NOT_FOUND');
        }
        if ($district === '') {
            $district = (string) ($city['electoral_district'] ?? $city['city_name'] ?? '');
        }

        $dupPhone = $this->db->prepare(
            'SELECT id FROM users WHERE phone_number = :p AND deleted_at IS NULL LIMIT 1'
        );
        $dupPhone->execute(['p' => $phone]);
        if ($dupPhone->fetch()) {
            throw new RuntimeException('PHONE_ALREADY_EXISTS');
        }

        $dupUser = $this->db->prepare(
            'SELECT id FROM users WHERE username = :u AND deleted_at IS NULL LIMIT 1'
        );
        $dupUser->execute(['u' => $username]);
        if ($dupUser->fetch()) {
            throw new RuntimeException('USERNAME_TAKEN');
        }

        $hash = password_hash($password, PASSWORD_DEFAULT);
        $stmt = $this->db->prepare(
            'INSERT INTO users
            (first_name, last_name, phone_number, username, password_hash, city_id,
             electoral_district, representation_period, role, supervisor_user_id, profile_completed, is_active)
            VALUES
            (:first_name, :last_name, :phone_number, :username, :password_hash, :city_id,
             :electoral_district, :representation_period, :role, :supervisor_user_id, 1, 1)'
        );
        try {
            $stmt->execute([
                'first_name' => $firstName,
                'last_name' => $lastName,
                'phone_number' => $phone,
                'username' => $username,
                'password_hash' => $hash,
                'city_id' => $cityId,
                'electoral_district' => $district !== '' ? $district : null,
                'representation_period' => $period !== '' ? $period : null,
                'role' => $role,
                'supervisor_user_id' => $supervisorUserId > 0 ? $supervisorUserId : null,
            ]);
        } catch (\PDOException $e) {
            // اگر ستون دوره هنوز migrate نشده، بدون آن درج کن.
            if (str_contains($e->getMessage(), 'representation_period')) {
                $fallback = $this->db->prepare(
                    'INSERT INTO users
                    (first_name, last_name, phone_number, username, password_hash, city_id,
                     electoral_district, role, supervisor_user_id, profile_completed, is_active)
                    VALUES
                    (:first_name, :last_name, :phone_number, :username, :password_hash, :city_id,
                     :electoral_district, :role, :supervisor_user_id, 1, 1)'
                );
                $fallback->execute([
                    'first_name' => $firstName,
                    'last_name' => $lastName,
                    'phone_number' => $phone,
                    'username' => $username,
                    'password_hash' => $hash,
                    'city_id' => $cityId,
                    'electoral_district' => $district !== '' ? $district : null,
                    'role' => $role,
                    'supervisor_user_id' => $supervisorUserId > 0 ? $supervisorUserId : null,
                ]);
            } elseif (str_contains($e->getMessage(), 'uq_users_username') || str_contains($e->getMessage(), 'username')) {
                throw new RuntimeException('USERNAME_TAKEN');
            } elseif (str_contains($e->getMessage(), 'uq_users_phone') || str_contains($e->getMessage(), 'phone')) {
                throw new RuntimeException('PHONE_ALREADY_EXISTS');
            } else {
                throw $e;
            }
        }

        $userId = (int) $this->db->lastInsertId();

        if (($avatarFile['error'] ?? UPLOAD_ERR_NO_FILE) === UPLOAD_ERR_OK) {
            $avatarUrl = $this->storeAvatarUpload($userId, $avatarFile);
            if ($avatarUrl !== null) {
                $this->db->prepare('UPDATE users SET avatar_url = :a WHERE id = :id')
                    ->execute(['a' => $avatarUrl, 'id' => $userId]);
            }
        }

        $user = $this->getUser($userId);
        $user['province'] = $city['province_name'] ?? null;
        $user['cityName'] = $city['city_name'] ?? null;

        return [
            'user' => $user,
            'plainPassword' => $password,
            'credentials' => [
                'username' => $username,
                'password' => $password,
                'phoneNumber' => $phone,
            ],
        ];
    }

    /** @param array<string, mixed> $file */
    private function storeAvatarUpload(int $userId, array $file): ?string
    {
        $tmpPath = (string) ($file['tmp_name'] ?? '');
        if ($tmpPath === '' || !is_uploaded_file($tmpPath)) {
            return null;
        }
        if ((int) ($file['size'] ?? 0) > 5 * 1024 * 1024) {
            throw new RuntimeException('AVATAR_TOO_LARGE');
        }
        $finfo = new \finfo(FILEINFO_MIME_TYPE);
        $mime = $finfo->file($tmpPath) ?: '';
        $ext = match ($mime) {
            'image/jpeg' => 'jpg',
            'image/png' => 'png',
            'image/webp' => 'webp',
            default => throw new RuntimeException('AVATAR_INVALID_TYPE'),
        };
        $uploadDir = dirname(__DIR__) . '/uploads/avatars';
        if (!is_dir($uploadDir) && !mkdir($uploadDir, 0775, true) && !is_dir($uploadDir)) {
            throw new RuntimeException('AVATAR_UPLOAD_FAILED');
        }
        $filename = 'user_' . $userId . '_' . time() . '.' . $ext;
        $target = $uploadDir . DIRECTORY_SEPARATOR . $filename;
        if (!move_uploaded_file($tmpPath, $target)) {
            throw new RuntimeException('AVATAR_UPLOAD_FAILED');
        }
        $baseUrl = rtrim((string) ($this->config['public']['base_url'] ?? ''), '/');
        if ($baseUrl === '') {
            return '/uploads/avatars/' . $filename;
        }
        return $baseUrl . '/uploads/avatars/' . $filename;
    }

    // ---------------------------------------------------------- representatives
    public function listRepresentatives(array $q): array
    {
        if (!$this->tableExists('representatives')) {
            return ['items' => [], 'page' => 1, 'perPage' => 20, 'total' => 0, 'totalPages' => 1];
        }
        $page = max(1, (int) ($q['page'] ?? 1));
        $perPage = min(100, max(1, (int) ($q['perPage'] ?? 20)));
        $offset = ($page - 1) * $perPage;
        $search = trim((string) ($q['q'] ?? ''));
        $province = trim((string) ($q['province'] ?? ''));

        $where = ['1=1'];
        $params = [];
        if ($search !== '') {
            $where[] = '(full_name LIKE :s OR electoral_district LIKE :s2 OR constituency_label LIKE :s3)';
            $like = '%' . $search . '%';
            $params['s'] = $like;
            $params['s2'] = $like;
            $params['s3'] = $like;
        }
        if ($province !== '') {
            $where[] = 'province_name = :province';
            $params['province'] = $province;
        }
        $sqlWhere = implode(' AND ', $where);

        $countStmt = $this->db->prepare("SELECT COUNT(*) FROM representatives WHERE {$sqlWhere}");
        $countStmt->execute($params);
        $total = (int) $countStmt->fetchColumn();

        $stmt = $this->db->prepare(
            "SELECT id, full_name, province_name, electoral_district, constituency_label,
                    period_no, photo_url, source_url, updated_at
             FROM representatives WHERE {$sqlWhere}
             ORDER BY full_name ASC LIMIT {$perPage} OFFSET {$offset}"
        );
        $stmt->execute($params);
        $items = [];
        foreach ($stmt->fetchAll() ?: [] as $row) {
            $items[] = [
                'id' => (int) $row['id'],
                'fullName' => (string) $row['full_name'],
                'province' => (string) ($row['province_name'] ?? ''),
                'district' => (string) ($row['electoral_district'] ?? ''),
                'constituency' => (string) ($row['constituency_label'] ?? ''),
                'periodNo' => (int) ($row['period_no'] ?? 0),
                'photoUrl' => $row['photo_url'] ?? null,
                'sourceUrl' => $row['source_url'] ?? null,
                'updatedAt' => (string) ($row['updated_at'] ?? ''),
            'attachmentUrl' => $row['attachment_url'] ?? null,
            'attachmentName' => $row['attachment_name'] ?? null,
            'attachmentSize' => isset($row['attachment_size']) ? (int) $row['attachment_size'] : null,
            'attachmentMime' => $row['attachment_mime'] ?? null,
            'attachments' => !empty($row['attachments_json']) ? json_decode((string) $row['attachments_json'], true) : [],
            'provinceName' => $row['province_name'] ?? null,
            'neighborhoodName' => $row['neighborhood_name'] ?? null,
            'targetOfficeName' => $row['target_office_name'] ?? null,
            'timeline' => !empty($row['timeline_json']) ? json_decode((string) $row['timeline_json'], true) : [],
            'officialResponse' => $row['official_response'] ?? null,
            'officialResponderName' => $row['official_responder_name'] ?? null,
            'clarificationQuestion' => $row['clarification_question'] ?? null,
            'clarificationAnswer' => $row['clarification_answer'] ?? null,
            'clarificationAttachmentUrl' => $row['clarification_attachment_url'] ?? null,
            'clarificationAttachmentName' => $row['clarification_attachment_name'] ?? null,
            ];
        }

        return [
            'items' => $items,
            'page' => $page,
            'perPage' => $perPage,
            'total' => $total,
            'totalPages' => (int) max(1, ceil($total / $perPage)),
        ];
    }

    public function getRepresentative(int $id): array
    {
        $stmt = $this->db->prepare('SELECT * FROM representatives WHERE id = :id LIMIT 1');
        $stmt->execute(['id' => $id]);
        $row = $stmt->fetch();
        if (!$row) {
            throw new RuntimeException('REP_NOT_FOUND');
        }
        return [
            'id' => (int) $row['id'],
            'fullName' => (string) $row['full_name'],
            'firstName' => (string) ($row['first_name'] ?? ''),
            'lastName' => (string) ($row['last_name'] ?? ''),
            'province' => (string) ($row['province_name'] ?? ''),
            'district' => (string) ($row['electoral_district'] ?? ''),
            'constituency' => (string) ($row['constituency_label'] ?? ''),
            'periodNo' => (int) ($row['period_no'] ?? 0),
            'photoUrl' => $row['photo_url'] ?? null,
            'sourceUrl' => $row['source_url'] ?? null,
            'scrapedAt' => $row['scraped_at'] ?? null,
        ];
    }

    // -------------------------------------------------------------- suggestions
    public function listSuggestions(array $q): array
    {
        if (!$this->tableExists('suggestions')) {
            return ['items' => [], 'page' => 1, 'perPage' => 20, 'total' => 0, 'totalPages' => 1];
        }
        $page = max(1, (int) ($q['page'] ?? 1));
        $perPage = min(100, max(1, (int) ($q['perPage'] ?? 20)));
        $offset = ($page - 1) * $perPage;
        $search = trim((string) ($q['q'] ?? ''));
        $status = trim((string) ($q['status'] ?? ''));
        $hotOnly = !empty($q['hot']);

        $where = ['1=1'];
        $params = [];
        if ($search !== '') {
            $where[] = '(s.title LIKE :s OR s.description LIKE :s2)';
            $like = '%' . $search . '%';
            $params['s'] = $like;
            $params['s2'] = $like;
        }
        if ($status !== '') {
            $where[] = 's.status = :status';
            $params['status'] = $status;
        }
        if ($hotOnly) {
            $where[] = 's.support_count >= 10';
        }
        $sqlWhere = implode(' AND ', $where);

        $countStmt = $this->db->prepare("SELECT COUNT(*) FROM suggestions s WHERE {$sqlWhere}");
        $countStmt->execute($params);
        $total = (int) $countStmt->fetchColumn();

        $stmt = $this->db->prepare(
            "SELECT s.*, u.first_name, u.last_name, u.phone_number, c.name AS city_name
             FROM suggestions s
             LEFT JOIN users u ON u.id = s.author_id
             LEFT JOIN cities c ON c.id = s.city_id
             WHERE {$sqlWhere}
             ORDER BY
               CASE s.status
                 WHEN 'pending' THEN 0
                 WHEN 'under_review' THEN 1
                 ELSE 2
               END ASC,
               s.id DESC
             LIMIT {$perPage} OFFSET {$offset}"
        );
        $stmt->execute($params);
        $items = array_map([$this, 'serializeSuggestion'], $stmt->fetchAll() ?: []);

        return [
            'items' => $items,
            'page' => $page,
            'perPage' => $perPage,
            'total' => $total,
            'totalPages' => (int) max(1, ceil($total / $perPage)),
            'statuses' => self::SUGGESTION_STATUSES,
        ];
    }

    public function getSuggestion(int $id): array
    {
        $stmt = $this->db->prepare(
            'SELECT s.*, u.first_name, u.last_name, u.phone_number, c.name AS city_name
             FROM suggestions s
             LEFT JOIN users u ON u.id = s.author_id
             LEFT JOIN cities c ON c.id = s.city_id
             WHERE s.id = :id LIMIT 1'
        );
        $stmt->execute(['id' => $id]);
        $row = $stmt->fetch();
        if (!$row) {
            throw new RuntimeException('SUGGESTION_NOT_FOUND');
        }
        $item = $this->serializeSuggestion($row);
        $item['supporters'] = $this->suggestionSupporters($id);
        return $item;
    }

    public function patchSuggestion(int $id, array $input): array
    {
        $current = $this->getSuggestion($id);
        if (!isset($input['status'])) {
            throw new RuntimeException('VALIDATION');
        }
        $status = (string) $input['status'];
        // «approved» را به‌عنوان انتشار برای نمایندگان می‌پذیریم.
        if ($status === 'approved') {
            $status = 'published';
        }
        if (!in_array($status, self::SUGGESTION_STATUSES, true)) {
            throw new RuntimeException('INVALID_STATUS');
        }

        $prev = (string) ($current['status'] ?? '');
        $this->db->prepare('UPDATE suggestions SET status = :st WHERE id = :id')
            ->execute(['st' => $status, 'id' => $id]);

        // پس از تأیید ادمین: پیشنهاد برای نمایندگان دیده می‌شود؛
        // اگر شهروند درخواست انتشار در شبکه افراد داده بود، الان منتشر می‌شود.
        if ($status === 'published' && $prev !== 'published') {
            $this->publishApprovedSuggestion($current);
            $authorId = (int) ($current['authorId'] ?? 0);
            if ($authorId > 0 && $this->points !== null) {
                try {
                    $this->points->creditSuggestionPublished($authorId, $id);
                } catch (\Throwable) {
                    // امتیاز نباید تأیید پیشنهاد را متوقف کند
                }
            }
        }

        return $this->getSuggestion($id);
    }

    /** @param array<string,mixed> $suggestion */
    private function publishApprovedSuggestion(array $suggestion): void
    {
        if ($this->network === null) {
            return;
        }
        if (empty($suggestion['publishToPeopleNetwork'])) {
            return;
        }
        $authorId = (int) ($suggestion['authorId'] ?? 0);
        $suggestionId = (int) ($suggestion['id'] ?? 0);
        if ($authorId <= 0 || $suggestionId <= 0) {
            return;
        }
        try {
            $this->network->publishSuggestionMessage($authorId, $suggestionId);
        } catch (RuntimeException $e) {
            // نبود استان نباید تأیید ادمین را متوقف کند.
            if (!in_array($e->getMessage(), ['PROVINCE_REQUIRED', 'PROVINCE_NOT_FOUND'], true)) {
                throw $e;
            }
        }
    }

    /** @return list<array{fullName:string,city:string}> */
    private function suggestionSupporters(int $suggestionId): array
    {
        if (!$this->tableExists('suggestion_supports')) {
            return [];
        }
        $stmt = $this->db->prepare(
            'SELECT u.first_name, u.last_name, c.name AS city_name
             FROM suggestion_supports ss
             INNER JOIN users u ON u.id = ss.user_id
             LEFT JOIN cities c ON c.id = u.city_id
             WHERE ss.suggestion_id = :id
             ORDER BY ss.id DESC
             LIMIT 50'
        );
        $stmt->execute(['id' => $suggestionId]);
        $out = [];
        foreach ($stmt->fetchAll() ?: [] as $row) {
            $out[] = [
                'fullName' => trim(($row['first_name'] ?? '') . ' ' . ($row['last_name'] ?? '')),
                'city' => (string) ($row['city_name'] ?? ''),
            ];
        }
        return $out;
    }

    // ----------------------------------------------------------------- network
    public function listNetworkRooms(): array
    {
        if (!$this->tableExists('network_rooms')) {
            return ['items' => []];
        }
        $rows = $this->db->query(
            'SELECT r.*, p.name AS province_name,
                    (SELECT COUNT(*) FROM network_messages m
                     WHERE m.room_id = r.id AND m.deleted_at IS NULL) AS message_count
             FROM network_rooms r
             LEFT JOIN provinces p ON p.id = r.province_id
             ORDER BY r.id ASC'
        )->fetchAll() ?: [];
        $items = [];
        foreach ($rows as $row) {
            $items[] = [
                'id' => (int) $row['id'],
                'title' => (string) $row['title'],
                'provinceId' => (int) ($row['province_id'] ?? 0),
                'provinceName' => (string) ($row['province_name'] ?? ''),
                'messageCount' => (int) ($row['message_count'] ?? 0),
                'createdAt' => (string) ($row['created_at'] ?? ''),
            ];
        }
        return ['items' => $items];
    }

    public function listNetworkMessages(array $q): array
    {
        if (!$this->tableExists('network_messages')) {
            return ['items' => [], 'page' => 1, 'perPage' => 30, 'total' => 0, 'totalPages' => 1];
        }
        $page = max(1, (int) ($q['page'] ?? 1));
        $perPage = min(100, max(1, (int) ($q['perPage'] ?? 30)));
        $offset = ($page - 1) * $perPage;
        $roomId = (int) ($q['roomId'] ?? 0);
        $includeDeleted = !empty($q['includeDeleted']);

        $where = ['1=1'];
        $params = [];
        if ($roomId > 0) {
            $where[] = 'm.room_id = :room';
            $params['room'] = $roomId;
        }
        if (!$includeDeleted) {
            $where[] = 'm.deleted_at IS NULL';
        }
        $sqlWhere = implode(' AND ', $where);

        $countStmt = $this->db->prepare("SELECT COUNT(*) FROM network_messages m WHERE {$sqlWhere}");
        $countStmt->execute($params);
        $total = (int) $countStmt->fetchColumn();

        $stmt = $this->db->prepare(
            "SELECT m.*, u.first_name, u.last_name, r.title AS room_title
             FROM network_messages m
             LEFT JOIN users u ON u.id = m.author_id
             LEFT JOIN network_rooms r ON r.id = m.room_id
             WHERE {$sqlWhere}
             ORDER BY m.id DESC LIMIT {$perPage} OFFSET {$offset}"
        );
        $stmt->execute($params);
        $items = [];
        foreach ($stmt->fetchAll() ?: [] as $row) {
            $items[] = [
                'id' => (int) $row['id'],
                'roomId' => (int) $row['room_id'],
                'roomTitle' => (string) ($row['room_title'] ?? ''),
                'authorId' => (int) $row['author_id'],
                'authorName' => trim(($row['first_name'] ?? '') . ' ' . ($row['last_name'] ?? '')),
                'type' => (string) $row['type'],
                'body' => $row['body'] !== null ? mb_substr((string) $row['body'], 0, 280) : null,
                'imageUrl' => $row['image_url'] ?? null,
                'deletedAt' => $row['deleted_at'] ?? null,
                'createdAt' => (string) ($row['created_at'] ?? ''),
            ];
        }

        return [
            'items' => $items,
            'page' => $page,
            'perPage' => $perPage,
            'total' => $total,
            'totalPages' => (int) max(1, ceil($total / $perPage)),
        ];
    }

    public function deleteNetworkMessage(int $id): void
    {
        $stmt = $this->db->prepare(
            'UPDATE network_messages SET deleted_at = NOW() WHERE id = :id AND deleted_at IS NULL'
        );
        $stmt->execute(['id' => $id]);
        if ($stmt->rowCount() === 0) {
            throw new RuntimeException('MESSAGE_NOT_FOUND');
        }
    }

    // ----------------------------------------------------------------- support
    public function listSupportRequests(array $q): array
    {
        if (!$this->tableExists('support_requests')) {
            return ['items' => [], 'page' => 1, 'perPage' => 20, 'total' => 0, 'totalPages' => 1];
        }
        $page = max(1, (int) ($q['page'] ?? 1));
        $perPage = min(100, max(1, (int) ($q['perPage'] ?? 20)));
        $offset = ($page - 1) * $perPage;
        $status = trim((string) ($q['status'] ?? ''));
        $category = trim((string) ($q['category'] ?? ''));

        $where = ['1=1'];
        $params = [];
        $id = (int) ($q['id'] ?? 0);
        if ($id > 0) {
            $where[] = 'sr.id = :id';
            $params['id'] = $id;
        }
        if ($status !== '') {
            $where[] = 'sr.status = :status';
            $params['status'] = $status;
        }
        if (in_array($category, ['accommodation', 'financial'], true)) {
            $where[] = 'sr.category = :cat';
            $params['cat'] = $category;
        }
        $sqlWhere = implode(' AND ', $where);

        $countStmt = $this->db->prepare("SELECT COUNT(*) FROM support_requests sr WHERE {$sqlWhere}");
        $countStmt->execute($params);
        $total = (int) $countStmt->fetchColumn();

        $stmt = $this->db->prepare(
            "SELECT sr.*, u.first_name, u.last_name, u.phone_number,
                    res.title AS resource_title, res.capacity AS resource_capacity,
                    res.city AS resource_city, res.province AS resource_province
             FROM support_requests sr
             LEFT JOIN users u ON u.id = sr.user_id
             LEFT JOIN support_resources res ON res.id = sr.resource_id
             WHERE {$sqlWhere}
             ORDER BY FIELD(sr.status, 'submitted', 'under_review', 'approved', 'completed', 'rejected'), sr.id DESC
             LIMIT {$perPage} OFFSET {$offset}"
        );
        $stmt->execute($params);
        $items = [];
        foreach ($stmt->fetchAll() ?: [] as $row) {
            $items[] = $this->serializeSupportRequest($row);
        }

        return [
            'items' => $items,
            'page' => $page,
            'perPage' => $perPage,
            'total' => $total,
            'totalPages' => (int) max(1, ceil($total / $perPage)),
            'statuses' => self::SUPPORT_STATUSES,
        ];
    }

    public function getSupportRequest(int $id): array
    {
        $stmt = $this->db->prepare(
            'SELECT sr.*, u.first_name, u.last_name, u.phone_number,
                    res.title AS resource_title, res.capacity AS resource_capacity,
                    res.city AS resource_city, res.province AS resource_province
             FROM support_requests sr
             LEFT JOIN users u ON u.id = sr.user_id
             LEFT JOIN support_resources res ON res.id = sr.resource_id
             WHERE sr.id = :id LIMIT 1'
        );
        $stmt->execute(['id' => $id]);
        $row = $stmt->fetch();
        if (!$row) {
            throw new RuntimeException('REQUEST_NOT_FOUND');
        }
        return $this->serializeSupportRequest($row);
    }

    /**
     * تأیید ادمین → under_review (صف نماینده).
     * رد ادمین → rejected با دلیل اجباری.
     * ادمین نمی‌تواند approved بزند (ظرفیت فقط با تأیید نماینده کم می‌شود).
     */
    public function patchSupportRequest(int $id, array $input): array
    {
        $current = $this->getSupportRequest($id);
        $action = strtolower(trim((string) ($input['action'] ?? '')));
        $status = trim((string) ($input['status'] ?? ''));
        $adminNote = trim((string) ($input['adminNote'] ?? $input['note'] ?? ''));
        $repNote = $input['repNote'] ?? null;

        if ($action === 'approve' || $status === 'under_review') {
            if (($current['status'] ?? '') !== 'submitted' && ($current['status'] ?? '') !== 'under_review') {
                throw new RuntimeException('INVALID_STATUS');
            }
            $this->db->prepare(
                'UPDATE support_requests SET status = :st, admin_note = COALESCE(NULLIF(:note, \'\'), admin_note) WHERE id = :id'
            )->execute([
                'st' => 'under_review',
                'note' => $adminNote !== '' ? $adminNote : ($current['adminNote'] ?? ''),
                'id' => $id,
            ]);
            return $this->getSupportRequest($id);
        }

        if ($action === 'reject' || $status === 'rejected') {
            if ($adminNote === '') {
                throw new RuntimeException('ADMIN_REJECT_REASON_REQUIRED');
            }
            $this->db->prepare(
                'UPDATE support_requests SET status = :st, admin_note = :note WHERE id = :id'
            )->execute(['st' => 'rejected', 'note' => $adminNote, 'id' => $id]);
            return $this->getSupportRequest($id);
        }

        // تغییر دستی محدود — approved فقط از مسیر نماینده مجاز است.
        if ($status === 'approved') {
            throw new RuntimeException('ADMIN_CANNOT_APPROVE_CAPACITY');
        }
        if ($status !== '' && !in_array($status, self::SUPPORT_STATUSES, true)) {
            throw new RuntimeException('INVALID_STATUS');
        }
        if ($status === '') {
            throw new RuntimeException('VALIDATION');
        }

        $this->db->prepare(
            'UPDATE support_requests
             SET status = :st,
                 admin_note = COALESCE(:admin_note, admin_note),
                 rep_note = COALESCE(:rep_note, rep_note)
             WHERE id = :id'
        )->execute([
            'st' => $status,
            'admin_note' => $adminNote !== '' ? $adminNote : null,
            'rep_note' => is_string($repNote) ? $repNote : null,
            'id' => $id,
        ]);

        return $this->getSupportRequest($id);
    }

    /** @param array<string,mixed> $row */
    private function serializeSupportRequest(array $row): array
    {
        $formData = null;
        if (!empty($row['form_data'])) {
            $decoded = json_decode((string) $row['form_data'], true);
            if (is_array($decoded)) {
                $formData = $decoded;
            }
        }

        return [
            'id' => (int) $row['id'],
            'trackingCode' => (string) $row['tracking_code'],
            'category' => (string) $row['category'],
            'status' => (string) $row['status'],
            'peopleCount' => (int) ($row['people_count'] ?? 1),
            'userId' => (int) $row['user_id'],
            'userName' => trim(($row['first_name'] ?? '') . ' ' . ($row['last_name'] ?? '')),
            'phone' => $row['phone_number'] ?? null,
            'resourceId' => isset($row['resource_id']) ? (int) $row['resource_id'] : null,
            'resourceTitle' => $row['resource_title'] ?? null,
            'resourceCapacity' => isset($row['resource_capacity']) ? (int) $row['resource_capacity'] : null,
            'resourceCity' => $row['resource_city'] ?? null,
            'resourceProvince' => $row['resource_province'] ?? null,
            'adminNote' => $row['admin_note'] ?? null,
            'repNote' => $row['rep_note'] ?? null,
            'formData' => $formData,
            'createdAt' => (string) ($row['created_at'] ?? ''),
            'updatedAt' => (string) ($row['updated_at'] ?? ''),
            'attachmentUrl' => $row['attachment_url'] ?? null,
            'attachmentName' => $row['attachment_name'] ?? null,
            'attachmentSize' => isset($row['attachment_size']) ? (int) $row['attachment_size'] : null,
            'attachmentMime' => $row['attachment_mime'] ?? null,
            'attachments' => !empty($row['attachments_json']) ? json_decode((string) $row['attachments_json'], true) : [],
            'provinceName' => $row['province_name'] ?? null,
            'neighborhoodName' => $row['neighborhood_name'] ?? null,
            'targetOfficeName' => $row['target_office_name'] ?? null,
            'timeline' => !empty($row['timeline_json']) ? json_decode((string) $row['timeline_json'], true) : [],
            'officialResponse' => $row['official_response'] ?? null,
            'officialResponderName' => $row['official_responder_name'] ?? null,
            'clarificationQuestion' => $row['clarification_question'] ?? null,
            'clarificationAnswer' => $row['clarification_answer'] ?? null,
            'clarificationAttachmentUrl' => $row['clarification_attachment_url'] ?? null,
            'clarificationAttachmentName' => $row['clarification_attachment_name'] ?? null,
        ];
    }

    // ------------------------------------------------------------- rep activity
    public function listRepPosts(array $q): array
    {
        if (!$this->tableExists('rep_posts')) {
            return ['items' => [], 'page' => 1, 'perPage' => 20, 'total' => 0, 'totalPages' => 1];
        }
        $page = max(1, (int) ($q['page'] ?? 1));
        $perPage = min(100, max(1, (int) ($q['perPage'] ?? 20)));
        $offset = ($page - 1) * $perPage;
        $scope = trim((string) ($q['scope'] ?? ''));

        $where = ['1=1'];
        $params = [];
        if (in_array($scope, ['public', 'colleagues'], true)) {
            $where[] = 'p.scope = :scope';
            $params['scope'] = $scope;
        }
        $sqlWhere = implode(' AND ', $where);

        $countStmt = $this->db->prepare("SELECT COUNT(*) FROM rep_posts p WHERE {$sqlWhere}");
        $countStmt->execute($params);
        $total = (int) $countStmt->fetchColumn();

        $stmt = $this->db->prepare(
            "SELECT p.*, u.first_name, u.last_name
             FROM rep_posts p
             LEFT JOIN users u ON u.id = p.rep_user_id
             WHERE {$sqlWhere}
             ORDER BY p.id DESC LIMIT {$perPage} OFFSET {$offset}"
        );
        $stmt->execute($params);
        $items = [];
        foreach ($stmt->fetchAll() ?: [] as $row) {
            $items[] = [
                'id' => (int) $row['id'],
                'repUserId' => (int) $row['rep_user_id'],
                'repName' => trim(($row['first_name'] ?? '') . ' ' . ($row['last_name'] ?? '')),
                'scope' => (string) $row['scope'],
                'kind' => (string) $row['kind'],
                'title' => (string) ($row['title'] ?? ''),
                'body' => mb_substr((string) ($row['body'] ?? ''), 0, 200),
                'likeCount' => (int) ($row['like_count'] ?? 0),
                'createdAt' => (string) ($row['created_at'] ?? ''),
            ];
        }

        return [
            'items' => $items,
            'page' => $page,
            'perPage' => $perPage,
            'total' => $total,
            'totalPages' => (int) max(1, ceil($total / $perPage)),
        ];
    }

    public function deleteRepPost(int $id): void
    {
        $stmt = $this->db->prepare('DELETE FROM rep_posts WHERE id = :id');
        $stmt->execute(['id' => $id]);
        if ($stmt->rowCount() === 0) {
            throw new RuntimeException('POST_NOT_FOUND');
        }
    }

    public function getRepPost(int $id): array
    {
        $stmt = $this->db->prepare(
            'SELECT p.*, u.first_name, u.last_name, u.phone_number
             FROM rep_posts p
             LEFT JOIN users u ON u.id = p.rep_user_id
             WHERE p.id = :id
             LIMIT 1'
        );
        $stmt->execute(['id' => $id]);
        $row = $stmt->fetch();
        if (!$row) {
            throw new RuntimeException('POST_NOT_FOUND');
        }
        return [
            'id' => (int) $row['id'],
            'repUserId' => (int) $row['rep_user_id'],
            'repName' => trim(($row['first_name'] ?? '') . ' ' . ($row['last_name'] ?? '')),
            'repPhone' => (string) ($row['phone_number'] ?? ''),
            'scope' => (string) ($row['scope'] ?? 'public'),
            'channel' => (string) ($row['channel'] ?? 'feed'),
            'kind' => (string) ($row['kind'] ?? 'text'),
            'topic' => (string) ($row['topic'] ?? ''),
            'title' => (string) ($row['title'] ?? ''),
            'body' => (string) ($row['body'] ?? ''),
            'mediaUrl' => (string) ($row['media_url'] ?? ''),
            'mediaLabel' => (string) ($row['media_label'] ?? ''),
            'activityCategory' => (string) ($row['activity_category'] ?? ''),
            'activityStatus' => (string) ($row['activity_status'] ?? ''),
            'liveDurationMin' => isset($row['live_duration_min']) ? (int) $row['live_duration_min'] : null,
            'liveStatus' => (string) ($row['live_status'] ?? ''),
            'scheduledAt' => (string) ($row['scheduled_at'] ?? ''),
            'likeCount' => (int) ($row['like_count'] ?? 0),
            'viewCount' => (int) ($row['view_count'] ?? 0),
            'isPinned' => (int) ($row['is_pinned'] ?? 0) === 1,
            'createdAt' => (string) ($row['created_at'] ?? ''),
            'updatedAt' => (string) ($row['updated_at'] ?? ''),
            'attachmentUrl' => $row['attachment_url'] ?? null,
            'attachmentName' => $row['attachment_name'] ?? null,
            'attachmentSize' => isset($row['attachment_size']) ? (int) $row['attachment_size'] : null,
            'attachmentMime' => $row['attachment_mime'] ?? null,
            'attachments' => !empty($row['attachments_json']) ? json_decode((string) $row['attachments_json'], true) : [],
            'provinceName' => $row['province_name'] ?? null,
            'neighborhoodName' => $row['neighborhood_name'] ?? null,
            'targetOfficeName' => $row['target_office_name'] ?? null,
            'timeline' => !empty($row['timeline_json']) ? json_decode((string) $row['timeline_json'], true) : [],
            'officialResponse' => $row['official_response'] ?? null,
            'officialResponderName' => $row['official_responder_name'] ?? null,
            'clarificationQuestion' => $row['clarification_question'] ?? null,
            'clarificationAnswer' => $row['clarification_answer'] ?? null,
            'clarificationAttachmentUrl' => $row['clarification_attachment_url'] ?? null,
            'clarificationAttachmentName' => $row['clarification_attachment_name'] ?? null,
        ];
    }

    public function patchRepPost(int $id, array $data): array
    {
        $this->getRepPost($id);
        $fields = [];
        $params = ['id' => $id];

        if (array_key_exists('title', $data)) {
            $fields[] = 'title = :title';
            $params['title'] = trim((string) $data['title']) !== '' ? trim((string) $data['title']) : null;
        }
        if (array_key_exists('body', $data)) {
            $fields[] = 'body = :body';
            $params['body'] = (string) $data['body'];
        }
        if (array_key_exists('topic', $data)) {
            $fields[] = 'topic = :topic';
            $params['topic'] = trim((string) $data['topic']) !== '' ? trim((string) $data['topic']) : null;
        }
        if (array_key_exists('scope', $data)) {
            $scope = (string) $data['scope'];
            if (in_array($scope, ['public', 'colleagues'], true)) {
                $fields[] = 'scope = :scope';
                $params['scope'] = $scope;
            }
        }
        if (array_key_exists('kind', $data)) {
            $fields[] = 'kind = :kind';
            $params['kind'] = (string) $data['kind'];
        }
        if (array_key_exists('channel', $data) && $this->hasColumn('rep_posts', 'channel')) {
            $fields[] = 'channel = :channel';
            $params['channel'] = (string) $data['channel'];
        }
        if (array_key_exists('mediaUrl', $data) || array_key_exists('media_url', $data)) {
            $mUrl = $data['mediaUrl'] ?? $data['media_url'];
            if ($this->hasColumn('rep_posts', 'media_url')) {
                $fields[] = 'media_url = :media_url';
                $params['media_url'] = trim((string) $mUrl) !== '' ? trim((string) $mUrl) : null;
            }
        }
        if (array_key_exists('mediaLabel', $data) || array_key_exists('media_label', $data)) {
            $mLabel = $data['mediaLabel'] ?? $data['media_label'];
            if ($this->hasColumn('rep_posts', 'media_label')) {
                $fields[] = 'media_label = :media_label';
                $params['media_label'] = trim((string) $mLabel) !== '' ? trim((string) $mLabel) : null;
            }
        }
        if (array_key_exists('activityCategory', $data) || array_key_exists('activity_category', $data)) {
            $val = $data['activityCategory'] ?? $data['activity_category'];
            if ($this->hasColumn('rep_posts', 'activity_category')) {
                $fields[] = 'activity_category = :act_cat';
                $params['act_cat'] = trim((string) $val) !== '' ? trim((string) $val) : null;
            }
        }
        if (array_key_exists('activityStatus', $data) || array_key_exists('activity_status', $data)) {
            $val = $data['activityStatus'] ?? $data['activity_status'];
            if ($this->hasColumn('rep_posts', 'activity_status')) {
                $fields[] = 'activity_status = :act_stat';
                $params['act_stat'] = trim((string) $val) !== '' ? trim((string) $val) : null;
            }
        }
        if (array_key_exists('isPinned', $data) || array_key_exists('is_pinned', $data)) {
            $val = $data['isPinned'] ?? $data['is_pinned'];
            if ($this->hasColumn('rep_posts', 'is_pinned')) {
                $fields[] = 'is_pinned = :is_pinned';
                $params['is_pinned'] = $val ? 1 : 0;
            }
        }

        if (!empty($fields)) {
            if ($this->hasColumn('rep_posts', 'updated_at')) {
                $fields[] = 'updated_at = NOW()';
            }
            $sql = 'UPDATE rep_posts SET ' . implode(', ', $fields) . ' WHERE id = :id';
            $stmt = $this->db->prepare($sql);
            $stmt->execute($params);
        }

        return $this->getRepPost($id);
    }

    public function listHotTopics(): array
    {
        if (!$this->tableExists('rep_hot_topics')) {
            return ['items' => []];
        }
        $rows = $this->db->query(
            'SELECT t.*, u.first_name, u.last_name
             FROM rep_hot_topics t
             LEFT JOIN users u ON u.id = t.raised_by_rep_id
             ORDER BY t.id DESC LIMIT 100'
        )->fetchAll() ?: [];
        $items = [];
        foreach ($rows as $row) {
            $items[] = [
                'id' => (int) $row['id'],
                'title' => (string) $row['title'],
                'description' => (string) ($row['description'] ?? ''),
                'domain' => (string) ($row['domain'] ?? ''),
                'status' => (string) $row['status'],
                'confirmCount' => (int) ($row['confirm_count'] ?? 0),
                'raisedBy' => trim(($row['first_name'] ?? '') . ' ' . ($row['last_name'] ?? '')),
                'createdAt' => (string) ($row['created_at'] ?? ''),
            ];
        }
        return ['items' => $items, 'statuses' => self::HOT_TOPIC_STATUSES];
    }

    public function patchHotTopic(int $id, array $input): array
    {
        $status = (string) ($input['status'] ?? '');
        if (!in_array($status, self::HOT_TOPIC_STATUSES, true)) {
            throw new RuntimeException('INVALID_STATUS');
        }
        $stmt = $this->db->prepare('UPDATE rep_hot_topics SET status = :st WHERE id = :id');
        $stmt->execute(['st' => $status, 'id' => $id]);
        if ($stmt->rowCount() === 0) {
            // still ok if same status
            $check = $this->db->prepare('SELECT id FROM rep_hot_topics WHERE id = :id');
            $check->execute(['id' => $id]);
            if (!$check->fetch()) {
                throw new RuntimeException('TOPIC_NOT_FOUND');
            }
        }
        $list = $this->listHotTopics()['items'];
        foreach ($list as $item) {
            if ($item['id'] === $id) {
                return $item;
            }
        }
        return ['id' => $id, 'status' => $status];
    }

    // ---------------------------------------------------------------- home CMS
    public function homeCmsIndex(): array
    {
        return [
            'banners' => $this->listBanners(),
            'quickAccess' => $this->listQuickAccess(),
            'civicUpdates' => $this->listCivicUpdates(),
            'civicTopics' => $this->listCivicTopics(),
        ];
    }

    public function listBanners(): array
    {
        if (!$this->tableExists('home_banners')) {
            return [];
        }
        $rows = $this->db->query(
            'SELECT * FROM home_banners ORDER BY sort_order ASC, id ASC'
        )->fetchAll() ?: [];
        return array_map(static function (array $r): array {
            return [
                'id' => (int) $r['id'],
                'title' => (string) $r['title'],
                'description' => (string) ($r['description'] ?? ''),
                'ctaText' => (string) ($r['cta_text'] ?? ''),
                'icon' => (string) ($r['icon'] ?? ''),
                'imageUrl' => (string) ($r['image_url'] ?? ''),
                'linkRoute' => (string) ($r['link_route'] ?? ''),
                'sortOrder' => (int) ($r['sort_order'] ?? 0),
                'isActive' => (int) ($r['is_active'] ?? 0) === 1,
            ];
        }, $rows);
    }

    public function saveBanner(array $input, ?int $id = null): array
    {
        $hasImageUrl = $this->hasColumn('home_banners', 'image_url');
        $img = trim((string) ($input['imageUrl'] ?? $input['image_url'] ?? ''));
        $fields = [
            'title' => trim((string) ($input['title'] ?? '')),
            'description' => (string) ($input['description'] ?? ''),
            'cta_text' => (string) ($input['ctaText'] ?? ''),
            'icon' => (string) ($input['icon'] ?? 'campaign'),
            'link_route' => (string) ($input['linkRoute'] ?? ''),
            'sort_order' => (int) ($input['sortOrder'] ?? 0),
            'is_active' => !empty($input['isActive']) ? 1 : 0,
        ];
        if ($fields['title'] === '') {
            throw new RuntimeException('VALIDATION');
        }
        if ($id === null) {
            if ($hasImageUrl) {
                $fields['image_url'] = $img !== '' ? $img : null;
                $this->db->prepare(
                    'INSERT INTO home_banners (title, description, cta_text, icon, image_url, link_route, sort_order, is_active)
                     VALUES (:title, :description, :cta_text, :icon, :image_url, :link_route, :sort_order, :is_active)'
                )->execute($fields);
            } else {
                $this->db->prepare(
                    'INSERT INTO home_banners (title, description, cta_text, icon, link_route, sort_order, is_active)
                     VALUES (:title, :description, :cta_text, :icon, :link_route, :sort_order, :is_active)'
                )->execute($fields);
            }
            $id = (int) $this->db->lastInsertId();
        } else {
            $fields['id'] = $id;
            if ($hasImageUrl) {
                $fields['image_url'] = $img !== '' ? $img : null;
                $this->db->prepare(
                    'UPDATE home_banners SET title=:title, description=:description, cta_text=:cta_text,
                     icon=:icon, image_url=:image_url, link_route=:link_route, sort_order=:sort_order, is_active=:is_active
                     WHERE id=:id'
                )->execute($fields);
            } else {
                $this->db->prepare(
                    'UPDATE home_banners SET title=:title, description=:description, cta_text=:cta_text,
                     icon=:icon, link_route=:link_route, sort_order=:sort_order, is_active=:is_active
                     WHERE id=:id'
                )->execute($fields);
            }
        }
        return ['id' => $id];
    }

    public function deleteBanner(int $id): void
    {
        $this->db->prepare('DELETE FROM home_banners WHERE id = :id')->execute(['id' => $id]);
    }

    public function listQuickAccess(): array
    {
        if (!$this->tableExists('home_quick_access')) {
            return [];
        }
        $rows = $this->db->query(
            'SELECT * FROM home_quick_access ORDER BY sort_order ASC, id ASC'
        )->fetchAll() ?: [];
        return array_map(static function (array $r): array {
            return [
                'id' => (int) $r['id'],
                'itemKey' => (string) $r['item_key'],
                'title' => (string) $r['title'],
                'subtitle' => (string) ($r['subtitle'] ?? ''),
                'icon' => (string) ($r['icon'] ?? ''),
                'route' => (string) ($r['route'] ?? ''),
                'sortOrder' => (int) ($r['sort_order'] ?? 0),
                'isActive' => (int) ($r['is_active'] ?? 0) === 1,
            ];
        }, $rows);
    }

    public function saveQuickAccess(array $input, ?int $id = null): array
    {
        $fields = [
            'item_key' => trim((string) ($input['itemKey'] ?? '')),
            'title' => trim((string) ($input['title'] ?? '')),
            'subtitle' => (string) ($input['subtitle'] ?? ''),
            'icon' => (string) ($input['icon'] ?? 'apps'),
            'route' => (string) ($input['route'] ?? ''),
            'sort_order' => (int) ($input['sortOrder'] ?? 0),
            'is_active' => !empty($input['isActive']) ? 1 : 0,
        ];
        if ($fields['title'] === '' || $fields['item_key'] === '') {
            throw new RuntimeException('VALIDATION');
        }
        if ($id === null) {
            $this->db->prepare(
                'INSERT INTO home_quick_access (item_key, title, subtitle, icon, route, sort_order, is_active)
                 VALUES (:item_key, :title, :subtitle, :icon, :route, :sort_order, :is_active)'
            )->execute($fields);
            $id = (int) $this->db->lastInsertId();
        } else {
            $fields['id'] = $id;
            $this->db->prepare(
                'UPDATE home_quick_access SET item_key=:item_key, title=:title, subtitle=:subtitle,
                 icon=:icon, route=:route, sort_order=:sort_order, is_active=:is_active WHERE id=:id'
            )->execute($fields);
        }
        return ['id' => $id];
    }

    public function deleteQuickAccess(int $id): void
    {
        $this->db->prepare('DELETE FROM home_quick_access WHERE id = :id')->execute(['id' => $id]);
    }

    public function listCivicUpdates(): array
    {
        if (!$this->tableExists('civic_updates')) {
            return [];
        }
        $hasTopicKey = $this->hasColumn('civic_updates', 'topic_key');
        $hasTopicsTable = $this->tableExists('civic_topics');
        $sql = ($hasTopicKey && $hasTopicsTable)
            ? 'SELECT cu.*, ct.label AS topic_label FROM civic_updates cu LEFT JOIN civic_topics ct ON ct.topic_key = cu.topic_key ORDER BY cu.published_at DESC, cu.id DESC LIMIT 100'
            : 'SELECT * FROM civic_updates ORDER BY published_at DESC, id DESC LIMIT 100';
        $rows = $this->db->query($sql)->fetchAll() ?: [];
        return array_map(static function (array $r): array {
            return [
                'id' => (int) $r['id'],
                'updateType' => (string) $r['update_type'],
                'topicKey' => isset($r['topic_key']) && $r['topic_key'] !== '' ? (string) $r['topic_key'] : null,
                'topicLabel' => isset($r['topic_label']) && $r['topic_label'] !== '' ? (string) $r['topic_label'] : null,
                'title' => (string) $r['title'],
                'description' => (string) ($r['description'] ?? ''),
                'actionText' => (string) ($r['action_text'] ?? ''),
                'source' => (string) ($r['source'] ?? 'manual'),
                'externalUrl' => $r['external_url'] ?? null,
                'isActive' => (int) ($r['is_active'] ?? 0) === 1,
                'publishedAt' => (string) ($r['published_at'] ?? ''),
            ];
        }, $rows);
    }

    public function saveCivicUpdate(array $input, ?int $id = null): array
    {
        $topicKey = isset($input['topicKey']) ? trim((string) $input['topicKey']) : null;
        if ($topicKey === '') {
            $topicKey = null;
        }
        $fields = [
            'update_type' => (string) ($input['updateType'] ?? 'session'),
            'title' => trim((string) ($input['title'] ?? '')),
            'description' => (string) ($input['description'] ?? ''),
            'action_text' => trim((string) ($input['actionText'] ?? '')) ?: 'مشاهده',
            'source' => (string) ($input['source'] ?? 'manual'),
            'external_url' => ($input['externalUrl'] ?? '') !== '' ? (string) $input['externalUrl'] : null,
            'is_active' => !empty($input['isActive']) ? 1 : 0,
            'published_at' => (string) ($input['publishedAt'] ?? date('Y-m-d H:i:s')),
        ];
        if ($fields['title'] === '') {
            throw new RuntimeException('VALIDATION');
        }
        if (!in_array($fields['update_type'], ['session', 'law', 'rep_activity', 'hot_suggestion'], true)) {
            $fields['update_type'] = 'session';
        }
        $hasTopicKey = $this->hasColumn('civic_updates', 'topic_key');
        if ($hasTopicKey) {
            $fields['topic_key'] = $topicKey;
        }
        if ($id === null) {
            $cols = 'update_type, title, description, action_text, source, external_url, is_active, published_at' . ($hasTopicKey ? ', topic_key' : '');
            $vals = ':update_type, :title, :description, :action_text, :source, :external_url, :is_active, :published_at' . ($hasTopicKey ? ', :topic_key' : '');
            $this->db->prepare("INSERT INTO civic_updates ({$cols}) VALUES ({$vals})")->execute($fields);
            $id = (int) $this->db->lastInsertId();
        } else {
            $fields['id'] = $id;
            $setTopic = $hasTopicKey ? ', topic_key=:topic_key' : '';
            $this->db->prepare(
                "UPDATE civic_updates SET update_type=:update_type, title=:title, description=:description,
                 action_text=:action_text, source=:source, external_url=:external_url,
                 is_active=:is_active, published_at=:published_at{$setTopic} WHERE id=:id"
            )->execute($fields);
        }
        return ['id' => $id];
    }

    public function deleteCivicUpdate(int $id): void
    {
        $this->db->prepare('DELETE FROM civic_updates WHERE id = :id')->execute(['id' => $id]);
    }

    public function listCivicTopics(): array
    {
        if (!$this->tableExists('civic_topics')) {
            return [];
        }
        $hasUpdatesTopic = $this->tableExists('civic_updates') && $this->hasColumn('civic_updates', 'topic_key');
        $sql = $hasUpdatesTopic
            ? 'SELECT ct.*, (SELECT COUNT(*) FROM civic_updates cu WHERE cu.topic_key = ct.topic_key) AS updates_count FROM civic_topics ct ORDER BY ct.sort_order ASC, ct.id ASC'
            : 'SELECT ct.*, 0 AS updates_count FROM civic_topics ct ORDER BY ct.sort_order ASC, ct.id ASC';
        $rows = $this->db->query($sql)->fetchAll() ?: [];
        return array_map(static function (array $r): array {
            return [
                'id' => (int) $r['id'],
                'topicKey' => (string) $r['topic_key'],
                'label' => (string) $r['label'],
                'sortOrder' => (int) ($r['sort_order'] ?? 0),
                'isActive' => (int) ($r['is_active'] ?? 0) === 1,
                'updatesCount' => (int) ($r['updates_count'] ?? 0),
            ];
        }, $rows);
    }

    public function saveCivicTopic(array $input, ?int $id = null): array
    {
        $label = trim((string) ($input['label'] ?? ''));
        if ($label === '') {
            throw new RuntimeException('VALIDATION');
        }
        $sortOrder = (int) ($input['sortOrder'] ?? 0);
        $isActive = array_key_exists('isActive', $input) ? (!empty($input['isActive']) ? 1 : 0) : 1;

        if ($id === null) {
            $rawKey = trim((string) ($input['topicKey'] ?? ''));
            $topicKey = $rawKey !== ''
                ? preg_replace('/[^a-zA-Z0-9_]/', '_', $rawKey)
                : 'tag_' . substr(md5($label . microtime(true)), 0, 8);
            $stmt = $this->db->prepare(
                'INSERT INTO civic_topics (topic_key, label, sort_order, is_active) VALUES (:topic_key, :label, :sort_order, :is_active)'
            );
            $stmt->execute([
                'topic_key' => $topicKey,
                'label' => $label,
                'sort_order' => $sortOrder,
                'is_active' => $isActive,
            ]);
            return ['id' => (int) $this->db->lastInsertId(), 'topicKey' => $topicKey, 'label' => $label];
        }

        $oldStmt = $this->db->prepare('SELECT topic_key FROM civic_topics WHERE id = :id LIMIT 1');
        $oldStmt->execute(['id' => $id]);
        $oldKey = $oldStmt->fetchColumn();
        if ($oldKey === false) {
            throw new RuntimeException('NOT_FOUND');
        }

        $rawKey = trim((string) ($input['topicKey'] ?? ''));
        $newKey = $rawKey !== '' ? preg_replace('/[^a-zA-Z0-9_]/', '_', $rawKey) : (string) $oldKey;

        $this->db->beginTransaction();
        try {
            $this->db->prepare(
                'UPDATE civic_topics SET topic_key = :topic_key, label = :label, sort_order = :sort_order, is_active = :is_active WHERE id = :id'
            )->execute([
                'id' => $id,
                'topic_key' => $newKey,
                'label' => $label,
                'sort_order' => $sortOrder,
                'is_active' => $isActive,
            ]);

            if ($newKey !== (string) $oldKey && $this->tableExists('civic_updates') && $this->hasColumn('civic_updates', 'topic_key')) {
                $this->db->prepare('UPDATE civic_updates SET topic_key = :new_key WHERE topic_key = :old_key')
                    ->execute(['new_key' => $newKey, 'old_key' => (string) $oldKey]);
            }
            $this->db->commit();
        } catch (\Throwable $e) {
            if ($this->db->inTransaction()) {
                $this->db->rollBack();
            }
            throw $e;
        }
        return ['id' => $id, 'topicKey' => $newKey, 'label' => $label];
    }

    public function deleteCivicTopic(int $id): array
    {
        $stmt = $this->db->prepare('SELECT topic_key FROM civic_topics WHERE id = :id LIMIT 1');
        $stmt->execute(['id' => $id]);
        $topicKey = $stmt->fetchColumn();
        if ($topicKey === false) {
            throw new RuntimeException('NOT_FOUND');
        }

        $deletedUpdates = 0;
        $this->db->beginTransaction();
        try {
            if ($this->tableExists('civic_updates') && $this->hasColumn('civic_updates', 'topic_key')) {
                $delUpd = $this->db->prepare('DELETE FROM civic_updates WHERE topic_key = :topic_key');
                $delUpd->execute(['topic_key' => (string) $topicKey]);
                $deletedUpdates = $delUpd->rowCount();
            }
            $this->db->prepare('DELETE FROM civic_topics WHERE id = :id')->execute(['id' => $id]);
            $this->db->commit();
        } catch (\Throwable $e) {
            if ($this->db->inTransaction()) {
                $this->db->rollBack();
            }
            throw $e;
        }
        return ['deleted' => true, 'deletedUpdatesCount' => $deletedUpdates];
    }
    // ---------------------------------------------------------------- helpers
    /** @param array<string,mixed> $row */
    private function serializeUser(array $row, bool $full = false): array
    {
        $out = [
            'id' => (int) $row['id'],
            'firstName' => (string) ($row['first_name'] ?? ''),
            'lastName' => (string) ($row['last_name'] ?? ''),
            'fullName' => trim(($row['first_name'] ?? '') . ' ' . ($row['last_name'] ?? '')),
            'phoneNumber' => $row['phone_number'] ?? null,
            'username' => $row['username'] ?? null,
            'email' => $row['email'] ?? null,
            'role' => (string) ($row['role'] ?? 'citizen'),
            'cityId' => isset($row['city_id']) && $row['city_id'] !== null ? (int) $row['city_id'] : null,
            'profileCompleted' => (int) ($row['profile_completed'] ?? 0) === 1,
            'isActive' => (int) ($row['is_active'] ?? 0) === 1,
            'createdAt' => (string) ($row['created_at'] ?? ''),
        ];
        if ($full) {
            $out['electoralDistrict'] = $row['electoral_district'] ?? null;
            $out['representationPeriod'] = $row['representation_period'] ?? null;
            $out['avatarUrl'] = $row['avatar_url'] ?? null;
            $out['gender'] = $row['gender'] ?? null;
            $out['birthDate'] = $row['birth_date'] ?? null;
            $out['bio'] = $row['bio'] ?? null;
            $out['deletedAt'] = $row['deleted_at'] ?? null;
            $out['updatedAt'] = (string) ($row['updated_at'] ?? '');
            $out['cityName'] = $row['city_name'] ?? null;
            $out['province'] = $row['province_name'] ?? ($row['city_province'] ?? null);
            $out['hasPassword'] = !empty($row['has_password']) || !empty($row['password_hash']);
            $supervisorId = isset($row['supervisor_user_id']) && $row['supervisor_user_id'] !== null
                ? (int) $row['supervisor_user_id']
                : null;
            $out['supervisorUserId'] = $supervisorId;
            $supName = trim((string) ($row['supervisor_full_name'] ?? ''));
            $out['supervisorFullName'] = $supName !== '' ? $supName : null;
        }
        return $out;
    }

    /** @param array<string,mixed> $row */
    private function serializeSuggestion(array $row): array
    {
        $domains = [];
        if (!empty($row['related_domains'])) {
            $decoded = json_decode((string) $row['related_domains'], true);
            if (is_array($decoded)) {
                $domains = array_values($decoded);
            }
        }

        return [
            'id' => (int) $row['id'],
            'title' => (string) $row['title'],
            'description' => (string) ($row['description'] ?? ''),
            'type' => (string) ($row['suggestion_type'] ?? ''),
            'scope' => (string) ($row['location_scope'] ?? ''),
            'status' => (string) ($row['status'] ?? ''),
            'supportCount' => (int) ($row['support_count'] ?? 0),
            'notUsefulCount' => (int) ($row['not_useful_count'] ?? 0),
            'hot' => (int) ($row['support_count'] ?? 0) >= 10,
            'publishToPeopleNetwork' => !empty($row['publish_to_people_network']),
            'relatedDomains' => $domains,
            'cityId' => isset($row['city_id']) ? (int) $row['city_id'] : null,
            'cityName' => $row['city_name'] ?? null,
            'authorId' => (int) ($row['author_id'] ?? 0),
            'authorName' => trim(($row['first_name'] ?? '') . ' ' . ($row['last_name'] ?? '')),
            'authorPhone' => $row['phone_number'] ?? null,
            'createdAt' => (string) ($row['created_at'] ?? ''),
            'updatedAt' => (string) ($row['updated_at'] ?? ''),
            'attachmentUrl' => $row['attachment_url'] ?? null,
            'attachmentName' => $row['attachment_name'] ?? null,
            'attachmentSize' => isset($row['attachment_size']) ? (int) $row['attachment_size'] : null,
            'attachmentMime' => $row['attachment_mime'] ?? null,
            'attachments' => !empty($row['attachments_json']) ? json_decode((string) $row['attachments_json'], true) : [],
            'provinceName' => $row['province_name'] ?? null,
            'neighborhoodName' => $row['neighborhood_name'] ?? null,
            'targetOfficeName' => $row['target_office_name'] ?? null,
            'timeline' => !empty($row['timeline_json']) ? json_decode((string) $row['timeline_json'], true) : [],
            'officialResponse' => $row['official_response'] ?? null,
            'officialResponderName' => $row['official_responder_name'] ?? null,
            'clarificationQuestion' => $row['clarification_question'] ?? null,
            'clarificationAnswer' => $row['clarification_answer'] ?? null,
            'clarificationAttachmentUrl' => $row['clarification_attachment_url'] ?? null,
            'clarificationAttachmentName' => $row['clarification_attachment_name'] ?? null,
        ];
    }

    public function recentRepresentativeSyncRuns(): array
    {
        if (!$this->tableExists('representative_sync_runs')) {
            return ['items' => []];
        }
        $rows = $this->db->query(
            'SELECT id, started_at, finished_at, status, pages_scanned, reps_found, reps_saved, photos_saved, error_message
             FROM representative_sync_runs ORDER BY id DESC LIMIT 15'
        )->fetchAll() ?: [];
        return [
            'items' => array_map(static function (array $r): array {
                return [
                    'id' => (int) $r['id'],
                    'startedAt' => (string) ($r['started_at'] ?? ''),
                    'finishedAt' => $r['finished_at'] ?? null,
                    'status' => (string) $r['status'],
                    'pagesScanned' => (int) ($r['pages_scanned'] ?? 0),
                    'repsFound' => (int) ($r['reps_found'] ?? 0),
                    'repsSaved' => (int) ($r['reps_saved'] ?? 0),
                    'photosSaved' => (int) ($r['photos_saved'] ?? 0),
                    'errorMessage' => $r['error_message'] ?? null,
                ];
            }, $rows),
        ];
    }

    public function listVoteStances(array $q): array
    {
        if (!$this->tableExists('rep_votes_stances')) {
            return ['items' => [], 'page' => 1, 'perPage' => 20, 'total' => 0, 'totalPages' => 1];
        }
        $page = max(1, (int) ($q['page'] ?? 1));
        $perPage = min(100, max(1, (int) ($q['perPage'] ?? 20)));
        $offset = ($page - 1) * $perPage;
        $search = trim((string) ($q['q'] ?? ''));
        $type = trim((string) ($q['type'] ?? ''));

        $where = ['1=1'];
        $params = [];
        if ($search !== '') {
            $where[] = '(v.title LIKE :q OR v.body LIKE :q OR u.first_name LIKE :q OR u.last_name LIKE :q)';
            $params['q'] = '%' . $search . '%';
        }
        if ($type !== '' && in_array($type, ['vote', 'stance'], true)) {
            $where[] = 'v.entry_type = :type';
            $params['type'] = $type;
        }

        $whereSql = implode(' AND ', $where);
        $countStmt = $this->db->prepare("SELECT COUNT(*) FROM rep_votes_stances v LEFT JOIN users u ON u.id = v.rep_user_id WHERE {$whereSql}");
        $countStmt->execute($params);
        $total = (int) $countStmt->fetchColumn();

        $sql = "SELECT v.*, u.first_name, u.last_name, u.electoral_district
                FROM rep_votes_stances v
                LEFT JOIN users u ON u.id = v.rep_user_id
                WHERE {$whereSql}
                ORDER BY COALESCE(v.published_at, v.created_at) DESC, v.id DESC
                LIMIT :limit OFFSET :offset";
        $stmt = $this->db->prepare($sql);
        foreach ($params as $k => $v) {
            $stmt->bindValue($k, $v);
        }
        $stmt->bindValue('limit', $perPage, PDO::PARAM_INT);
        $stmt->bindValue('offset', $offset, PDO::PARAM_INT);
        $stmt->execute();
        $rows = $stmt->fetchAll() ?: [];

        return [
            'items' => array_map(static fn (array $r) => [
                'id' => (int) $r['id'],
                'repUserId' => (int) $r['rep_user_id'],
                'repName' => trim(($r['first_name'] ?? '') . ' ' . ($r['last_name'] ?? '')) ?: 'نامشخص',
                'district' => $r['electoral_district'] ?? '—',
                'entryType' => (string) ($r['entry_type'] ?? 'vote'),
                'title' => (string) ($r['title'] ?? ''),
                'body' => $r['body'] ?? null,
                'voteResult' => $r['vote_result'] ?? null,
                'stageLabel' => $r['stage_label'] ?? null,
                'sourceLabel' => $r['source_label'] ?? null,
                'sourceUrl' => $r['source_url'] ?? null,
                'actionLabel' => $r['action_label'] ?? null,
                'publishedAt' => $r['published_at'] ?? $r['created_at'] ?? null,
            ], $rows),
            'page' => $page,
            'perPage' => $perPage,
            'total' => $total,
            'totalPages' => (int) ceil($total / $perPage) ?: 1,
        ];
    }

    private function tableExists(string $table): bool
    {
        $stmt = $this->db->prepare(
            'SELECT COUNT(*) FROM information_schema.TABLES
             WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = :t'
        );
        $stmt->execute(['t' => $table]);
        return (int) $stmt->fetchColumn() > 0;
    }

    private function hasColumn(string $table, string $column): bool
    {
        $stmt = $this->db->prepare(
            'SELECT COUNT(*) FROM information_schema.COLUMNS
             WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = :t AND COLUMN_NAME = :c'
        );
        $stmt->execute(['t' => $table, 'c' => $column]);
        return (int) $stmt->fetchColumn() > 0;
    }
}
