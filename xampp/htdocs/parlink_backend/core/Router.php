<?php

declare(strict_types=1);

namespace Parlink\Core;

use Closure;

final class Router
{
    /** @var array<string, array<string, Closure>> */
    private array $routes = [];

    public function post(string $path, Closure $handler): void
    {
        $this->register('POST', $path, $handler);
    }

    public function get(string $path, Closure $handler): void
    {
        $this->register('GET', $path, $handler);
    }

    public function delete(string $path, Closure $handler): void
    {
        $this->register('DELETE', $path, $handler);
    }

    public function put(string $path, Closure $handler): void
    {
        $this->register('PUT', $path, $handler);
    }

    public function patch(string $path, Closure $handler): void
    {
        $this->register('PATCH', $path, $handler);
    }

    public function dispatch(string $method, string $uri): void
    {
        $method = strtoupper($method);
        $path = $this->normalize(parse_url($uri, PHP_URL_PATH) ?: '/');
        $handler = $this->routes[$method][$path] ?? null;
        if ($handler instanceof Closure) {
            $handler();
            return;
        }

        foreach ($this->routes[$method] ?? [] as $pattern => $routeHandler) {
            $params = $this->matchPattern($pattern, $path);
            if ($params !== null) {
                $routeHandler($params);
                return;
            }
        }

        Response::error('NOT_FOUND', 'Route not found.', 404);
    }

    private function register(string $method, string $path, Closure $handler): void
    {
        $this->routes[$method][$this->normalize($path)] = $handler;
    }

    private function matchPattern(string $pattern, string $path): ?array
    {
        if (!str_contains($pattern, '{')) {
            return null;
        }
        $regex = preg_replace('#\{([a-zA-Z_][a-zA-Z0-9_]*)\}#', '(?P<$1>[^/]+)', $pattern);
        if (!is_string($regex) || preg_match('#^' . $regex . '$#', $path, $matches) !== 1) {
            return null;
        }
        return array_filter($matches, 'is_string', ARRAY_FILTER_USE_KEY);
    }

    private function normalize(string $path): string
    {
        $path = '/' . trim($path, '/');
        return $path === '/' ? '/' : rtrim($path, '/');
    }
}
