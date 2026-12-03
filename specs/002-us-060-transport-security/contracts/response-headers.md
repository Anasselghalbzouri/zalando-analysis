# Response header contract

| Surface | Expected behavior |
|---|---|
| Production-like HTTPS responses | `Strict-Transport-Security: max-age=31536000; includeSubDomains`, including representative errors. |
| Local HTTP | HSTS absent in both Vite and static modes. Vite continues to serve the development SPA. |
| Static HTML over HTTP or HTTPS | CSP uses same-origin defaults, scripts and styles, permits images from the approved sources, and sets `frame-ancestors 'none'`. Apply the browser restrictions from authentication design §7. |
| Session-bound API routes and documented auth responses | `Cache-Control` contains `no-store`. Include matched route errors. |
| Availability reads under either catalogue access mode | `Cache-Control` contains `no-store`. |
| Built hashed assets in static mode | Successful responses contain `public`, `max-age=31536000` and `immutable`. A missing asset does not receive this cache policy. |
| Static SPA HTML and deep-link fallback | HTML remains revalidatable and carries the HTML browser policy. |

Response formats, status codes, and existing settings no-store behavior follow the [API contracts](../../../docs/architecture/api/api-contracts.md). The full browser policy comes from the [authentication design](../../../docs/architecture/authentication-design.md#7-transport-and-browser-hardening-set-at-nginx).
