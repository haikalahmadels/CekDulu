<?php

use App\Exceptions\ApiException;
use Illuminate\Auth\Access\AuthorizationException;
use Illuminate\Auth\AuthenticationException;
use Illuminate\Database\Eloquent\ModelNotFoundException;
use Illuminate\Foundation\Application;
use Illuminate\Foundation\Configuration\Exceptions;
use Illuminate\Foundation\Configuration\Middleware;
use Illuminate\Http\Exceptions\ThrottleRequestsException;
use Illuminate\Http\Request;
use Illuminate\Validation\ValidationException;
use Symfony\Component\HttpKernel\Exception\HttpExceptionInterface;
use Symfony\Component\HttpKernel\Exception\NotFoundHttpException;

return Application::configure(basePath: dirname(__DIR__))
    ->withRouting(
        web: __DIR__.'/../routes/web.php',
        api: __DIR__.'/../routes/api.php',
        commands: __DIR__.'/../routes/console.php',
        health: '/up',
    )
    ->withMiddleware(function (Middleware $middleware): void {
        // Web pages need a login only in the admin panel; API guests get a JSON 401 instead.
        $middleware->redirectGuestsTo(fn (Request $request) => $request->is('api/*') ? null : '/admin/login');
    })
    ->withExceptions(function (Exceptions $exceptions): void {
        // One error shape for the API (API.md §3.2), Indonesian messages, no internals.
        $error = fn (int $status, string $code, string $message, array $details = []) => response()->json(
            ['error' => array_filter(['code' => $code, 'message' => $message, 'details' => $details ?: null])],
            $status,
        );

        // Business refusals are expected answers, not errors worth logging.
        $exceptions->dontReport(ApiException::class);

        $exceptions->render(function (Throwable $e, Request $request) use ($error) {
            if (! $request->is('api/*')) {
                return null;
            }

            return match (true) {
                $e instanceof ApiException => $error($e->status, $e->errorCode, $e->getMessage(), $e->details),
                $e instanceof ValidationException => $error(422, 'VALIDATION_FAILED', 'Data yang dikirim belum valid.', ['fields' => $e->errors()]),
                $e instanceof AuthenticationException => $error(401, 'UNAUTHENTICATED', 'Silakan masuk terlebih dahulu.'),
                $e instanceof AuthorizationException => $error(403, 'FORBIDDEN', 'Anda tidak berhak melakukan ini.'),
                $e instanceof ModelNotFoundException, $e instanceof NotFoundHttpException => $error(404, 'NOT_FOUND', 'Data tidak ditemukan.'),
                $e instanceof ThrottleRequestsException => $error(
                    429, 'RATE_LIMITED', 'Terlalu banyak permintaan. Coba lagi sebentar lagi.',
                    ['retry_after' => (int) ($e->getHeaders()['Retry-After'] ?? 60)],
                )->withHeaders($e->getHeaders()),
                $e instanceof HttpExceptionInterface => $error($e->getStatusCode(), 'BAD_REQUEST', 'Permintaan tidak dapat diproses.'),
                default => $error(500, 'INTERNAL_ERROR', 'Terjadi kesalahan di server. Coba lagi nanti.'),
            };
        });
    })->create();
