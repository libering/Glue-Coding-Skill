# Integration & Resilience Patterns / 集成与韧性模式

When writing glue code, always assume the external system will fail, timeout, return garbage data, or limit your traffic.
编写胶水代码时，始终假设外部系统会失败、超时、返回垃圾数据或限制您的流量。

---

## 1. Retry with Exponential Backoff & Jitter (带指数退避与随机抖动的重试)
Never fail on the first transient error. Never retry without a delay. Add randomized jitter to prevent Thundering Herd (惊群效应).
永远不要在第一次遇到瞬时错误时就彻底失败。永远不要无延迟地重试。加入随机抖动 (Jitter) 以防止并发重试风暴。

### TypeScript (using custom Jittered Retry)
```typescript
// Custom exponential backoff with full jitter
export async function retryWithJitter<T>(
  fn: () => Promise<T>,
  retries = 3,
  baseDelayMs = 1000,
  maxDelayMs = 10000
): Promise<T> {
  try {
    return await fn();
  } catch (error) {
    if (retries <= 0) throw error;
    
    // Full Jitter Formula: Sleep = Random(0, Min(MaxDelay, BaseDelay * 2^Attempt))
    const attempt = 3 - retries;
    const maxJitter = Math.min(maxDelayMs, baseDelayMs * Math.pow(2, attempt));
    const jitteredDelay = Math.random() * maxJitter;
    
    console.warn(`Attempt failed. Retrying in ${Math.round(jitteredDelay)}ms...`);
    await new Promise(resolve => setTimeout(resolve, jitteredDelay));
    return retryWithJitter(fn, retries - 1, baseDelayMs, maxDelayMs);
  }
}
```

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
When an upstream service is down, fail fast and return a fallback rather than hanging the system.

### TypeScript (Simple Timeout & Fallback)
```typescript
async function withTimeout<T>(promise: Promise<T>, ms: number): Promise<T> {
  const timeout = new Promise<never>((_, reject) =>
    setTimeout(() => reject(new Error('Timeout exceeded')), ms)
  );
  return Promise.race([promise, timeout]);
}

export async function secureFacade(userId: string) {
  try {
    // Fail fast after 5 seconds
    const data = await withTimeout(adaptAndFetchUser(userId), 5000);
    return { success: true, data };
  } catch (error) {
    console.error('Facade integration failed, using fallback:', error);
    // Graceful degradation (优雅降级)
    return { success: false, data: { status: 'cached_or_default' } };
  }
}
```
