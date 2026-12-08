#!/usr/bin/env python3
"""
Parlink laws rewriter — multi-worker Bynara daemon.

Workers partition by: id % WORKERS == WORKER_ID  (no overlap).
Shared colored log: logs/rewriter.log
"""

from __future__ import annotations

import argparse
import fcntl
import html
import json
import os
import random
import re
import signal
import sys
import time
import urllib.error
import urllib.request
from datetime import datetime, timezone
from pathlib import Path
from typing import Any, TextIO

try:
    import pymysql
    import pymysql.cursors
except ImportError:  # pragma: no cover
    print("Install pymysql: pip3 install pymysql", file=sys.stderr)
    raise

BASE_DIR = Path(os.environ.get("REWRITER_DIR", Path(__file__).resolve().parent))
LOG_DIR = Path(os.environ.get("REWRITER_LOG_DIR", BASE_DIR / "logs"))
SECRETS_PATH = Path(os.environ.get("REWRITER_SECRETS", BASE_DIR / "secrets.env"))
SHARED_LOG = Path(os.environ.get("REWRITER_SHARED_LOG", LOG_DIR / "rewriter.log"))

API_URL = os.environ.get(
    "BYNARA_API_URL", "https://router.bynara.id/v1/chat/completions"
)
MODEL = os.environ.get("BYNARA_MODEL", "agnes-3-flash")
PHP_CONFIG = os.environ.get(
    "PARLINK_PHP_CONFIG",
    "/var/www/parlinkapp/parlink_backend/config/config.local.php",
)

MAX_INPUT_CHARS = int(os.environ.get("REWRITER_MAX_INPUT_CHARS", "28000"))
REQUEST_TIMEOUT = int(os.environ.get("REWRITER_TIMEOUT", "180"))
IDLE_SLEEP_SEC = int(os.environ.get("REWRITER_IDLE_SLEEP", "3600"))
BETWEEN_LAWS_SEC = float(os.environ.get("REWRITER_DELAY_SEC", "1.2"))
RATE_LIMIT_BASE_SEC = int(os.environ.get("REWRITER_RATE_BASE_SEC", "120"))
RATE_LIMIT_MAX_SEC = int(os.environ.get("REWRITER_RATE_MAX_SEC", "3600"))

WORKER_ID = 0
WORKERS = 1
STOP = False

# ANSI
RESET = "\033[0m"
BOLD = "\033[1m"
DIM = "\033[2m"
WORKER_COLORS = [
    "\033[91m",  # W0 bright red
    "\033[92m",  # W1 bright green
    "\033[93m",  # W2 bright yellow
    "\033[94m",  # W3 bright blue
    "\033[95m",  # W4 bright magenta
    "\033[96m",  # W5 bright cyan
]
LEVEL_COLORS = {
    "OK": "\033[32m",
    "START": "\033[36m",
    "RUN": "\033[37m",
    "RATE": "\033[33m",
    "SKIP": "\033[35m",
    "FAIL": "\033[31m",
    "IDLE": "\033[90m",
    "INFO": "\033[37m",
    "STOP": "\033[90m",
}

SYSTEM_PROMPT = """
تو ویراستار حقوقی سامانه «پارلینک» هستی. مخاطب تو شهروند عادی و حتی یک نوجوان ۱۲ ساله است.
باید از روی داده‌های خام یک قانون/تصویب‌نامه/آیین‌نامه، نسخهٔ کاملاً روان و قابل‌فهم بسازی.

خروجی را STRICT JSON و فقط با همین کلیدها برگردان (بدون متن قبل/بعد، بدون markdown code fence):
{
  "easy_title": "نام روان قانون یا تصویب‌نامه؛ کوتاه، روشن، بدون شماره ابلاغ و جزئیات اداری",
  "easy_body": "متن کامل روان‌شده",
  "summary": "۲ تا ۴ جمله خلاصه هدف قانون",
  "approval_date_jalali": "YYYY/MM/DD یا null",
  "announcement_date_jalali": "YYYY/MM/DD یا null",
  "source_quality": "ok | thin | garbage"
}

قواعد سخت:
1) دقت حقوقی: معنا، تعهد، ممنوعیت، استثنا و اعداد را تحریف یا حذف نکن. اگر متن خام ناقص است، همان را ساده کن و در صورت نیاز در ابتدای easy_body با یک جمله کوتاه بگو «متن منبع ناقص است».
2) زبان: فارسی ساده؛ جمله کوتاه؛ مثل توضیح به یک بچه ۱۲ ساله. اصطلاحات سنگین را با توضیح کوتاه داخل پرانتز بیاور.
3) ظاهر متن easy_body:
   - هرگز از # و * و ** و __ و ` و --- و بولت مارک‌داون استفاده نکن.
   - به‌جای تیتر مارک‌داون، از ایموجی خیلی کم و مرتبط استفاده کن، مثلاً:
     📜 عنوان بخش   ✅ نکته مهم   📅 تاریخ   ⚖️ مرجع تصویب   🔢 ماده
   - مواد و بندها را با خط جدید و شماره‌گذاری ساده بنویس (ماده ۱ — ...).
4) easy_title:
   - اگر عنوان خام فقط «قانون» یا «اصلاحیه» یا تکه‌پاره/بی‌معنا است، از روی خود متن یک عنوان درست و روان بساز.
   - اگر محتوا HTML خراب یا بی‌معنا است، source_quality را garbage بگذار و بهترین عنوان ممکن را حدس بزن؛ در easy_body صادقانه بگو متن قابل اتکا نیست.
5) تاریخ‌ها:
   - اگر تاریخ ذخیره‌شده با متن (مثلاً «۱۱ مرداد ۱۴۰۴») ناسازگار است، تاریخ درست را از متن استخراج کن.
   - فقط تقویم شمسی با فرمت YYYY/MM/DD (رقم انگلیسی). اگر مطمئن نیستی null بگذار؛ تاریخ جعلی نساز.
6) فقط JSON معتبر UTF-8 برگردان.
""".strip()


class RateLimited(Exception):
    def __init__(self, message: str, retry_after: int | None = None):
        super().__init__(message)
        self.retry_after = retry_after


_log_fp: TextIO | None = None


def state_path() -> Path:
    return BASE_DIR / f"state.w{WORKER_ID}.json"


def open_shared_log() -> None:
    global _log_fp
    LOG_DIR.mkdir(parents=True, exist_ok=True)
    _log_fp = open(SHARED_LOG, "a", encoding="utf-8", buffering=1)


def log(level: str, msg: str) -> None:
    """Thread/process-safe append to shared colored log + stdout."""
    ts = datetime.now().strftime("%H:%M:%S")
    wcol = WORKER_COLORS[WORKER_ID % len(WORKER_COLORS)]
    lcol = LEVEL_COLORS.get(level, "\033[37m")
    tag = f"W{WORKER_ID}"
    line_plain = f"{ts} {tag} {level:<5} {msg}"
    line_color = (
        f"{DIM}{ts}{RESET} "
        f"{BOLD}{wcol}{tag}{RESET} "
        f"{lcol}{level:<5}{RESET} "
        f"{msg}"
    )
    # stdout (systemd / journal)
    sys.stdout.write(line_color + "\n")
    sys.stdout.flush()
    # shared file
    if _log_fp is not None:
        try:
            fcntl.flock(_log_fp.fileno(), fcntl.LOCK_EX)
            _log_fp.write(line_color + "\n")
            _log_fp.flush()
        finally:
            try:
                fcntl.flock(_log_fp.fileno(), fcntl.LOCK_UN)
            except Exception:
                pass


def load_secrets() -> dict[str, str]:
    env: dict[str, str] = dict(os.environ)
    if SECRETS_PATH.is_file():
        for line in SECRETS_PATH.read_text(encoding="utf-8").splitlines():
            line = line.strip()
            if not line or line.startswith("#") or "=" not in line:
                continue
            k, v = line.split("=", 1)
            env[k.strip()] = v.strip().strip('"').strip("'")
    return env


def parse_php_database(path: str) -> dict[str, Any]:
    text = Path(path).read_text(encoding="utf-8", errors="replace")
    block_m = re.search(r"'database'\s*=>\s*\[(.*?)\]\s*,", text, flags=re.S)
    block = block_m.group(1) if block_m else text

    def grab(key: str, default: str = "") -> str:
        m = re.search(rf"'{key}'\s*=>\s*'([^']*)'", block)
        if m:
            return m.group(1)
        m = re.search(rf'"{key}"\s*=>\s*"([^"]*)"', block)
        return m.group(1) if m else default

    return {
        "host": grab("host", "127.0.0.1"),
        "port": int(grab("port", "3306") or "3306"),
        "name": grab("name") or grab("database"),
        "username": grab("username") or grab("user"),
        "password": grab("password") or grab("pass"),
    }


def load_state() -> dict[str, Any]:
    path = state_path()
    if path.is_file():
        try:
            return json.loads(path.read_text(encoding="utf-8"))
        except json.JSONDecodeError:
            pass
    # migrate from old single state.json for worker 0 only
    legacy = BASE_DIR / "state.json"
    if WORKER_ID == 0 and legacy.is_file():
        try:
            data = json.loads(legacy.read_text(encoding="utf-8"))
            # keep progress but only ids that belong to this shard will be fetched
            return data
        except json.JSONDecodeError:
            pass
    return {
        "last_id": 0,
        "processed": 0,
        "failed": 0,
        "garbage": 0,
        "worker": WORKER_ID,
        "workers": WORKERS,
        "started_at": datetime.now(timezone.utc).isoformat(),
    }


def save_state(state: dict[str, Any]) -> None:
    state["worker"] = WORKER_ID
    state["workers"] = WORKERS
    state["updated_at"] = datetime.now(timezone.utc).isoformat()
    path = state_path()
    tmp = path.with_suffix(".tmp")
    tmp.write_text(json.dumps(state, ensure_ascii=False, indent=2), encoding="utf-8")
    tmp.replace(path)


def strip_html(text: str) -> str:
    if not text:
        return ""
    text = re.sub(r"(?is)<(script|style)[^>]*>.*?</\1>", " ", text)
    text = re.sub(r"(?is)<!--.*?-->", " ", text)
    text = re.sub(r"(?i)<br\s*/?>", "\n", text)
    text = re.sub(r"(?i)</p>", "\n", text)
    text = re.sub(r"(?i)</div>", "\n", text)
    text = re.sub(r"(?i)</tr>", "\n", text)
    text = re.sub(r"(?s)<[^>]+>", " ", text)
    text = html.unescape(text)
    text = text.replace("\xa0", " ")
    text = re.sub(r"[ \t]+\n", "\n", text)
    text = re.sub(r"\n{3,}", "\n\n", text)
    text = re.sub(r"[ \t]{2,}", " ", text)
    return text.strip()


def looks_like_html(text: str) -> bool:
    if not text:
        return False
    return bool(
        re.search(r"(?i)<(html|body|div|span|table|p|br|script|!doctype)\b", text)
    )


def jalali_ok(value: str | None) -> bool:
    if not value:
        return False
    return (
        re.fullmatch(
            r"(1[2-4]\d{2})/(0[1-9]|1[0-2])/(0[1-9]|[12]\d|3[01])",
            value.strip(),
        )
        is not None
    )


def db_connect(cfg: dict[str, Any]):
    return pymysql.connect(
        host=cfg["host"],
        port=int(cfg["port"]),
        user=cfg["username"],
        password=cfg["password"],
        database=cfg["name"],
        charset="utf8mb4",
        cursorclass=pymysql.cursors.DictCursor,
        autocommit=False,
        connect_timeout=30,
        read_timeout=120,
        write_timeout=120,
    )


def fetch_next_law(conn, after_id: int) -> dict[str, Any] | None:
    """Next law for this shard only: id % WORKERS == WORKER_ID."""
    with conn.cursor() as cur:
        cur.execute(
            """
            SELECT id, source_id, title, title_raw, subject,
                   approval_date_jalali, approval_date_gregorian,
                   announcement_date_jalali, announcement_number, gazette_number,
                   approving_authority, status, summary,
                   body_text, body_text_raw,
                   text_rewritten_at, source_url, print_url,
                   scraped_at, created_at, updated_at
            FROM laws
            WHERE id > %s
              AND MOD(id, %s) = %s
            ORDER BY id ASC
            LIMIT 1
            """,
            (after_id, WORKERS, WORKER_ID),
        )
        return cur.fetchone()


def build_user_message(law: dict[str, Any]) -> tuple[str, str, str, bool]:
    official_title = (law.get("title_raw") or law.get("title") or "").strip()
    raw = (law.get("body_text_raw") or "").strip()
    if not raw:
        raw = (law.get("body_text") or "").strip()
    htmlish = looks_like_html(raw)
    cleaned = strip_html(raw) if htmlish else raw
    truncated = False
    if len(cleaned) > MAX_INPUT_CHARS:
        cleaned = (
            cleaned[:MAX_INPUT_CHARS]
            + "\n\n[متن به‌خاطر طول زیاد کوتاه شده؛ همان بخش موجود را روان کن.]"
        )
        truncated = True

    meta = {
        "id": law.get("id"),
        "source_id": law.get("source_id"),
        "title": law.get("title"),
        "title_raw": law.get("title_raw"),
        "subject": law.get("subject"),
        "approval_date_jalali": law.get("approval_date_jalali"),
        "approval_date_gregorian": str(law.get("approval_date_gregorian") or ""),
        "announcement_date_jalali": law.get("announcement_date_jalali"),
        "announcement_number": law.get("announcement_number"),
        "gazette_number": law.get("gazette_number"),
        "approving_authority": law.get("approving_authority"),
        "status": law.get("status"),
        "summary_existing": law.get("summary"),
        "source_url": law.get("source_url"),
        "print_url": law.get("print_url"),
        "scraped_at": str(law.get("scraped_at") or ""),
        "created_at": str(law.get("created_at") or ""),
        "had_html": htmlish,
        "truncated_input": truncated,
    }
    user = (
        "این همهٔ داده‌های موجود این رکورد قانون در دیتابیس پارلینک است.\n"
        "متادیتا (JSON):\n"
        f"{json.dumps(meta, ensure_ascii=False, indent=2)}\n\n"
        f"عنوان رسمی پیشنهادی برای ورودی: {official_title}\n\n"
        "متن خام قانون (پس از پاکسازی HTML در صورت نیاز):\n"
        f"{cleaned}"
    )
    return official_title, raw, user, htmlish


def save_rewrite(
    conn,
    law_id: int,
    payload: dict[str, Any],
    *,
    official_title: str,
    raw_body: str,
) -> None:
    title = (payload.get("easy_title") or "").strip() or "قانون بدون عنوان روشن"
    if len(title) > 500:
        title = title[:497] + "…"

    body = (payload.get("easy_body") or "").strip()
    body = re.sub(r"(?m)^\s*#{1,6}\s*", "", body)
    body = body.replace("**", "").replace("__", "").replace("`", "")

    summary = (payload.get("summary") or "").strip()
    if len(summary) > 800:
        summary = summary[:797] + "…"

    approval = payload.get("approval_date_jalali")
    announcement = payload.get("announcement_date_jalali")
    approval = approval.strip() if isinstance(approval, str) else None
    announcement = announcement.strip() if isinstance(announcement, str) else None
    if approval and not jalali_ok(approval):
        approval = None
    if announcement and not jalali_ok(announcement):
        announcement = None

    fields: dict[str, Any] = {
        "title": title,
        "summary": summary or None,
        "body_text": body,
        "text_rewritten_at": datetime.now().strftime("%Y-%m-%d %H:%M:%S"),
    }
    if approval:
        fields["approval_date_jalali"] = approval
    if announcement:
        fields["announcement_date_jalali"] = announcement

    sets = [f"{k} = %s" for k in fields]
    args: list[Any] = list(fields.values())
    sets.append("title_raw = COALESCE(title_raw, %s)")
    args.append(official_title or title)
    sets.append("body_text_raw = COALESCE(body_text_raw, %s)")
    args.append(raw_body or None)
    args.append(law_id)

    with conn.cursor() as cur:
        cur.execute(f"UPDATE laws SET {', '.join(sets)} WHERE id = %s", args)
    conn.commit()


def extract_json(text: str) -> dict[str, Any]:
    text = text.strip()
    if text.startswith("```"):
        text = re.sub(r"^```(?:json)?\s*", "", text)
        text = re.sub(r"\s*```$", "", text)
    try:
        return json.loads(text)
    except json.JSONDecodeError:
        m = re.search(r"\{.*\}", text, flags=re.S)
        if not m:
            raise
        return json.loads(m.group(0))


def bynara_chat(api_key: str, messages: list[dict[str, str]]) -> str:
    body = json.dumps(
        {
            "model": MODEL,
            "messages": messages,
            "temperature": 0.2,
            "response_format": {"type": "json_object"},
        },
        ensure_ascii=False,
    ).encode("utf-8")
    req = urllib.request.Request(
        API_URL,
        data=body,
        method="POST",
        headers={
            "Authorization": f"Bearer {api_key}",
            "Content-Type": "application/json",
        },
    )
    try:
        with urllib.request.urlopen(req, timeout=REQUEST_TIMEOUT) as resp:
            data = json.loads(resp.read().decode("utf-8"))
    except urllib.error.HTTPError as e:
        err_body = e.read().decode("utf-8", "replace")
        retry_after = None
        ra = e.headers.get("Retry-After") if e.headers else None
        if ra and str(ra).isdigit():
            retry_after = int(ra)
        low = err_body.lower()
        if e.code in (429, 402, 503) or any(
            x in low
            for x in (
                "rate",
                "quota",
                "insufficient",
                "limit",
                "credit",
                "capacity",
                "overloaded",
                "too many",
            )
        ):
            raise RateLimited(f"HTTP {e.code}", retry_after) from e
        raise RuntimeError(f"HTTP {e.code}: {err_body[:200]}") from e
    except urllib.error.URLError as e:
        raise RuntimeError(f"net:{e.reason}") from e

    try:
        content = data["choices"][0]["message"]["content"]
    except (KeyError, IndexError, TypeError) as e:
        raise RuntimeError("bad_response") from e
    if isinstance(content, list):
        content = "".join(
            part.get("text", "") if isinstance(part, dict) else str(part)
            for part in content
        )
    return str(content).strip()


def handle_signal(signum, _frame):  # noqa: ANN001
    global STOP
    log("STOP", f"signal={signum}")
    STOP = True


def sleep_interruptible(seconds: float) -> None:
    end = time.time() + max(0.0, seconds)
    while not STOP and time.time() < end:
        time.sleep(min(1.0, end - time.time()))


def main() -> int:
    global WORKER_ID, WORKERS, MODEL

    parser = argparse.ArgumentParser()
    parser.add_argument("--worker", type=int, default=int(os.environ.get("WORKER_ID", "0")))
    parser.add_argument("--workers", type=int, default=int(os.environ.get("WORKERS", "1")))
    args = parser.parse_args()

    WORKER_ID = max(0, args.worker)
    WORKERS = max(1, args.workers)
    if WORKER_ID >= WORKERS:
        print(f"worker id {WORKER_ID} must be < workers {WORKERS}", file=sys.stderr)
        return 1

    open_shared_log()
    signal.signal(signal.SIGINT, handle_signal)
    signal.signal(signal.SIGTERM, handle_signal)

    env = load_secrets()
    api_key = env.get("BYNARA_API_KEY") or env.get("API_KEY")
    if not api_key:
        log("FAIL", "missing BYNARA_API_KEY")
        return 1
    if env.get("BYNARA_MODEL"):
        MODEL = env["BYNARA_MODEL"]

    db_cfg = parse_php_database(PHP_CONFIG)
    if not db_cfg.get("name") or not db_cfg.get("username"):
        log("FAIL", "bad_db_config")
        return 1

    state = load_state()
    # If migrating from single worker, reset last_id for non-zero workers;
    # worker 0 may keep progress. For clean 6-way split from current progress,
    # each worker starts from max(last_id from legacy, 0) so already-done low ids
    # are skipped only when id <= last_id AND in shard.
    log(
        "START",
        f"model={MODEL} shard={WORKER_ID}/{WORKERS} last_id={state.get('last_id')} done={state.get('processed')}",
    )

    rate_sleep = RATE_LIMIT_BASE_SEC

    while not STOP:
        conn = None
        try:
            conn = db_connect(db_cfg)
        except Exception as e:
            log("FAIL", f"db_connect err={type(e).__name__}")
            sleep_interruptible(30)
            continue

        try:
            law = fetch_next_law(conn, int(state.get("last_id") or 0))
            if law is None:
                log("IDLE", f"queue_empty sleep={IDLE_SLEEP_SEC}s")
                if os.environ.get("REWRITER_LOOP_ALL") == "1":
                    state["last_id"] = 0
                    save_state(state)
                    log("INFO", "loop_reset last_id=0")
                sleep_interruptible(IDLE_SLEEP_SEC)
                continue

            law_id = int(law["id"])
            source_id = law.get("source_id")
            official_title, raw_body, user_msg, htmlish = build_user_message(law)
            log(
                "RUN",
                f"id={law_id} src={source_id} html={int(htmlish)} chars={len(raw_body or '')}",
            )

            retries = 0
            t0 = time.time()
            while not STOP:
                try:
                    content = bynara_chat(
                        api_key,
                        [
                            {"role": "system", "content": SYSTEM_PROMPT},
                            {"role": "user", "content": user_msg},
                        ],
                    )
                    payload = extract_json(content)
                    save_rewrite(
                        conn,
                        law_id,
                        payload,
                        official_title=official_title,
                        raw_body=raw_body,
                    )
                    elapsed = time.time() - t0
                    quality = str(payload.get("source_quality") or "?")
                    state["last_id"] = law_id
                    state["processed"] = int(state.get("processed") or 0) + 1
                    if quality.lower() == "garbage":
                        state["garbage"] = int(state.get("garbage") or 0) + 1
                    state["last_error"] = None
                    save_state(state)
                    rate_sleep = RATE_LIMIT_BASE_SEC
                    log(
                        "OK",
                        f"id={law_id} q={quality} {elapsed:.1f}s total={state['processed']}",
                    )
                    break
                except RateLimited as e:
                    wait = e.retry_after or rate_sleep
                    wait = min(max(int(wait), 30), RATE_LIMIT_MAX_SEC)
                    wait += random.randint(0, 15)
                    log("RATE", f"id={law_id} sleep={wait}s")
                    try:
                        conn.close()
                    except Exception:
                        pass
                    sleep_interruptible(wait)
                    rate_sleep = min(rate_sleep * 2, RATE_LIMIT_MAX_SEC)
                    conn = db_connect(db_cfg)
                    continue
                except Exception as e:
                    retries += 1
                    state["failed"] = int(state.get("failed") or 0) + 1
                    err = str(e).replace("\n", " ")[:120]
                    state["last_error"] = f"id={law_id}:{err}"
                    save_state(state)
                    log("FAIL", f"id={law_id} try={retries} err={err}")
                    if retries >= 5:
                        state["last_id"] = law_id
                        save_state(state)
                        log("SKIP", f"id={law_id} after={retries}")
                        break
                    sleep_interruptible(5)

            sleep_interruptible(BETWEEN_LAWS_SEC)
        finally:
            if conn is not None:
                try:
                    conn.close()
                except Exception:
                    pass

    log("STOP", "exit")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
