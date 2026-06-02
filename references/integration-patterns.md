# Integration & Resilience Patterns / 集成与韧性模式

When writing glue code, always assume the external system will fail, timeout, or return garbage data.
编写胶水代码时，始终假设外部系统会失败、超时或返回垃圾数据。

---

## 1. Retry with Exponential Backoff (带指数退避的重试)
Never fail on the first transient error. Never retry without a delay.
永远不要在第一次遇到瞬时错误时就彻底失败。永远不要无延迟地重试。

### TypeScript (using `p-retry`)
```typescript
import pRetry from 'p-retry';
import fetch from 'node-fetch';

async function fetchExternalData() {
  const response = await fetch('https://api.example.com/data');
  if (!response.ok) {
    throw new Error(`External API failed: ${response.statusText}`);
  }
  return response.json();
}

// Wrapper for glue layer
export async function getResilientData() {
  return pRetry(fetchExternalData, {
    retries: 3,
    minTimeout: 1000,
    maxTimeout: 10000,
    onFailedAttempt: error => {
      console.warn(`Attempt ${error.attemptNumber} failed. ${error.retriesLeft} retries left.`);
    }
  });
}
```

### Python (using `tenacity`)
```python
import requests
from tenacity import retry, stop_after_attempt, wait_exponential

@retry(stop=stop_after_attempt(3), wait=wait_exponential(multiplier=1, min=1, max=10))
def fetch_external_data():
    response = requests.get('https://api.example.com/data')
    response.raise_for_status()
    return response.json()
```

---

## 2. API Adapter with Validation (带验证的 API 适配器)
Bridge incompatible APIs using schema validation.
使用 Schema 验证桥接不兼容的 API。

### TypeScript (Zod)
```typescript
import { z } from 'zod';

const UpstreamSchema = z.object({
  user_id: z.number(),
  email_address: z.string().email()
});

const InternalSchema = z.object({
  id: z.string(),
  email: z.string()
});

export function adaptUser(rawData: unknown) {
  // 1. Validate Zero-Trust Input
  const upstream = UpstreamSchema.parse(rawData);
  
  // 2. Map (Glue Code)
  const mapped = {
    id: upstream.user_id.toString(),
    email: upstream.email_address
  };
  
  // 3. Ensure Output Safety
  return InternalSchema.parse(mapped);
}
```

### Python (Pydantic)
```python
from pydantic import BaseModel, EmailStr, ValidationError

class UpstreamResponse(BaseModel):
    user_id: int
    email_address: EmailStr

class InternalUser(BaseModel):
    id: str
    email: str

def adapt_user(raw_data: dict) -> InternalUser:
    # 1. Validate Input
    upstream = UpstreamResponse(**raw_data)
    
    # 2. Map & Return
    return InternalUser(
        id=str(upstream.user_id),
        email=upstream.email_address
    )
```

---

## 3. Circuit Breaker / Facade Fallback (断路器与网关降级)
When an upstream service is down, fail fast and return a fallback rather than hanging the system.
当上游服务挂掉时，快速失败并返回降级数据，而不是阻塞整个系统。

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
    const data = await withTimeout(fetchExternalData(userId), 5000);
    return { success: true, data };
  } catch (error) {
    console.error('Facade integration failed, using fallback:', error);
    // Graceful degradation (优雅降级)
    return { success: false, data: { status: 'cached_or_default' } };
  }
}
```
