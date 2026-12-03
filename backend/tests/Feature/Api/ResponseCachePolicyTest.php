<?php

namespace Tests\Feature\Api;

use Illuminate\Support\Facades\Route;
use Illuminate\Testing\TestResponse;
use PHPUnit\Framework\Attributes\DataProvider;
use Tests\TestCase;

class ResponseCachePolicyTest extends TestCase
{
    protected function setUp(): void
    {
        parent::setUp();

        $response = fn () => response()->json(['data' => []])->setPublic()->setMaxAge(60);
        Route::middleware(['api', 'access.session'])->match(['GET', 'POST'], 'api/v1/_test/session', $response);
        Route::middleware(['api', 'access.session', 'auth'])->get('api/v1/_test/guard', $response);
        Route::middleware(['api', 'access.guest'])->get('api/v1/auth/_test', $response);
        Route::middleware(['api', 'access.catalog', 'cache.no-store'])->get('api/v1/_test/catalog-availability', $response);
        Route::middleware(['api', 'access.public', 'cache.no-store'])->get('api/v1/_test/public-availability', $response);
        Route::middleware(['api', 'access.catalog'])->get('api/v1/_test/catalog', $response);
        Route::middleware(['api', 'access.public'])->get('api/v1/authors', $response);
    }

    public static function protectedPaths(): array
    {
        return [
            'session' => ['/api/v1/_test/session'],
            'auth' => ['/api/v1/auth/_test'],
            'catalog availability' => ['/api/v1/_test/catalog-availability'],
            'public availability' => ['/api/v1/_test/public-availability'],
            'settings' => ['/api/v1/storefront/settings'],
        ];
    }

    #[DataProvider('protectedPaths')]
    public function test_protected_responses_are_not_stored(string $path): void
    {
        $this->assertNoStore($this->getJson($path)->assertOk()->assertJsonStructure(['data']));
    }

    public function test_unrelated_routes_keep_their_cache_policy(): void
    {
        foreach (['/api/v1/_test/catalog', '/api/v1/authors'] as $path) {
            $response = $this->getJson($path)->assertOk();
            $this->assertTrue($response->baseResponse->headers->hasCacheControlDirective('public'));
            $this->assertSame('60', (string) $response->baseResponse->headers->getCacheControlDirective('max-age'));
        }
    }

    public function test_early_json_error_is_not_stored(): void
    {
        $response = $this->call('POST', '/api/v1/_test/session', [], [], [], [
            'CONTENT_TYPE' => 'application/json',
            'HTTP_ACCEPT' => 'application/json',
        ], '{');
        $this->assertNoStore($response->assertStatus(400)
            ->assertHeader('Content-Type', 'application/problem+json')
            ->assertJsonPath('code', 'bad_request'));
    }

    public function test_guard_error_is_not_stored(): void
    {
        $this->assertNoStore($this->getJson('/api/v1/_test/guard')->assertUnauthorized()
            ->assertHeader('Content-Type', 'application/problem+json')
            ->assertJsonPath('code', 'unauthenticated'));
    }

    private function assertNoStore(TestResponse $response): void
    {
        $headers = $response->baseResponse->headers;
        $this->assertTrue($headers->hasCacheControlDirective('no-store'));
        $this->assertFalse($headers->hasCacheControlDirective('public'));
        $this->assertFalse($headers->hasCacheControlDirective('max-age'));
    }
}
