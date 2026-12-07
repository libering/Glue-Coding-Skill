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
Never fail on the first transient error. Never retry without a delay. Add randomized jitter to prevent Thundering Herd (惊群效应).
永远不要在第一次遇到瞬时错误时就彻底失败。永远不要无延迟地重试。加入随机抖动 (Jitter) 以防止并发重试风暴。

### TypeScript (using `p-retry`)
```typescript
import pRetry from "p-retry";

// p-retry spaces attempts with randomized exponential backoff (jitter built in)
export async function fetchExternalData(): Promise<unknown> {
  return pRetry(
    async () => {
      const response = await fetch("https://api.example.com/data");
      if (response.status >= 500 || response.status === 429) {
        throw new Error(`Upstream unavailable: HTTP ${response.status}`);
      }
      return response.json();
    },
    {
      retries: 3,
      minTimeout: 1000,
      maxTimeout: 10000,
      factor: 2,
      onFailedAttempt: (error) => {
        console.warn(
          `Attempt ${error.attemptNumber} failed. ${error.retriesLeft} retries left.`
        );
      },
    }
  );
}
```

> Rule: never hand-roll retry/jitter loops when a maintained library exists — the skill's own MUST NOT applies to these examples too.

### Python (using `tenacity`)
```python
import requests
from tenacity import retry, stop_after_attempt, wait_random_exponential

# wait_random_exponential implements Full Jitter automatically
@retry(stop=stop_after_attempt(3), wait=wait_random_exponential(multiplier=1, max=10))
def fetch_external_data():
    response = requests.get('https://api.example.com/data')
    response.raise_for_status()
    return response.json()
```

---

## 2. API Adapter with Validation & Trace Propagation (帶驗證與分散式追蹤的 API 適配器)
Bridge incompatible APIs using runtime schema validation and propagate W3C Trace Context headers for OpenTelemetry.

### TypeScript (Zod + OpenTelemetry)
```typescript
import { z } from 'zod';
import fetch from 'node-fetch';
import { propagation, context } from '@opentelemetry/api';

const UpstreamSchema = z.object({
  user_id: z.number(),
  email_address: z.string().email()
});

const InternalSchema = z.object({
  id: z.string(),
  email: z.string()
});

export async function adaptAndFetchUser(userId: string): Promise<z.infer<typeof InternalSchema>> {
  const headers: Record<string, string> = {
    'Content-Type': 'application/json'
  };
  
  // Inject OpenTelemetry Trace Context (w3c traceparent) into outgoing headers
  propagation.inject(context.active(), headers);
  
  const response = await fetch(`https://api.upstream.com/users/${userId}`, { headers });
  if (!response.ok) throw new Error(`Fetch failed: ${response.statusText}`);
  
  const rawData = await response.json();
  
  // Validate Zero-Trust Input
  const upstream = UpstreamSchema.parse(rawData);
  
  // Map and revalidate internal safety output
  return InternalSchema.parse({
    id: upstream.user_id.toString(),
    email: upstream.email_address
  });
}
```

### Python (Pydantic + OpenTelemetry)
```python
import requests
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
    
    response = requests.get(f"https://api.upstream.com/users/{user_id}", headers=headers)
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

### TypeScript (Redis-based Rate Limiter)
```typescript
import { createClient } from 'redis';

const redis = createClient();

export async function checkRateLimit(key: string, limit: number, windowSeconds: number): Promise<boolean> {
  const now = Date.now(); // Milliseconds
  const clearBefore = now - (windowSeconds * 1000);
  
  const multi = redis.multi();
  // Remove expired requests
  multi.zRemRangeByScore(key, 0, clearBefore);
  // Count requests in current window
  multi.zCard(key);
  // Add current request
  multi.zAdd(key, { score: now, value: `${now}-${Math.random()}` });
  // Set TTL for cleanup
  multi.expire(key, windowSeconds);
  
  const results = await multi.exec();
  const requestCount = results[1] as number;
  
  // If count is within limit, allow request
  return requestCount < limit;
}
```

### Python (Redis-based Rate Limiter)
```python
import time
import random
import redis

redis_client = redis.Redis(host='localhost', port=6379, db=0)

def check_rate_limit(key: str, limit: int, window_seconds: int) -> bool:
    now_ms = int(time.time() * 1000)
    clear_before = now_ms - (window_seconds * 1000)
    
    pipe = redis_client.pipeline()
    # Remove expired timestamps
    pipe.zremrangebyscore(key, 0, clear_before)
    # Count remaining timestamps
    pipe.zcard(key)
    # Add current timestamp with random member to avoid collisions
    pipe.zadd(key, {f"{now_ms}-{random.random()}": now_ms})
    # Set expiration
    pipe.expire(key, window_seconds)
    
    results = pipe.execute()
    request_count = results[1]
    
    return request_count < limit
```

---

## 4. Circuit Breaker / Facade Fallback (断路器与网关降级)
When an upstream service is down, fail fast and return a fallback rather than hanging the system. Use industry-standard libraries like `opossum` (TypeScript) and `pybreaker` (Python).

### TypeScript (using `opossum`)
```typescript
import CircuitBreaker from 'opossum';
import { adaptAndFetchUser, GraphQLUser } from './rest-to-graphql-adapter';

// Circuit Breaker configuration
const options = {
  timeout: 5000,               // Connect/read timeout: fail fast after 5s
  errorThresholdPercentage: 50, // Open circuit if 50% of requests fail
  resetTimeout: 10000          // Try to close circuit after 10s (half-open state)
};

// Instantiate breaker wrapping the integration function
const breaker = new CircuitBreaker(adaptAndFetchUser, options);

// Define fallback behavior for when circuit is OPEN or execution fails
breaker.fallback((userId: string) => {
  console.warn(`[Circuit Breaker] Fallback triggered for user ${userId}. Returning cached/default data.`);
  return {
    id: userId,
    email: 'fallback-cached@example.com',
    createdAt: '1970-01-01'
  };
});

// Expose safe facade for consumers
export async function secureFacade(userId: string): Promise<{ success: boolean; data: GraphQLUser }> {
  try {
    const data = await breaker.fire(userId);
    return { success: true, data };
  } catch (error) {
    // If the circuit is open or fallback failed, handle gracefully
    console.error(`[Facade] Integration failed completely for user ${userId}:`, error);
    throw error;
  }
}
```

### Python (using `pybreaker`)
```python
import pybreaker
import requests
from pydantic import BaseModel

# Initialize Circuit Breaker
# Opens after 5 consecutive failures, and enters half-open state after 30 seconds
api_breaker = pybreaker.CircuitBreaker(fail_max=5, reset_timeout=30)

class GraphQLUser(BaseModel):
    id: str
    email: str
    createdAt: str

# Wrap external call function with breaker decorator
@api_breaker
def fetch_upstream_user_raw(user_id: str) -> dict:
    response = requests.get(f"https://api.upstream.com/users/{user_id}", timeout=5.0)
    response.raise_for_status()
    return response.json()

# Secure Facade with fallback
def secure_facade(user_id: str) -> GraphQLUser:
    try:
        raw_data = fetch_upstream_user_raw(user_id)
        return GraphQLUser(
            id=str(raw_data["user_id"]),
            email=raw_data["email_address"],
            createdAt=raw_data["created_at"]
        )
    except pybreaker.CircuitBreakerError:
        print(f"[Circuit Breaker] Circuit is OPEN for user {user_id}. Returning fallback.")
        return GraphQLUser(
            id=user_id,
            email="fallback-cached@example.com",
            createdAt="1970-01-01"
        )
    except Exception as e:
        print(f"[Facade] Unexpected error: {e}")
        raise e
```
