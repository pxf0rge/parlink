#!/usr/bin/env python3
"""
ساخت لیست تمیز استان / شهر / روستا برای پارلینک با NARAROUTER (tmp_chat).

- شهرها: پاک‌سازی قطعی (حذف تهران ۱، بیرجند2 و ...)
- روستاها: از API با checkpoint قابل‌ادامه
- خروجی: cities.json ، villages.json ، _build_report.json

اجرا:
  python c:\\Parlink\\tools\\build_iran_locations.py
  python c:\\Parlink\\tools\\build_iran_locations.py --cities-only
"""

from __future__ import annotations

import argparse
import json
import re
import sys
import time
from pathlib import Path

ROOT = Path(r"c:\Parlink")
IRAN = ROOT / "xampp" / "htdocs" / "parlink_backend" / "data" / "iran"
sys.path.insert(0, str(ROOT))

from tmp_chat import chat  # noqa: E402

DISTRICT_RE = re.compile(r"^(.+?)\s*[0-9۰-۹]+$")
WS_RE = re.compile(r"\s+")
CHECKPOINT = IRAN / "_villages_checkpoint.json"


def norm_name(name: str) -> str:
    name = name.replace("\u200c", " ").replace("ي", "ی").replace("ك", "ک")
    return WS_RE.sub(" ", name).strip()


def base_city_name(name: str) -> str | None:
    n = norm_name(name)
    m = DISTRICT_RE.match(n)
    if not m:
        return None
    base = m.group(1).strip()
    return base if len(base) >= 2 else None


def clean_cities(raw: list[dict]) -> tuple[list[dict], dict]:
    by_key: dict[tuple[int, str], dict] = {}
    removed_districts = 0

    for c in raw:
        pid = int(c["province_id"])
        name = norm_name(str(c["name"]))
        if base_city_name(name) is not None:
            removed_districts += 1
            continue
        key = (pid, name)
        if key not in by_key:
            item = dict(c)
            item["name"] = name
            item["slug"] = name
            by_key[key] = item

    for c in raw:
        pid = int(c["province_id"])
        name = norm_name(str(c["name"]))
        base = base_city_name(name)
        if base is None:
            continue
        key = (pid, base)
        if key in by_key:
            continue
        item = dict(c)
        item["name"] = base
        item["slug"] = base
        by_key[key] = item

    cleaned = sorted(
        by_key.values(), key=lambda x: (int(x["province_id"]), str(x["name"]))
    )
    stats = {
        "raw": len(raw),
        "cleaned": len(cleaned),
        "removed_district_rows": removed_districts,
    }
    return cleaned, stats


def extract_json(text: str) -> object:
    text = text.strip()
    if text.startswith("```"):
        text = re.sub(r"^```(?:json)?\s*", "", text)
        text = re.sub(r"\s*```$", "", text)
    start_arr = text.find("[")
    start_obj = text.find("{")
    if start_arr == -1 and start_obj == -1:
        raise ValueError("no json in reply")
    if start_arr != -1 and (start_obj == -1 or start_arr < start_obj):
        start, end = start_arr, text.rfind("]")
    else:
        start, end = start_obj, text.rfind("}")
    if end == -1 or end <= start:
        raise ValueError("incomplete json")
    return json.loads(text[start : end + 1])


def chat_retry(prompt: str, *, retries: int = 5) -> str:
    last: Exception | None = None
    for attempt in range(retries):
        try:
            return chat([{"role": "user", "content": prompt}])
        except Exception as e:  # noqa: BLE001
            last = e
            wait = min(2 ** attempt, 20)
            print(f"    retry {attempt + 1}/{retries} after {wait}s: {e}", flush=True)
            time.sleep(wait)
    raise RuntimeError(str(last))


def ask_villages_chunk(province_name: str, cities: list[str]) -> dict[str, list[str]]:
    prompt = f"""کارشناس تقسیمات کشوری ایران هستی.
استان «{province_name}» — این شهرها/مراکز شهرستان:
{chr(10).join('- ' + c for c in cities)}

برای هر مورد، ۳ تا ۱۰ روستای واقعی و معروف همان شهرستان را بنویس.
الزامات:
- فقط روستا/آبادی واقعی (نه محله، نه منطقه شهرداری، نه شهر)
- اگر مرکز شهرستان است حتماً چند روستای اطراف را بیاور
- نام‌ها فارسی استاندارد

خروجی فقط JSON آرایه:
[{{"city":"نام دقیق یکی از لیست بالا","villages":["روستا۱","روستا۲"]}}]
"""
    reply = chat_retry(prompt)
    data = extract_json(reply)
    if not isinstance(data, list):
        raise ValueError("expected list")
    result: dict[str, list[str]] = {}
    for row in data:
        if not isinstance(row, dict):
            continue
        city = norm_name(str(row.get("city") or ""))
        villages_raw = row.get("villages") or []
        if not city or not isinstance(villages_raw, list):
            continue
        villages: list[str] = []
        seen: set[str] = set()
        for v in villages_raw:
            vn = norm_name(str(v))
            if not vn or vn == city or vn in seen:
                continue
            if base_city_name(vn) is not None:
                continue
            if re.search(r"منطقه|محله|شهرک", vn):
                continue
            seen.add(vn)
            villages.append(vn)
        result[city] = villages
    return result


def load_checkpoint() -> dict:
    if CHECKPOINT.exists():
        return json.loads(CHECKPOINT.read_text(encoding="utf-8"))
    return {"done_provinces": {}, "villages": []}


def save_checkpoint(state: dict) -> None:
    CHECKPOINT.write_text(
        json.dumps(state, ensure_ascii=False, indent=2), encoding="utf-8"
    )


def build_village_records(
    cleaned: list[dict],
    mapping_by_province: dict[str, dict[str, list[str]]],
) -> list[dict]:
    """mapping_by_province: province_name -> {city_name: [villages]}"""
    out: list[dict] = []
    vid = 1
    city_lookup = {
        (int(c["province_id"]), norm_name(str(c["name"]))): c for c in cleaned
    }
    for c in cleaned:
        # already built below via mapping
        pass

    # rebuild from mapping using city ids
    for c in cleaned:
        pid = int(c["province_id"])
        cname = norm_name(str(c["name"]))
        # find villages from any province map entry that matches city
        villages: list[str] = []
        for _pname, mapping in mapping_by_province.items():
            if cname in mapping:
                villages = mapping[cname]
                break
            for k, vs in mapping.items():
                if norm_name(k) == cname:
                    villages = vs
                    break
            if villages:
                break
        for vn in villages:
            out.append(
                {
                    "id": vid,
                    "province_id": pid,
                    "city_id": int(c["id"]),
                    "city_name": cname,
                    "name": vn,
                    "slug": vn,
                }
            )
            vid += 1
    return out


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--cities-only", action="store_true")
    parser.add_argument("--reset-checkpoint", action="store_true")
    args = parser.parse_args()

    provinces_path = IRAN / "provinces.json"
    cities_path = IRAN / "cities.json"
    backup_path = IRAN / "cities.raw_backup.json"
    villages_path = IRAN / "villages.json"
    report_path = IRAN / "_build_report.json"

    provinces = json.loads(provinces_path.read_text(encoding="utf-8"))
    # همیشه از بک‌آپ خام بخوان اگر هست
    raw_source = backup_path if backup_path.exists() else cities_path
    raw_cities = json.loads(raw_source.read_text(encoding="utf-8"))

    if not backup_path.exists():
        backup_path.write_text(
            json.dumps(raw_cities, ensure_ascii=False, indent=2), encoding="utf-8"
        )
        print(f"Backup -> {backup_path}", flush=True)

    cleaned, stats = clean_cities(raw_cities)
    cities_path.write_text(
        json.dumps(cleaned, ensure_ascii=False, indent=2), encoding="utf-8"
    )
    print(
        f"Cities cleaned: {stats['raw']} -> {stats['cleaned']} "
        f"(removed district rows~{stats['removed_district_rows']})",
        flush=True,
    )
    print(f"Wrote {cities_path}", flush=True)

    if args.cities_only:
        return 0

    if args.reset_checkpoint and CHECKPOINT.exists():
        CHECKPOINT.unlink()

    state = load_checkpoint()
    done: dict = state.get("done_provinces") or {}
    # done[province_id_str] = {city: [villages]}

    prov_by_id = {int(p["id"]): p for p in provinces}
    cities_by_province: dict[int, list[dict]] = {}
    for c in cleaned:
        cities_by_province.setdefault(int(c["province_id"]), []).append(c)

    chunk_size = 6
    for pid in sorted(cities_by_province.keys()):
        pid_key = str(pid)
        prov = prov_by_id.get(pid)
        if not prov:
            continue
        pname = str(prov["name"])
        if pid_key in done and done[pid_key].get("_complete"):
            print(f"skip {pname} (checkpoint)", flush=True)
            continue

        city_names = [norm_name(str(c["name"])) for c in cities_by_province[pid]]
        mapping: dict[str, list[str]] = dict(done.get(pid_key, {}).get("cities") or {})
        pending = [n for n in city_names if n not in mapping]
        print(
            f"-> {pname}: {len(city_names)} cities, pending={len(pending)}",
            flush=True,
        )

        for i in range(0, len(pending), chunk_size):
            chunk = pending[i : i + chunk_size]
            try:
                part = ask_villages_chunk(pname, chunk)
                for name in chunk:
                    mapping[name] = part.get(name) or part.get(norm_name(name)) or []
                    # approximate match
                    if not mapping[name]:
                        for k, vs in part.items():
                            if norm_name(k) == name:
                                mapping[name] = vs
                                break
                print(
                    f"  chunk {i}-{i + len(chunk)} ok "
                    f"(villages={sum(len(v) for v in mapping.values())})",
                    flush=True,
                )
            except Exception as e:  # noqa: BLE001
                print(f"  WARN chunk {i}: {e}", flush=True)
                for name in chunk:
                    mapping.setdefault(name, [])
            done[pid_key] = {"cities": mapping, "_complete": False, "province": pname}
            state["done_provinces"] = done
            save_checkpoint(state)
            time.sleep(0.6)

        done[pid_key] = {"cities": mapping, "_complete": True, "province": pname}
        state["done_provinces"] = done
        save_checkpoint(state)
        with_v = sum(1 for v in mapping.values() if v)
        print(f"  done {pname}: cities_with_villages={with_v}", flush=True)

    # flatten villages
    mapping_by_province = {
        (info.get("province") or k): (info.get("cities") or {})
        for k, info in done.items()
    }
    # better: map by province_id via city list
    all_villages: list[dict] = []
    vid = 1
    for pid, city_list in cities_by_province.items():
        info = done.get(str(pid)) or {}
        mapping = info.get("cities") or {}
        for c in city_list:
            cname = norm_name(str(c["name"]))
            villages = mapping.get(cname) or []
            if not villages:
                for k, vs in mapping.items():
                    if norm_name(k) == cname:
                        villages = vs
                        break
            for vn in villages:
                all_villages.append(
                    {
                        "id": vid,
                        "province_id": pid,
                        "city_id": int(c["id"]),
                        "city_name": cname,
                        "name": vn,
                        "slug": vn,
                    }
                )
                vid += 1

    villages_path.write_text(
        json.dumps(all_villages, ensure_ascii=False, indent=2), encoding="utf-8"
    )
    report = {
        "cities": stats,
        "villages_total": len(all_villages),
        "provinces_done": len([1 for v in done.values() if v.get("_complete")]),
    }
    report_path.write_text(
        json.dumps(report, ensure_ascii=False, indent=2), encoding="utf-8"
    )
    print(f"Wrote {villages_path} ({len(all_villages)})", flush=True)
    print(f"Report -> {report_path}", flush=True)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
