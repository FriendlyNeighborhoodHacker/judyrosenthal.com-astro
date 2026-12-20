<?php
// GitHub push webhook: verifies the signature and starts the deploy script in
// the background. It replies 202 at once; the result is in the deploy log.
//
// Served at https://judyrosenthal.com/gitwebhook.php. GitHub -> repo ->
// Settings -> Webhooks: payload URL above, content type application/json,
// Secret = webhook_secret, "Just the push event".
//
// Secrets and server paths live in config.local.php next to this file in the
// web root. It is git-ignored; scripts/deploy.sh installs it from the secrets
// directory on every deploy (the copy there is the master; edit that one).
//
// Deliberately standalone: no session, no database, no other includes, so a
// broken deploy can still be re-triggered by a push.
declare(strict_types=1);

$configFile = __DIR__ . '/config.local.php';

if (!is_readable($configFile)) {
    http_response_code(500);
    echo "Server misconfigured\n";
    error_log('gitwebhook: missing config.local.php (copy config.local.php.example)');
    exit;
}

$config = require $configFile;

$secret = is_array($config) ? (string)($config['webhook_secret'] ?? '') : '';
if ($secret === '' || $secret === 'change-me') {
    http_response_code(500);
    echo "Server misconfigured\n";
    error_log('gitwebhook: webhook_secret is not set in config.local.php');
    exit;
}

$deployScript = (string)($config['deploy_script'] ?? '');
$logFile = (string)($config['log_file'] ?? '');
$branch = (string)($config['branch'] ?? 'main');

if ($deployScript === '' || $logFile === '' || !is_file($deployScript)) {
    http_response_code(500);
    echo "Server misconfigured\n";
    error_log("gitwebhook: deploy_script ($deployScript) is missing or log_file is unset in config.local.php");
    exit;
}

function logMessage(string $logFile, string $message): void
{
    @file_put_contents($logFile, '[' . date('Y-m-d H:i:s') . '] ' . $message . "\n", FILE_APPEND | LOCK_EX);
}

$payload = (string)file_get_contents('php://input');
$signature = (string)($_SERVER['HTTP_X_HUB_SIGNATURE_256'] ?? '');
$event = (string)($_SERVER['HTTP_X_GITHUB_EVENT'] ?? '');

if ($payload === '' || $signature === '') {
    http_response_code(400);
    echo "Missing payload or signature\n";
    logMessage($logFile, 'Missing payload or signature');
    exit;
}

$expected = 'sha256=' . hash_hmac('sha256', $payload, $secret);

if (!hash_equals($expected, $signature)) {
    http_response_code(403);
    echo "Invalid signature\n";
    logMessage($logFile, 'Invalid signature from ' . ($_SERVER['REMOTE_ADDR'] ?? 'unknown'));
    exit;
}

if ($event !== 'push') {
    http_response_code(200);
    echo "Ignored $event event\n";
    exit;
}

$data = json_decode($payload, true);
$ref = is_array($data) ? (string)($data['ref'] ?? '') : '';
if ($ref !== '' && $ref !== 'refs/heads/' . $branch) {
    http_response_code(200);
    echo "Ignored push to $ref\n";
    logMessage($logFile, "Ignored push to $ref");
    exit;
}

// Start the deploy in the background and answer straight away. GitHub waits
// only 10 seconds for a reply and this build takes longer (minutes when the
// photos have to be processed again), so waiting for the deploy would make a
// successful one show as a failed delivery. The deploy's output and its final
// line ("Deploy successful" / "Deploy failed") go to the log file; that file,
// not GitHub's delivery page, says how it ended.
$after = is_array($data) ? substr((string)($data['after'] ?? ''), 0, 8) : '';
$pusher = is_array($data) ? (string)($data['pusher']['name'] ?? '?') : '?';
logMessage($logFile, "Deploy started ($after pushed by $pusher)");
$stamp = 'date "+[%Y-%m-%d %H:%M:%S]"';
$job = '( /bin/bash ' . escapeshellarg($deployScript) . '; rc=$?; '
     . 'if [ "$rc" -eq 0 ]; then echo "$(' . $stamp . ') Deploy successful"; '
     . 'else echo "$(' . $stamp . ') Deploy failed (exit $rc)"; fi ) >> ' . escapeshellarg($logFile) . ' 2>&1';
// setsid detaches the job from this PHP process, so it keeps running after
// the reply has been sent and the worker has moved on.
$detach = is_executable('/usr/bin/setsid') ? 'nohup /usr/bin/setsid ' : 'nohup ';
exec($detach . '/bin/bash -c ' . escapeshellarg($job) . ' > /dev/null 2>&1 < /dev/null &');

http_response_code(202);
echo "Deploy started; see the deploy log on the server for the result\n";
