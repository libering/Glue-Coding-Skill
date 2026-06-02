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
防止对同一事件/消息进行重复处理。对于消息队列和 Webhook，此项为强制要求。

> **CRITICAL:** Event/Message consumers must always verify the `eventId` has not been processed before executing business logic.

### TypeScript (Redis Example)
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

### Python (Simple Set Example - single instance only)
```python
processed_events = set()

def process_event_idempotent(event_id: str, processor_func):
    if event_id in processed_events:
        print(f"Event {event_id} already processed. Skipping.")
        return
        
    try:
        processor_func()
        processed_events.add(event_id)
    except Exception as e:
        raise e
```
