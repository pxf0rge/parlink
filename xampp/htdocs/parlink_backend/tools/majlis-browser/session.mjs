import fs from 'node:fs';
import path from 'node:path';
import readline from 'node:readline';
import puppeteer from 'puppeteer-core';

const chromePath = process.env.CHROME_PATH;
const profileDir = process.env.LAWS_BROWSER_PROFILE;
const headed = process.env.LAWS_BROWSER_HEADED !== '0';

if (!chromePath || !fs.existsSync(chromePath)) {
  process.stderr.write('BROWSER_NOT_FOUND\n');
  process.exit(1);
}

fs.mkdirSync(profileDir || path.join(process.env.TEMP || '/tmp', 'parlink_majlis_chrome'), { recursive: true });

const browser = await puppeteer.launch({
  executablePath: chromePath,
  headless: headed ? false : 'new',
  userDataDir: profileDir,
  defaultViewport: { width: 1366, height: 900 },
  args: [
    '--disable-popup-blocking',
    '--lang=fa-IR',
    '--no-first-run',
    '--no-default-browser-check',
    '--disable-http2',
    '--disable-quic',
    ...(headed ? [] : ['--no-sandbox', '--disable-setuid-sandbox', '--disable-dev-shm-usage', '--disable-gpu']),
  ],
  ignoreHTTPSErrors: true,
});

const page = await browser.newPage();
await page.setExtraHTTPHeaders({
  'Accept-Language': 'fa-IR,fa;q=0.9,en;q=0.8',
});
await page.setUserAgent(
  'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/122.0.0.0 Safari/537.36',
);

async function fetchHtml(url) {
  let lastError = null;
  for (let attempt = 1; attempt <= 3; attempt++) {
    try {
      await page.goto(url, { waitUntil: 'domcontentloaded', timeout: 60000 });
      return await waitForRealPage();
    } catch (error) {
      lastError = error;
      const message = error instanceof Error ? error.message : String(error);
      const retryable =
        message.includes('Execution context was destroyed') ||
        message.includes('navigation') ||
        message.includes('ERR_CONNECTION_CLOSED') ||
        message.includes('ERR_CONNECTION_RESET') ||
        message.includes('ERR_NETWORK') ||
        message.includes('Timeout');
      if (!retryable || attempt === 3) {
        throw error;
      }
      await delay(4000 * attempt);
    }
  }
  throw lastError ?? new Error('BROWSER_FETCH_FAILED');
}

async function waitForRealPage() {
  const deadline = Date.now() + 30000;
  while (Date.now() < deadline) {
    try {
      const html = await page.content();
      if (!isChallenge(html)) {
        await delay(400);
        return await page.content();
      }
      await Promise.race([
        page.waitForNavigation({ waitUntil: 'domcontentloaded', timeout: 5000 }).catch(() => null),
        delay(800),
      ]);
    } catch (error) {
      const message = error instanceof Error ? error.message : String(error);
      if (!message.includes('Execution context was destroyed') && !message.includes('navigation')) {
        throw error;
      }
      await delay(800);
    }
  }
  const html = await page.content();
  if (isChallenge(html)) {
    throw new Error('SOURCE_BLOCKED');
  }
  return html;
}

function isChallenge(html) {
  return html.includes('__arcsjs') || html.includes('Transferring to the website');
}

function delay(ms) {
  return new Promise((resolve) => setTimeout(resolve, ms));
}

function writeFrame(status, payload) {
  const body = Buffer.isBuffer(payload) ? payload : Buffer.from(String(payload), 'utf8');
  process.stdout.write(`${status} ${body.length}\n`);
  process.stdout.write(body);
}

async function fetchBinary(url) {
  let lastError = null;
  for (let attempt = 1; attempt <= 3; attempt++) {
    try {
      // Prefer in-page fetch so Cloudflare cookies from the HTML session apply.
      try {
        const viaFetch = await page.evaluate(async (imageUrl) => {
          const res = await fetch(imageUrl, {
            credentials: 'include',
            cache: 'no-store',
          });
          if (!res.ok) {
            return { ok: false, error: `HTTP_${res.status}` };
          }
          const ct = (res.headers.get('content-type') || '').toLowerCase();
          const bytes = new Uint8Array(await res.arrayBuffer());
          let binary = '';
          const step = 0x8000;
          for (let i = 0; i < bytes.length; i += step) {
            binary += String.fromCharCode(...bytes.subarray(i, i + step));
          }
          return { ok: true, ct, b64: btoa(binary) };
        }, url);

        if (viaFetch?.ok) {
          const buf = Buffer.from(viaFetch.b64, 'base64');
          assertImageBuffer(buf, viaFetch.ct || '');
          return buf;
        }
        if (viaFetch?.error) {
          throw new Error(viaFetch.error);
        }
      } catch (evaluateError) {
        const message =
          evaluateError instanceof Error ? evaluateError.message : String(evaluateError);
        // Fall through to navigation when evaluate/fetch is blocked.
        if (!message.startsWith('HTTP_') && message !== 'NOT_IMAGE' && message !== 'IMAGE_TOO_SMALL') {
          // keep going to goto fallback
        } else if (message === 'NOT_IMAGE' || message === 'IMAGE_TOO_SMALL') {
          throw evaluateError;
        }
      }

      const response = await page.goto(url, { waitUntil: 'load', timeout: 60000 });
      if (!response) {
        throw new Error('NO_RESPONSE');
      }
      await delay(400);
      const bytes = await response.bytes();
      const buf = Buffer.from(bytes);
      const contentType = String(response.headers()['content-type'] || '').toLowerCase();
      assertImageBuffer(buf, contentType);
      return buf;
    } catch (error) {
      lastError = error;
      const message = error instanceof Error ? error.message : String(error);
      const retryable =
        message === 'NOT_IMAGE' ||
        message.includes('Timeout') ||
        message.includes('ERR_CONNECTION') ||
        message.includes('navigation') ||
        message.startsWith('HTTP_');
      if (!retryable || attempt === 3) {
        throw error;
      }
      await delay(2000 * attempt);
    }
  }
  throw lastError ?? new Error('BROWSER_FETCH_FAILED');
}

function assertImageBuffer(buf, contentType) {
  const head = buf.subarray(0, 32).toString('utf8');
  if (
    contentType.includes('text/html') ||
    head.includes('<!DOCTYPE') ||
    head.includes('<html') ||
    head.includes('__arcsjs') ||
    head.includes('Transferring to the website')
  ) {
    throw new Error('NOT_IMAGE');
  }
  if (buf.length < 512) {
    throw new Error('IMAGE_TOO_SMALL');
  }
  // JPEG / PNG / GIF / WEBP magic
  const isJpeg = buf[0] === 0xff && buf[1] === 0xd8;
  const isPng = buf[0] === 0x89 && buf[1] === 0x50;
  const isGif = buf[0] === 0x47 && buf[1] === 0x49;
  const isWebp = buf[0] === 0x52 && buf[1] === 0x49 && buf[8] === 0x57;
  if (!isJpeg && !isPng && !isGif && !isWebp) {
    throw new Error('NOT_IMAGE');
  }
}

const rl = readline.createInterface({ input: process.stdin, crlfDelay: Infinity });
for await (const line of rl) {
  const raw = line.trim();
  if (raw === 'QUIT') {
    break;
  }
  if (raw === '') {
    continue;
  }
  const isBinary = raw.startsWith('BIN ');
  const url = isBinary ? raw.slice(4).trim() : raw;
  try {
    if (isBinary) {
      const body = await fetchBinary(url);
      writeFrame('OKB', body);
    } else {
      const html = await fetchHtml(url);
      writeFrame('OK', html);
    }
  } catch (error) {
    writeFrame('ERR', error instanceof Error ? error.message : String(error));
  }
}

await browser.close();
process.exit(0);
