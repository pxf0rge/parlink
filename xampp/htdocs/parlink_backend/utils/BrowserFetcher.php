<?php

declare(strict_types=1);

namespace Parlink\Utils;

use RuntimeException;

final class BrowserFetcher
{
    /** @var resource|null */
    private $process = null;

    /** @var array{0:?resource,1:?resource,2:?resource} */
    private array $pipes = [null, null, null];

    public function __construct(private readonly array $config)
    {
        $this->start();
    }

    public function get(string $url): string
    {
        $payload = $this->request($url);
        if (str_contains($payload, '__arcsjs') || str_contains($payload, 'Transferring to the website')) {
            throw new RuntimeException('SOURCE_BLOCKED');
        }
        return $payload;
    }

    /** Fetch a binary asset (image) through the browser session. */
    public function getBinary(string $url): string
    {
        return $this->request('BIN ' . $url, allowBinary: true);
    }

    private function request(string $command, bool $allowBinary = false): string
    {
        $this->assertRunning();
        fwrite($this->pipes[0], $command . "\n");
        fflush($this->pipes[0]);

        $header = fgets($this->pipes[1]);
        if ($header === false) {
            $stderr = stream_get_contents($this->pipes[2]) ?: '';
            throw new RuntimeException(trim($stderr) !== '' ? trim($stderr) : 'BROWSER_ENDED');
        }

        if (preg_match('/^(OK|OKB|ERR) (\d+)\s*$/', trim($header), $matches) !== 1) {
            throw new RuntimeException('BROWSER_BAD_RESPONSE');
        }

        $length = (int) $matches[2];
        $payload = $length > 0 ? $this->readExact($length) : '';
        if ($matches[1] === 'ERR') {
            throw new RuntimeException($payload !== '' ? $payload : 'BROWSER_FETCH_FAILED');
        }
        if ($matches[1] === 'OKB' && !$allowBinary) {
            throw new RuntimeException('BROWSER_UNEXPECTED_BINARY');
        }
        return $payload;
    }

    public function close(): void
    {
        if (is_resource($this->pipes[0])) {
            fwrite($this->pipes[0], "QUIT\n");
            fclose($this->pipes[0]);
        }
        foreach ([1, 2] as $i) {
            if (is_resource($this->pipes[$i])) {
                fclose($this->pipes[$i]);
            }
        }
        if (is_resource($this->process)) {
            $status = proc_get_status($this->process);
            if (($status['running'] ?? false) === true) {
                proc_terminate($this->process);
            }
            proc_close($this->process);
        }
        $this->process = null;
        $this->pipes = [null, null, null];
    }

    public function __destruct()
    {
        $this->close();
    }

    private function start(): void
    {
        $script = dirname(__DIR__) . DIRECTORY_SEPARATOR . 'tools' . DIRECTORY_SEPARATOR . 'majlis-browser' . DIRECTORY_SEPARATOR . 'session.mjs';
        $nodeModules = dirname($script) . DIRECTORY_SEPARATOR . 'node_modules' . DIRECTORY_SEPARATOR . 'puppeteer-core';
        if (!is_file($script) || !is_dir($nodeModules)) {
            throw new RuntimeException('BROWSER_HELPER_MISSING');
        }

        $chrome = $this->chromePath();
        $profile = sys_get_temp_dir() . DIRECTORY_SEPARATOR . 'parlink_majlis_browser';
        if (!is_dir($profile) && !mkdir($profile, 0777, true) && !is_dir($profile)) {
            throw new RuntimeException('BROWSER_PROFILE_FAILED');
        }

        $headed = (($this->config['laws']['browser_headed'] ?? (PHP_OS_FAMILY === 'Windows')) === true) ? '1' : '0';
        if (PHP_OS_FAMILY !== 'Windows' && empty(getenv('DISPLAY'))) {
            $headed = '0';
        }
        $env = [];
        foreach (array_merge($_SERVER, $_ENV) as $key => $value) {
            if (is_string($key) && is_string($value)) {
                $env[$key] = $value;
            }
        }
        $env['CHROME_PATH'] = $chrome;
        $env['LAWS_BROWSER_PROFILE'] = $profile;
        $env['LAWS_BROWSER_HEADED'] = $headed;

        $this->process = proc_open(
            [$this->nodePath(), $script],
            [
                0 => ['pipe', 'r'],
                1 => ['pipe', 'w'],
                2 => ['pipe', 'w'],
            ],
            $this->pipes,
            dirname($script),
            $env,
            ['bypass_shell' => true]
        );

        if (!is_resource($this->process)) {
            throw new RuntimeException('BROWSER_START_FAILED');
        }

        stream_set_blocking($this->pipes[1], true);
        stream_set_blocking($this->pipes[2], false);
    }

    private function nodePath(): string
    {
        if (PHP_OS_FAMILY !== 'Windows') {
            $candidates = [
                '/usr/bin/node',
                '/usr/local/bin/node',
            ];
            foreach ($candidates as $path) {
                if (is_file($path)) {
                    return $path;
                }
            }
            $fromPath = trim((string) shell_exec('command -v node 2>/dev/null'));
            $first = explode("\n", str_replace("\r", '', $fromPath))[0] ?? '';
            if ($first !== '' && is_file($first)) {
                return $first;
            }
            throw new RuntimeException('NODE_NOT_FOUND');
        }

        $candidates = [
            'C:\\Program Files\\nodejs\\node.exe',
            'C:\\Program Files (x86)\\nodejs\\node.exe',
        ];
        foreach ($candidates as $path) {
            if (is_file($path)) {
                return $path;
            }
        }
        $fromPath = trim((string) shell_exec('where node 2>nul'));
        $first = explode("\n", str_replace("\r", '', $fromPath))[0] ?? '';
        if ($first !== '' && is_file($first)) {
            return $first;
        }
        throw new RuntimeException('NODE_NOT_FOUND');
    }

    private function chromePath(): string
    {
        if (PHP_OS_FAMILY !== 'Windows') {
            $candidates = [
                '/usr/bin/chromium-browser',
                '/usr/bin/chromium',
                '/snap/bin/chromium',
                '/usr/bin/google-chrome',
                '/usr/bin/google-chrome-stable',
            ];
            foreach ($candidates as $path) {
                if (is_file($path)) {
                    return $path;
                }
            }
            $fromPath = trim((string) shell_exec('command -v chromium-browser chromium google-chrome 2>/dev/null'));
            $first = explode("\n", str_replace("\r", '', $fromPath))[0] ?? '';
            if ($first !== '' && is_file($first)) {
                return $first;
            }
            throw new RuntimeException('BROWSER_NOT_FOUND');
        }

        $candidates = [
            'C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe',
            'C:\\Program Files\\Microsoft\\Edge\\Application\\msedge.exe',
            'C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe',
        ];
        foreach ($candidates as $path) {
            if (is_file($path)) {
                return $path;
            }
        }
        throw new RuntimeException('BROWSER_NOT_FOUND');
    }

    private function readExact(int $length): string
    {
        $buffer = '';
        while (strlen($buffer) < $length) {
            $chunk = fread($this->pipes[1], $length - strlen($buffer));
            if ($chunk === false || $chunk === '') {
                throw new RuntimeException('BROWSER_READ_FAILED');
            }
            $buffer .= $chunk;
        }
        return $buffer;
    }

    private function assertRunning(): void
    {
        if (!is_resource($this->process) || !is_resource($this->pipes[0]) || !is_resource($this->pipes[1])) {
            throw new RuntimeException('BROWSER_NOT_RUNNING');
        }
        $status = proc_get_status($this->process);
        if (($status['running'] ?? false) !== true) {
            $stderr = is_resource($this->pipes[2]) ? (stream_get_contents($this->pipes[2]) ?: '') : '';
            throw new RuntimeException(trim($stderr) !== '' ? trim($stderr) : 'BROWSER_EXITED');
        }
    }
}
