<?php
// Isolated staging router: serves Admin static files and routes /parlink_backend to backend index.php.
$path = parse_url($_SERVER['REQUEST_URI'] ?? '/', PHP_URL_PATH) ?: '/';
if (str_starts_with($path, '/parlink_backend')) {
    require __DIR__ . '/xampp/htdocs/parlink_backend/index.php';
    return true;
}
return false;
