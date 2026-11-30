# Security Patterns / 安全模式

Implement these patterns when crossing trust boundaries (Webhooks, API Gateways, Message Queues).
在跨越信任边界时（Webhook、API 网关、消息队列），请实施以下模式。

---

## 1. Event Signature Verification (事件签名验证)
Used to prevent forgery and replay attacks.
用于防止伪造和重放攻击。

> **CRITICAL:** You MUST explicitly call the verification function before processing the payload!
> **关键：** 必须在处理 Payload 之前显式调用验证函数！

### TypeScript (Node.js)
```typescript
import crypto from 'crypto'

export interface SignedEvent<T> {
  eventId: string
  timestamp: number
  payload: T
  signature: string
}

export function verifyEvent<T>(event: SignedEvent<T>, secret: string, maxAgeMs = 300000): boolean {
  if (Date.now() - event.timestamp > maxAgeMs) return false // Anti-replay (防重放)
  
  const data = JSON.stringify({ 
    eventId: event.eventId, 
    timestamp: event.timestamp, 
    payload: event.payload 
  })
  
  const expected = crypto.createHmac('sha256', secret).update(data).digest('hex')
  
  try {
    return crypto.timingSafeEqual(Buffer.from(event.signature), Buffer.from(expected))
  } catch {
    return false
  }
}

// ❌ BAD: Ignoring verification
// function handle(event) { process(event.payload) }

// ✅ GOOD: Always verify first
// function handle(event) { 
//   if (!verifyEvent(event, SECRET)) throw new Error('Unauthorized');
//   process(event.payload); 
// }
```

### Python
```python
import hmac
import hashlib
import json
import time

def verify_event(event: dict, secret: str, max_age_ms: int = 300000) -> bool:
    if int(time.time() * 1000) - event['timestamp'] > max_age_ms:
        return False # Anti-replay (防重放)
        
    data = json.dumps({
        "eventId": event['eventId'],
        "timestamp": event['timestamp'],
        "payload": event['payload']
    }, separators=(',', ':'))
    
    expected = hmac.new(secret.encode(), data.encode(), hashlib.sha256).hexdigest()
    return hmac.compare_digest(event['signature'], expected)
```

---

## 2. Idempotency Check (幂等性检查)
Prevents duplicate processing of the same event/message. This is MANDATORY for message queues (Kafka, RabbitMQ, SQS) and Webhooks.
防止对同一事件/消息进行重複處理。對於消息隊列和 Webhook，此項為強制要求。

> **CRITICAL:** Event/Message consumers must always verify the `eventId` has not been processed before executing business logic.
> **NEVER** use timestamps (`Date.now()`, `time.time()`) or random values to generate idempotency keys, as they will differ on retry. If the caller does not provide an explicit request ID / idempotency key, generate a deterministic key by hashing the logical operation and request payload.
> **注意：** 絕不使用時間戳或隨機值來生成冪等鍵，因為這在重試時會失效。若調用方未提供明確的請求 ID，請通過對邏輯操作和請求載荷進行確定性哈希來生成冪等鍵。

### 2.1 Deterministic Key Generation (確定性鍵生成)

#### TypeScript Example
```typescript
import crypto from 'crypto';

export function generateIdempotencyKey(operationName: string, payload: Record<string, any>): string {
  // Sort keys to ensure consistent serialization
  const sortedPayload = Object.keys(payload)
    .sort()
    .reduce((acc, key) => {
      acc[key] = payload[key];
      return acc;
    }, {} as Record<string, any>);

  const serialized = JSON.stringify(sortedPayload);
  const hash = crypto.createHash('sha256').update(serialized).digest('hex');
  return `idempotency:${operationName}:${hash}`;
}
```

#### Python Example
```python
import hashlib
import json

def generate_idempotency_key(operation_name: str, payload: dict) -> str:
    # Sort keys to ensure deterministic serialization
    serialized = json.dumps(payload, sort_keys=True, separators=(',', ':'))
    payload_hash = hashlib.sha256(serialized.encode('utf-8')).hexdigest()
    return f"idempotency:{operation_name}:{payload_hash}"
```

### 2.2 Redis Storage & Locking (Redis 儲存與鎖)

#### TypeScript Example
```typescript
import { createClient } from 'redis'

const redis = createClient()

export async function processEventIdempotent(eventId: string, processor: () => Promise<void>) {
  // Try to set the key. NX ensures it only sets if it doesn't exist.
  // EX 86400 sets an expiration of 24 hours.
  const acquired = await redis.set(`processed_event:${eventId}`, '1', { NX: true, EX: 86400 })
  
  if (!acquired) {
    console.log(`Event ${eventId} already processed. Skipping.`)
    return // Already processed
  }

  try {
    await processor()
  } catch (error) {
    // If processing fails, remove the key so it can be retried
    await redis.del(`processed_event:${eventId}`)
    throw error
  }
}
```

#### Python Example
```python
import redis

# Initialize Redis client (usually from a shared connection pool)
redis_client = redis.Redis(host='localhost', port=6379, db=0)

def process_event_idempotent(event_id: str, processor_func):
    # Try to set the key. nx=True ensures it only sets if it doesn't exist.
    # ex=86400 sets an expiration of 24 hours.
    acquired = redis_client.set(f"processed_event:{event_id}", "1", nx=True, ex=86400)
    
    if not acquired:
        print(f"Event {event_id} already processed. Skipping.")
        return
        
    try:
        processor_func()
    except Exception as e:
        # If processing fails, remove the key so it can be retried
        redis_client.delete(f"processed_event:{event_id}")
        raise e
```

---

## 3. Sensitive Data Redaction / PII Masking (敏感數據與隱私遮蔽)
Prevents sensitive customer data (PII) and credentials from leaking into application logs or third-party monitoring platforms.

### TypeScript (Redaction Utility)
```typescript
export function redactSensitiveData(obj: any, sensitiveKeys = ['password', 'token', 'authorization', 'cookie', 'credit_card', 'cvv']): any {
  if (obj === null || obj === undefined) return obj;
  if (typeof obj !== 'object') return obj;
  
  if (Array.isArray(obj)) {
    return obj.map(item => redactSensitiveData(item, sensitiveKeys));
  }
  
  const redacted: any = {};
  for (const key of Object.keys(obj)) {
    const lowerKey = key.toLowerCase();
    if (sensitiveKeys.some(sk => lowerKey.includes(sk))) {
      redacted[key] = '[REDACTED]';
    } else if (typeof obj[key] === 'object') {
      redacted[key] = redactSensitiveData(obj[key], sensitiveKeys);
    } else {
      redacted[key] = obj[key];
    }
  }
  return redacted;
}

// ❌ BAD: Logging raw payloads directly
// console.log('Received raw webhook payload:', rawPayload)

// ✅ GOOD: Always redact before logging
// console.log('Received webhook payload:', redactSensitiveData(rawPayload))
```

### Python (Redaction Utility)
```python
from typing import Any, List, Set

def redact_sensitive_data(data: Any, sensitive_keys: Set[str] = None) -> Any:
    if sensitive_keys is None:
        sensitive_keys = {'password', 'token', 'authorization', 'cookie', 'credit_card', 'cvv'}
        
    if data is None:
        return None
    if isinstance(data, list):
        return [redact_sensitive_data(item, sensitive_keys) for item in data]
    if isinstance(data, dict):
        redacted = {}
        for key, value in data.items():
            lower_key = key.lower()
            if any(sk in lower_key for sk in sensitive_keys):
                redacted[key] = '[REDACTED]'
            elif isinstance(value, (dict, list)):
                redacted[key] = redact_sensitive_data(value, sensitive_keys)
            else:
                redacted[key] = value
        return redacted
    return data
```

---

## 4. Software License Compliance (軟體授權合規與隔離模式)
Ensure all components, packages, and code snippets used in the glue layer comply with commercial licensing policies. Prevent copyleft contamination in proprietary repositories.
確保在膠水層中使用的所有組件、套件與代碼片段均符合商業授權規範，防止傳染性開源協議（Copyleft）污染企業專有的代碼庫。

### 4.1 Permissive License Selection (優先選擇寬鬆授權)
* **Permitted (允許的授權)**: MIT, Apache 2.0, BSD-2-Clause, BSD-3-Clause.
* **Prohibited (禁止的授權)**: GPL v2/v3, AGPL, CC BY-SA (適用於代碼片段).
* **Restricted (受限的授權)**: LGPL (僅在採用動態連結且不修改原庫的情況下使用，須法務審查).

### 4.2 Compliance Scanning in CI/CD (CI/CD 合規性掃描)
Integrate License scanning tools to automatically block copyleft dependencies in the integration pipeline.
在整合管道中引入授權掃描工具，自動攔截具傳染性的開源依賴。
* **npm**: Use `license-checker` or `pnpm licenses list`.
* **Python**: Use `pip-licenses`.
* **CI Tools**: FOSSA, Snyk, or LicenseFinder.

### 4.3 Architectural Isolation for Copyleft Components (傳染性組件的架構隔離)
If using a copyleft component is unavoidable, isolate it behind network or process boundaries to block license propagation.
若必須使用具傳染性的開源組件，請將其隔離在網絡或進程邊界之外，阻斷授權協議的傳染。

* **❌ BAD (錯誤做法)**: Importing a GPL library directly into a commercial app or statically linking it.
  直接在商業應用程式中 `import` GPL 函式庫或進行靜態連結。
* **✅ GOOD (正確做法)**: Running the GPL component as a separate process (CLI invocation) or deploying it as a microservice, communicating via REST API, gRPC, or Message Queue.
  將 GPL 組件作為獨立進程運行（命令列呼叫），或將其部署為獨立微服務，透過 REST API、gRPC 或消息佇列進行通訊。

> ⚠️ **LEGAL LIMITATION WARNING (法律局限性警告)**:
> Process/network isolation is NOT a guaranteed legal shield. According to the Free Software Foundation (FSF), if two components are tightly data-coupled and cannot operate independently, they may still be considered a "single program" under GPL — even when communicating via RPC or REST API. **Always consult legal counsel before relying on architectural isolation for copyleft compliance.** This is especially critical for AGPL-3.0, whose Section 13 extends copyleft obligations to remote network interaction (SaaS).
>
> 進程/網絡隔離並非萬靈丹。根據 FSF 的解釋，如果兩個組件存在緊密數據耦合且無法獨立運作，即使透過 RPC 或 REST 通訊，仍可能被判定為「單一程式」從而觸發 GPL 傳染。**在依賴架構隔離進行合規之前，務必諮詢法務。** 對於 AGPL-3.0 尤需警惕，其第 13 條將傳染義務延伸至遠端網絡交互（SaaS）。

---

### 4.4 Supply Chain Security (供應鏈安全門禁)
Glue coding inherently increases the dependency tree. You MUST implement supply chain defenses to prevent dependency poisoning, typosquatting, and transitive vulnerability exposure.
膠水編程天然會增加依賴樹的深度。必須實施供應鏈防禦措施，以防止依賴投毒、名稱仿冒（Typosquatting）和傳遞性漏洞暴露。

#### 4.4.1 Dependency Lock Files (依賴鎖定)
* **ALWAYS** commit lock files (`package-lock.json`, `pnpm-lock.yaml`, `poetry.lock`, `Pipfile.lock`).
* **ALWAYS** use deterministic install commands in CI (`npm ci`, `pip install --require-hashes`).

#### 4.4.2 Vulnerability Scanning (漏洞掃描)
Integrate vulnerability scanning into CI/CD:
* `npm audit` / `pnpm audit` (Node.js)
* `pip-audit` / `safety check` (Python)
* `govulncheck` (Go)
* **CI Tools**: Snyk, Dependabot, or Trivy.

#### 4.4.3 Community Reputation Check (社群信譽檢查)
Before adopting ANY new dependency, verify:
1. **Maintenance Activity**: Active commits within the last 6 months; responsive issue triage.
2. **Security Track Record**: No unpatched critical/high CVEs; fast vulnerability response time.
3. **Community Adoption**: Meaningful download counts and GitHub stars; used by known production systems.
4. **Organizational Backing**: Prefer projects maintained by reputable organizations (Apache, CNCF, Google, Microsoft, etc.) or with OpenSSF Scorecard scores ≥ 6.
5. **Dependency Depth**: Avoid libraries that themselves pull in excessive transitive dependencies.

👉 **Full evaluation matrix:** See `dependency-evaluation.md`.

