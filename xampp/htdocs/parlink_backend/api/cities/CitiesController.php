<?php

declare(strict_types=1);

namespace Parlink\Api\Cities;

use Parlink\Core\Response;
use Parlink\Models\City;
use Parlink\Models\Province;
use Parlink\Models\Village;

final class CitiesController
{
    public function __construct(
        private readonly City $cities,
        private readonly Province $provinces,
        private readonly ?Village $villages = null,
    ) {
    }

    public function listProvinces(): void
    {
        Response::success(['provinces' => $this->provinces->allActive()]);
    }

    public function list(): void
    {
        $provinceId = isset($_GET['provinceId']) ? (int) $_GET['provinceId'] : 0;
        if ($provinceId <= 0) {
            Response::error('VALIDATION_FAILED', 'پارامتر provinceId الزامی است.', 422);
            return;
        }

        if ($this->provinces->findById($provinceId) === null) {
            Response::error('PROVINCE_NOT_FOUND', 'استان یافت نشد.', 404);
            return;
        }

        Response::success(['cities' => $this->cities->byProvinceId($provinceId)]);
    }

    public function listVillages(): void
    {
        if ($this->villages === null) {
            Response::success(['villages' => []]);
            return;
        }

        $cityId = isset($_GET['cityId']) ? (int) $_GET['cityId'] : 0;
        if ($cityId <= 0) {
            Response::error('VALIDATION_FAILED', 'پارامتر cityId الزامی است.', 422);
            return;
        }

        if ($this->cities->findById($cityId) === null) {
            Response::error('CITY_NOT_FOUND', 'شهر یافت نشد.', 404);
            return;
        }

        Response::success(['villages' => $this->villages->byCityId($cityId)]);
    }
}
