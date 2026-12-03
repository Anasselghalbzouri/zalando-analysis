<?php

namespace App\Support\Http\Middleware;

use Closure;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\Response;

class PreventResponseCaching
{
    public const AVAILABILITY_GROUP = 'cache.no-store';

    public function handle(Request $request, Closure $next): Response
    {
        $response = $next($request);
        $middleware = $request->route()?->gatherMiddleware() ?? [];

        if (in_array('access.session', $middleware, true)
            || in_array(self::AVAILABILITY_GROUP, $middleware, true)
            || $request->is('api/v1/auth', 'api/v1/auth/*')) {
            $response->headers->set('Cache-Control', 'no-store');
        }

        return $response;
    }
}
