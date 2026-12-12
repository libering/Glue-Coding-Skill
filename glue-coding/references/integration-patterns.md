# Integration & Resilience Patterns / 集成与韧性模式

When writing glue code, always assume the external system will fail, timeout, return garbage data, or limit your traffic.
编写胶水代码时，始终假设外部系统会失败、超时、返回垃圾数据或限制您的流量。

---

## Contents

1. Retry with Exponential Backoff & Jitter
2. API Adapter with Validation & Trace Propagation
3. Distributed Rate Limiting (Redis Sliding Window)
4. Circuit Breaker / Facade Fallback

---

## 1. Retry with Exponential Backoff & Jitter (带指数退避与随机抖动的重试)
For safe reads or idempotent operations, never fail on the first transient error, never retry without a delay, and add randomized jitter to prevent Thundering Herd (惊群效应).
对安全读或幂等操作，永远不要在第一次遇到瞬时错误时就彻底失败，永远不要无延迟地重试，加入随机抖动 (Jitter) 以防止并发重试风暴。

### TypeScript (using `p-retry`)
```typescript
import pRetry, { AbortError } from "p-retry";

// Only retry provably safe (idempotent) reads or requests carrying an Idempotency-Key.
export async function fetchExternalData(url = "https://api.example.com/data"): Promise<unknown> {
  return pRetry(
    async () => {
      const response = await fetch(url, { signal: AbortSignal.timeout(5000) });
      if (response.status >= 400 && response.status < 500 && response.status !== 408 && response.status !== 429) {
        throw new AbortError(`Non-retryable client error: HTTP ${response.status}`);
      }
      if (!response.ok) {
        throw new Error(`Upstream unavailable: HTTP ${response.status}`);
      }
      return response.json();
    },
    {
      retries: 3,
      minTimeout: 1000,
      maxTimeout: 10000,
      factor: 2,
      randomize: true,
      onFailedAttempt: (error) => {
        console.warn(`Attempt ${error.attemptNumber} failed. ${error.retriesLeft} retries left.`);
      },
    }
  );
}
```

> Rule: never hand-roll retry/jitter loops when a maintained library exists, and never retry indeterminate timeouts or `5xx` on non-idempotent writes (`POST`/mutations without an `Idempotency-Key`).

### Python (using `tenacity`)
```python
import requests
from tenacity import retry, retry_if_exception, stop_after_attempt, wait_random_exponential

def _is_retryable(exc: BaseException) -> bool:
    if isinstance(exc, requests.HTTPError) and exc.response is not None:
        return exc.response.status_code in (408, 429) or exc.response.status_code >= 500
    return isinstance(exc, requests.RequestException)

# wait_random_exponential implements Full Jitter automatically; only retry safe reads/idempotent ops
@retry(
    stop=stop_after_attempt(3),
    wait=wait_random_exponential(multiplier=1, max=10),
    retry=retry_if_exception(_is_retryable),
)
def fetch_external_data():
    response = requests.get('https://api.example.com/data', timeout=5.0)
    response.raise_for_status()
    return response.json()
```

---

## 2. API Adapter with Validation & Trace Propagation (帶驗證與分散式追蹤的 API 適配器)
Bridge incompatible APIs using runtime schema validation and propagate W3C Trace Context headers for OpenTelemetry.

### TypeScript (Zod + OpenTelemetry + native `fetch`)
```typescript
import { z } from 'zod';
import { propagation, context } from '@opentelemetry/api';

const UpstreamSchema = z.object({
  user_id: z.number(),
  email_address: z.string().email()
});

const InternalSchema = z.object({
  id: z.string(),
  email: z.string()
});

export type InternalUser = z.infer<typeof InternalSchema>;

export class AdapterValidationError extends Error {
  readonly code = 'VALIDATION_FAILED';
}

export class AdapterHttpError extends Error {
  readonly statusCode: number;
  constructor(statusCode: number) {
    super(`Fetch failed: HTTP ${statusCode}`);
    this.statusCode = statusCode;
  }
}

export async function adaptAndFetchUser(userId: string, signal?: AbortSignal): Promise<InternalUser> {
  const headers: Record<string, string> = { 'Content-Type': 'application/json' };

  // Inject OpenTelemetry Trace Context (w3c traceparent) into outgoing headers
  propagation.inject(context.active(), headers);

  const timeoutSignal = AbortSignal.timeout(5000);
  const combinedSignal = signal ? AbortSignal.any([signal, timeoutSignal]) : timeoutSignal;

  // Use Node 18+ built-in fetch (avoid ESM-only node-fetch in CJS projects)
  const response = await fetch(`https://api.upstream.com/users/${encodeURIComponent(userId)}`, {
    headers,
    signal: combinedSignal,
  });
  if (!response.ok) throw new AdapterHttpError(response.status);

  const rawData: unknown = await response.json();
  const upstream = UpstreamSchema.safeParse(rawData);
  if (!upstream.success) throw new AdapterValidationError('Upstream user schema mismatch');

  return InternalSchema.parse({
    id: upstream.data.user_id.toString(),
    email: upstream.data.email_address
  });
}
```

### Python (Pydantic + OpenTelemetry)
```python
import requests
from urllib.parse import quote
from pydantic import BaseModel, EmailStr
from opentelemetry import propagate

class UpstreamResponse(BaseModel):
    user_id: int
    email_address: EmailStr

class InternalUser(BaseModel):
    id: str
    email: str

def fetch_and_adapt_user(user_id: str) -> InternalUser:
    headers = {'Content-Type': 'application/json'}
    
    # Inject OpenTelemetry Trace Context (w3c traceparent)
    propagate.inject(headers)
    
    response = requests.get(f"https://api.upstream.com/users/{quote(user_id, safe='')}", headers=headers, timeout=5.0)
    response.raise_for_status()
    
    # Validate Zero-Trust Input
    upstream = UpstreamResponse(**response.json())
    
    return InternalUser(
        id=str(upstream.user_id),
        email=upstream.email_address
    )
```

---

## 3. Distributed Rate Limiting (Redis Sliding Window) (分散式限流 - Redis 滑動窗口)
Prevent hitting downstream API rate limits (HTTP 429) across a stateless cluster by enforcing limits before making external requests.

> Prefer a maintained library first (e.g. `rate-limiter-flexible` for TS/JS, `limits` for Python) — the hand-rolled pattern below is only for stacks with no maintained limiter available, and must go through the Deviation Protocol in `SKILL.md`.

### TypeScript (Injected Redis Client — No Module-Level `createClient()`)
```typescript
import crypto from 'node:crypto';
import type { RedisClientType } from 'redis';

export async function checkRateLimit(
  redis: Pick<RedisClientType, 'multi'>,
  key: string,
  limit: number,
  windowSeconds: number
): Promise<boolean> {
  const now = Date.now();
  const clearBefore = now - windowSeconds * 1000;

  const multi = redis.multi();
  multi.zRemRangeByScore(key, 0, clearBefore);
  multi.zCard(key);
  multi.zAdd(key, { score: now, value: `${now}-${crypto.randomUUID()}` });
  multi.expire(key, windowSeconds);

  const results = await multi.exec();
  if (!results) throw new Error('Redis rate limit transaction failed');
  const requestCount = Number(results[1]);
  return requestCount < limit;
}
```

### Python (Injected Redis Client — No Module-Level Connection)
```python
import time
import uuid
import redis

def check_rate_limit(redis_client: redis.Redis, key: str, limit: int, window_seconds: int) -> bool:
    now_ms = int(time.time() * 1000)
    clear_before = now_ms - (window_seconds * 1000)

    pipe = redis_client.pipeline()
    pipe.zremrangebyscore(key, 0, clear_before)
    pipe.zcard(key)
    pipe.zadd(key, {f"{now_ms}-{uuid.uuid4()}": now_ms})
    pipe.expire(key, window_seconds)

    results = pipe.execute()
    request_count = int(results[1])
    return request_count < limit
```

> Trade-off note: the pipeline fallback records each attempt before checking `limit`; if rejected requests must not consume window slots, use a maintained limiter (`rate-limiter-flexible` / `limits`) or an atomic Redis Lua script.

---

## 4. Circuit Breaker / Facade Fallback (断路器与网关降级)
When an upstream service is down, fail fast rather than hanging the system. Use industry-standard libraries like `opossum` (TypeScript) and `pybreaker` (Python).

> **Fail-Closed vs. Stale-Tagged Degradation**: Authoritative boundaries (auth, billing, KYC, user master state) MUST fail closed with a typed error when the circuit is open. Only non-critical reads with a real stale cache may degrade, and MUST explicitly tag `{ degraded: true, source: 'stale-cache', data }` — never return synthetic placeholder defaults (`fallback-cached@example.com`, `1970-01-01`) disguised as `success: true`.

### TypeScript (using `opossum`)
```typescript
import CircuitBreaker from 'opossum';
import {
  adaptAndFetchUser,
  AdapterHttpError,
  AdapterValidationError,
  type InternalUser,
} from './user-adapter';

export class UpstreamUnavailableError extends Error {
  readonly code = 'UPSTREAM_UNAVAILABLE';
}

export function createUserFacade(fetcher = adaptAndFetchUser) {
  const breaker = new CircuitBreaker(fetcher, {
    timeout: 6000, // Strictly > inner 5000ms fetch timeout to avoid inner/outer timeout races
    errorThresholdPercentage: 50,
    resetTimeout: 10000,
    // Exclude caller aborts, validation failures, and non-408/429 4xx from tripping the breaker
    errorFilter: (err: unknown) =>
      err instanceof AdapterValidationError ||
      (err instanceof AdapterHttpError &&
        err.statusCode >= 400 &&
        err.statusCode < 500 &&
        err.statusCode !== 408 &&
        err.statusCode !== 429) ||
      (err instanceof Error && err.name === 'AbortError'),
  });

  return {
    async fetchUser(userId: string, signal?: AbortSignal): Promise<InternalUser> {
      try {
        return await breaker.fire(userId, signal);
      } catch (error) {
        if (CircuitBreaker.isOurError(error)) {
          throw new UpstreamUnavailableError('User service circuit breaker is open', { cause: error });
        }
        throw error;
      }
    },
    close(): void {
      breaker.shutdown();
    },
  };
}
```

### Python (using `pybreaker`)
```python
from urllib.parse import quote
import pybreaker
import requests
from pydantic import BaseModel

class UpstreamUnavailableError(RuntimeError):
    pass

class AdapterClientError(RuntimeError):
    pass

class GraphQLUser(BaseModel):
    id: str
    email: str
    created_at: str

def create_user_facade(fail_max: int = 5, reset_timeout: int = 30):
    breaker = pybreaker.CircuitBreaker(
        fail_max=fail_max,
        reset_timeout=reset_timeout,
        exclude=[AdapterClientError],
    )

    @breaker
    def fetch_upstream_user_raw(user_id: str) -> dict:
        response = requests.get(f"https://api.upstream.com/users/{quote(user_id, safe='')}", timeout=5.0)
        if 400 <= response.status_code < 500 and response.status_code not in (408, 429):
            raise AdapterClientError(f"Non-tripping HTTP {response.status_code}")
        response.raise_for_status()
        return response.json()

    def secure_facade(user_id: str) -> GraphQLUser:
        try:
            raw_data = fetch_upstream_user_raw(user_id)
            return GraphQLUser(
                id=str(raw_data["user_id"]),
                email=raw_data["email_address"],
                created_at=raw_data["created_at"],
            )
        except pybreaker.CircuitBreakerError as exc:
            raise UpstreamUnavailableError("Upstream circuit breaker is OPEN") from exc

    return secure_facade
```
