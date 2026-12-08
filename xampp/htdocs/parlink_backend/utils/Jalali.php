<?php

declare(strict_types=1);

namespace Parlink\Utils;

final class Jalali
{
    public static function normalize(string $value): ?string
    {
        $digits = self::toEnglishDigits($value);
        if (preg_match('/(\d{4})[\/\-](\d{1,2})[\/\-](\d{1,2})/', $digits, $matches) !== 1) {
            return null;
        }
        return sprintf('%04d/%02d/%02d', (int) $matches[1], (int) $matches[2], (int) $matches[3]);
    }

    public static function compare(string $left, string $right): int
    {
        return strcmp($left, $right);
    }

    public static function toGregorianDate(string $jalali): ?string
    {
        $normalized = self::normalize($jalali);
        if ($normalized === null) {
            return null;
        }
        [$jy, $jm, $jd] = array_map('intval', explode('/', $normalized));
        [$gy, $gm, $gd] = self::jalaliToGregorian($jy, $jm, $jd);
        if ($gy < 1900 || $gy > 2100) {
            return null;
        }
        return sprintf('%04d-%02d-%02d', $gy, $gm, $gd);
    }

    public static function toEnglishDigits(string $value): string
    {
        return strtr($value, [
            '۰' => '0', '۱' => '1', '۲' => '2', '۳' => '3', '۴' => '4',
            '۵' => '5', '۶' => '6', '۷' => '7', '۸' => '8', '۹' => '9',
            '٠' => '0', '١' => '1', '٢' => '2', '٣' => '3', '٤' => '4',
            '٥' => '5', '٦' => '6', '٧' => '7', '٨' => '8', '٩' => '9',
        ]);
    }

    /** @return array{0:int,1:int,2:int} */
    private static function jalaliToGregorian(int $jy, int $jm, int $jd): array
    {
        $jy -= 979;
        $jm -= 1;
        $jd -= 1;
        $jDayNo = 365 * $jy + intdiv($jy, 33) * 8 + intdiv(($jy % 33 + 3), 4);
        for ($i = 0; $i < $jm; ++$i) {
            $jDayNo += $i < 6 ? 31 : 30;
        }
        $jDayNo += $jd;
        $gDayNo = $jDayNo + 79;
        $gy = 1600 + 400 * intdiv($gDayNo, 146097);
        $gDayNo %= 146097;
        $leap = true;
        if ($gDayNo >= 36525) {
            $gDayNo--;
            $gy += 100 * intdiv($gDayNo, 36524);
            $gDayNo %= 36524;
            if ($gDayNo >= 365) {
                $gDayNo++;
            } else {
                $leap = false;
            }
        }
        $gy += 4 * intdiv($gDayNo, 1461);
        $gDayNo %= 1461;
        if ($gDayNo >= 366) {
            $leap = false;
            $gDayNo--;
            $gy += intdiv($gDayNo, 365);
            $gDayNo %= 365;
        }
        $gd = $gDayNo + 1;
        $gDays = [31, $leap ? 29 : 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31];
        for ($gm = 0; $gm < 12 && $gd > $gDays[$gm]; $gm++) {
            $gd -= $gDays[$gm];
        }
        return [$gy, $gm + 1, $gd];
    }
}
