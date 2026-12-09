# Security Patterns / 安全模式

Implement these patterns when crossing trust boundaries (Webhooks, API Gateways, Message Queues).
在跨越信任边界时（Webhook、API 网关、消息队列），请实施以下模式。

---

## Contents

1. Event Signature Verification
2. Idempotency Check — 2.1 Deterministic Key Generation / 2.2 Redis Storage & Atomic Lease Locking
3. Sensitive Data Redaction / PII Masking
4. Software License Compliance — 4.1 Permissive Selection / 4.2 CI/CD Scanning / 4.3 Copyleft Isolation / 4.4 Supply Chain Security

---

## 1. Event Signature Verification (事件签名验证)
Used to prevent forgery and replay attacks.
用于防止伪造和重放攻击。

> **CRITICAL:** You MUST explicitly call the verification function before processing the payload!
> **关键：** 必须在处理 Payload 之前显式调用验证函数！

### TypeScript (Node.js — Verify Raw Bytes Before `JSON.parse`)
```typescript
import crypto from 'node:crypto';

export function verifyWebhookSignature(
  rawBody: string | Buffer,
  timestampHeader: string,
  signatureHeader: string,
  secret: string,
  maxAgeMs = 300_000,
  maxSkewMs = 30_000
): boolean {
  if (!/^\d+$/.test(timestampHeader)) return false;
  const rawTs = Number(timestampHeader);
  const tsMs = rawTs < 1e12 ? rawTs * 1000 : rawTs;
  const nowMs = Date.now();
  if (nowMs - tsMs > maxAgeMs || tsMs - nowMs > maxSkewMs) return false;

  const hexSig = signatureHeader.replace(/^sha256=/i, '');
  if (!/^[0-9a-f]{64}$/i.test(hexSig)) return false;

  const bodyBuf = Buffer.isBuffer(rawBody) ? rawBody : Buffer.from(rawBody, 'utf8');
  const signed = Buffer.concat([Buffer.from(`${timestampHeader}.`, 'utf8'), bodyBuf]);
  const expected = crypto.createHmac('sha256', secret).update(signed).digest();
  const provided = Buffer.from(hexSig, 'hex');
  return provided.length === expected.length && crypto.timingSafeEqual(provided, expected);
}

// ❌ BAD: Parsing JSON before verifying signature, or ignoring verifyWebhookSignature()
// ✅ GOOD: Verify raw bytes first, then JSON.parse + schema validation
```

### Python
```python
import hmac
import hashlib
import re
import time

def verify_webhook_signature(
    raw_body: bytes,
    timestamp_header: str,
    signature_header: str,
    secret: str,
    max_age_ms: int = 300_000,
    max_skew_ms: int = 30_000,
) -> bool:
    if not (timestamp_header.isascii() and timestamp_header.isdigit()):
        return False
    raw_ts = int(timestamp_header)
    ts_ms = raw_ts * 1000 if raw_ts < 1_000_000_000_000 else raw_ts
    now_ms = int(time.time() * 1000)
    if now_ms - ts_ms > max_age_ms or ts_ms - now_ms > max_skew_ms:
        return False

    provided = re.sub(r"^sha256=", "", signature_header, flags=re.IGNORECASE)
    if not re.fullmatch(r"[0-9a-f]{64}", provided, flags=re.IGNORECASE):
        return False

    signed = f"{timestamp_header}.".encode("utf-8") + raw_body
    expected = hmac.new(secret.encode("utf-8"), signed, hashlib.sha256).hexdigest()
    return hmac.compare_digest(provided.lower(), expected)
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
import crypto from 'node:crypto';

function canonicalize(value: unknown): unknown {
  if (value instanceof Date) return value.toISOString();
  if (Array.isArray(value)) return value.map(canonicalize);
  if (value !== null && typeof value === 'object') {
    const out: Record<string, unknown> = {};
    for (const key of Object.keys(value).sort()) {
      out[key] = canonicalize((value as Record<string, unknown>)[key]);
    }
    return out;
  }
  return value;
}

export function generateIdempotencyKey(operationName: string, payload: Record<string, unknown>): string {
  // Recursively sort keys (or use safe-stable-stringify) for deterministic hashing
  const serialized = JSON.stringify(canonicalize(payload));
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

### 2.2 Redis Storage & Atomic Lease Locking (Redis 儲存與原子租約鎖)

Distinguish `IN_FLIGHT` (`409 Conflict` / retryable) from `COMPLETED` (`200` idempotent replay), bind locks to a unique `leaseToken` via Lua CAS, and **never** `DEL` a lock after an indeterminate timeout (mark `AMBIGUOUS` or let TTL expire).

#### TypeScript Example (Injected Redis Client + Lua CAS)
```typescript
import crypto from 'node:crypto';
import type { RedisClientType } from 'redis';

const ACQUIRE_LUA = `
local cur = redis.call('GET', KEYS[1])
if not cur then
  redis.call('SET', KEYS[1], ARGV[1], 'PX', ARGV[2])
  return 'ACQUIRED'
end
if cur == 'completed' then return 'COMPLETED' end
return 'IN_FLIGHT'`;

const COMPLETE_LUA = `
if redis.call('GET', KEYS[1]) == ARGV[1] then
  redis.call('SET', KEYS[1], 'completed', 'EX', ARGV[2])
  return 1
end
return 0`;

const RELEASE_LUA = `
if redis.call('GET', KEYS[1]) == ARGV[1] then return redis.call('DEL', KEYS[1]) end
return 0`;

export class IdempotencyConflictError extends Error {
  readonly code = 'IDEMPOTENCY_CONFLICT';
}

export async function processEventIdempotent(
  redis: Pick<RedisClientType, 'eval'>,
  key: string,
  processor: () => Promise<void>,
  opts: { leaseMs?: number; completedTtlSec?: number; canReleaseOnError?: (err: unknown) => boolean } = {}
): Promise<'processed' | 'duplicate'> {
  const token = `processing:${crypto.randomUUID()}`;
  const state = await redis.eval(ACQUIRE_LUA, {
    keys: [key],
    arguments: [token, String(opts.leaseMs ?? 30_000)],
  });

  if (state === 'COMPLETED') return 'duplicate';
  if (state === 'IN_FLIGHT') throw new IdempotencyConflictError('Event is currently in flight');

  try {
    await processor();
  } catch (err) {
    // Fail-closed by default: only release when caller explicitly proves a pre-execution failure
    if (opts.canReleaseOnError?.(err) === true) {
      await redis.eval(RELEASE_LUA, { keys: [key], arguments: [token] });
    }
    throw err;
  }

  const completed = await redis.eval(COMPLETE_LUA, {
    keys: [key],
    arguments: [token, String(opts.completedTtlSec ?? 86_400)],
  });
  if (Number(completed) !== 1) {
    throw new IdempotencyConflictError('Idempotency lease lost before completion');
  }
  return 'processed';
}
```

#### Python Example (Injected Redis Client + Lua CAS)
```python
import uuid
import redis

ACQUIRE_LUA = """
local cur = redis.call('GET', KEYS[1])
if not cur then
  redis.call('SET', KEYS[1], ARGV[1], 'PX', ARGV[2])
  return 'ACQUIRED'
end
if cur == 'completed' then return 'COMPLETED' end
return 'IN_FLIGHT'"""

COMPLETE_LUA = """
if redis.call('GET', KEYS[1]) == ARGV[1] then
  redis.call('SET', KEYS[1], 'completed', 'EX', ARGV[2])
  return 1
end
return 0"""

RELEASE_LUA = """
if redis.call('GET', KEYS[1]) == ARGV[1] then return redis.call('DEL', KEYS[1]) end
return 0"""

class IdempotencyConflictError(RuntimeError):
    pass

def process_event_idempotent(
    redis_client: redis.Redis,
    key: str,
    processor_func,
    lease_ms: int = 30_000,
    completed_ttl_sec: int = 86_400,
    can_release_on_error=None,
) -> str:
    token = f"processing:{uuid.uuid4()}"
    state = redis_client.eval(ACQUIRE_LUA, 1, key, token, lease_ms)
    if state in (b"COMPLETED", "COMPLETED"):
        return "duplicate"
    if state in (b"IN_FLIGHT", "IN_FLIGHT"):
        raise IdempotencyConflictError("Event is currently in flight")

    try:
        processor_func()
    except Exception as exc:
        # Fail-closed by default: only release when caller explicitly proves a pre-execution failure
        if can_release_on_error and can_release_on_error(exc):
            redis_client.eval(RELEASE_LUA, 1, key, token)
        raise

    completed = redis_client.eval(COMPLETE_LUA, 1, key, token, completed_ttl_sec)
    if int(completed) != 1:
        raise IdempotencyConflictError("Idempotency lease lost before completion")
    return "processed"
```

---

## 3. Sensitive Data Redaction / PII Masking (敏感數據與隱私遮蔽)
Prevents sensitive customer data (PII) and credentials from leaking into application logs or third-party monitoring platforms.

### TypeScript (Cycle-Safe + Secret-Scrubbing Redaction Utility)
```typescript
const HTTP_TRANSPORT_KEYS = new Set(['req', 'res', 'request', 'response', 'socket', 'agent']);

function scrubSecretText(text: string): string {
  return text
    .replace(/\b(bearer|basic)\s+[a-z0-9\-._~+/]+=*/gi, '$1 [REDACTED]')
    .replace(/([?&](?:token|api_key|apikey|secret|password)=)[^&\s]+/gi, '$1[REDACTED]');
}

export function redactSensitiveData(
  obj: unknown,
  sensitiveKeys = ['password', 'token', 'authorization', 'cookie', 'credit_card', 'cvv'],
  seen = new WeakSet<object>()
): unknown {
  if (obj === null || obj === undefined) return obj;
  if (typeof obj === 'string') return scrubSecretText(obj);
  if (typeof obj !== 'object') return obj;
  if (obj instanceof Date) return obj.toISOString();
  if (Buffer.isBuffer(obj)) return `[Buffer:${obj.length}]`;
  if (seen.has(obj)) return '[Circular]';
  seen.add(obj);

  if (Array.isArray(obj)) return obj.map((item) => redactSensitiveData(item, sensitiveKeys, seen));

  const source = obj instanceof Error
    ? {
        name: obj.name,
        message: obj.message,
        ...(obj.cause !== undefined ? { cause: obj.cause } : {}),
        ...Object.fromEntries(Object.entries(obj)),
      }
    : (obj as Record<string, unknown>);

  const redacted: Record<string, unknown> = {};
  for (const [key, value] of Object.entries(source)) {
    const lowerKey = key.toLowerCase();
    if (HTTP_TRANSPORT_KEYS.has(lowerKey)) {
      redacted[key] = '[REDACTED_HTTP_CONTEXT]';
    } else if (sensitiveKeys.some((sk) => lowerKey.includes(sk))) {
      redacted[key] = '[REDACTED]';
    } else {
      redacted[key] = redactSensitiveData(value, sensitiveKeys, seen);
    }
  }
  return redacted;
}
```

### Python (Cycle-Safe + Secret-Scrubbing Redaction Utility)
```python
import re
from typing import Any

_HTTP_TRANSPORT_KEYS = {"req", "res", "request", "response", "socket", "agent"}
_BEARER_RE = re.compile(r"\b(bearer|basic)\s+[A-Za-z0-9\-._~+/]+=*", re.IGNORECASE)
_QUERY_SECRET_RE = re.compile(r"([?&](?:token|api_key|apikey|secret|password)=)[^&\s]+", re.IGNORECASE)

def _scrub_text(text: str) -> str:
    text = _BEARER_RE.sub(r"\1 [REDACTED]", text)
    return _QUERY_SECRET_RE.sub(r"\1[REDACTED]", text)

def redact_sensitive_data(data: Any, sensitive_keys: set[str] | None = None, _seen: set[int] | None = None) -> Any:
    keys = sensitive_keys or {"password", "token", "authorization", "cookie", "credit_card", "cvv"}
    if isinstance(data, str):
        return _scrub_text(data)
    if isinstance(data, (bytes, bytearray)):
        return f"[Bytes:{len(data)}]"
    if data is None or isinstance(data, (int, float, bool)):
        return data
    seen = _seen if _seen is not None else set()
    obj_id = id(data)
    if obj_id in seen:
        return "[Circular]"
    seen.add(obj_id)

    if isinstance(data, Exception):
        return {"name": type(data).__name__, "message": _scrub_text(str(data))}
    if isinstance(data, list):
        return [redact_sensitive_data(item, keys, seen) for item in data]
    if isinstance(data, tuple):
        return tuple(redact_sensitive_data(item, keys, seen) for item in data)
    if isinstance(data, set):
        return [redact_sensitive_data(item, keys, seen) for item in data]
    if isinstance(data, dict):
        redacted = {}
        for k, v in data.items():
            lower_k = str(k).lower()
            if lower_k in _HTTP_TRANSPORT_KEYS:
                redacted[k] = "[REDACTED_HTTP_CONTEXT]"
            elif any(sk in lower_k for sk in keys):
                redacted[k] = "[REDACTED]"
            else:
                redacted[k] = redact_sensitive_data(v, keys, seen)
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
* **OS Subprocess Hardening (CLI Isolation Checklist)**:
  * Use `shell: false` with an explicit argument array (`spawn`/`execFile`/`subprocess.run([...])`); never pass untrusted filenames or strings through a shell (CWE-78).
  * Drain both `stdout` and `stderr` concurrently (`communicate()` or active stream readers) to prevent >64 KB OS pipe deadlocks.
  * Run in an isolated process group (`detached: true` / `start_new_session=True`), reap the entire group (`SIGTERM` → `SIGKILL`) on timeout, and scrub `env` so secrets never leak to child processes or `/proc/<pid>/cmdline`.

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
The single canonical reputation gate — maintenance, security record, adoption, organizational backing, OpenSSF Scorecard, and dependency depth — lives in `dependency-evaluation.md` §1. Do not restate thresholds here (restated copies drift); adopt a dependency only after passing that scorecard.

