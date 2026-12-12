# MCP Integration Patterns

Load this file when building or hardening an MCP (Model Context Protocol) server, or when glue code exposes tools to AI agents. MCP is now the primary glue surface for agent integration; it deserves the same boundary discipline as any external API.

Sources: MCP specification `2026-07-28` (modelcontextprotocol.io), OWASP MCP Security Cheat Sheet, and the official `anthropics/skills` mcp-builder guide.

---

## Contents

1. Tool schema discipline
2. Two-channel error contract
3. Authentication rules
4. Observability
5. Tool naming and annotations
6. Stack defaults
7. Quality gates
8. Runnable reference patterns (TS SDK v2 / Python FastMCP / Remote HTTP guard / Tamper hash)

---

## 1. Tool Schema Discipline

Every tool needs a valid JSON Schema `inputSchema` (JSON Schema 2020-12 dialect):

- `"additionalProperties": false` — reject unexpected fields instead of tolerating them
- `maxLength` / `maximum` caps on every unconstrained string or number
- Enums for closed value sets; no free-text where a list exists
- Self-documenting field descriptions with examples

Use Zod (TypeScript) or Pydantic (Python) so the schema, the types, and the runtime validation are one artifact — never three drifting copies.

Define `outputSchema` and return `structuredContent` where the SDK supports it, so clients can process results programmatically.

## 2. Two-Channel Error Contract

Failures travel on three different channels; mapping them correctly is the difference between a debuggable integration and a haunted one:

| Failure | Channel | Shape |
|---|---|---|
| Protocol misuse (unknown tool, bad JSON-RPC) | JSON-RPC error | e.g. `-32602` |
| Tool execution failure | Tool result | `isError: true` + actionable message |
| Authentication / authorization | HTTP response | `401` / `403` (+ `WWW-Authenticate` for Protected Resource Metadata) |

Error messages must state **what failed, why, and the next step**. Never return bare `"Error"` or `"Invalid input"`. Never leak internal file paths, stack traces, connection strings, API keys — or resource existence (it enables enumeration).

**Unknown outcome after a write** (timeout mid-request): return a **correlation ID** and let the client retry with it; do not blindly repeat the write. This is the MCP-shaped extension of the idempotency rule in `security-patterns.md`.

## 3. Authentication Rules

- **No token passthrough.** An MCP server MUST NOT accept tokens that were not explicitly issued for that MCP server. Accepting upstream user tokens verbatim creates the confused-deputy problem.
- OAuth: single-use `state` with short expiry; exact-string `redirect_uri` matching; `__Host-` cookie prefixes where cookies are used.
- Dynamic Client Registration is deprecated as of spec `2026-07-28` — do not build on it.
- Serve Protected Resource Metadata via `WWW-Authenticate` when auth fails, so clients can discover the authorization server.

## 4. Observability

- Propagate trace context: spec `2026-07-28` reserves `_meta` keys `traceparent`, `tracestate`, `baggage` for W3C Trace Context (SEP-414). This is the same trace propagation rule as `integration-patterns.md` §2 — one standard everywhere.
- Versioning is mandatory: reject missing/mismatched `MCP-Protocol-Version` / `Mcp-Method` headers with `-32020` (`HeaderMismatch`) instead of limping on.
- Validate the `Origin` header on remote servers.

## 5. Tool Naming and Annotations

- Consistent, action-oriented, prefixed names (`github_create_issue`, `glue_deploy_adapter`) — agents pick tools by name.
- Annotations (`readOnlyHint`, `destructiveHint`, `idempotentHint`, `openWorldHint`) are **hints, not enforcement** — never rely on them for security decisions.
- For tamper detection, hash the complete tool definition (including `inputSchema`, `outputSchema`, annotations) and treat a definition change as a security event.

## 6. Stack Defaults

- **TypeScript**: `@modelcontextprotocol/server` (SDK v2) + Zod 4. v1 (`@modelcontextprotocol/sdk`) receives bug/security fixes only; migrate with `npx @modelcontextprotocol/codemod@latest v1-to-v2 .`. Never mix v1 and v2 in one project.
- **Python**: FastMCP + Pydantic.
- **Transport**: streamable HTTP (stateless JSON) for remote servers; stdio for local servers.

## 7. Quality Gates

- Build check: `npm run build` (TS) or `python -m py_compile` (Python).
- Test with MCP Inspector: `npx @modelcontextprotocol/inspector`.
- Write 10 read-only evaluation questions that require multi-tool exploration, verify each answer yourself, and keep them stable — machine-checkable evidence that the server is actually usable by an agent, in the spirit of the Machine Gates rule in `SKILL.md`.
- Automated boundary unit assertions: reject unexpected fields (`additionalProperties: false` / `extra="forbid"`), return HTTP `400` + JSON-RPC `-32020` on `MCP-Protocol-Version` / `Mcp-Method` mismatch, return HTTP `401` + `WWW-Authenticate` on missing or wrong-audience tokens, return `isError: true` + `correlationId` (without repeating writes) on write timeout, and assert tool-definition hash stability against unintended schema/annotation drift.

---

## 8. Runnable Reference Patterns

> Every example below follows `SKILL.md` v3.1, `integration-patterns.md`, and `security-patterns.md`: dependency-injected factories (no module-level side effects), no v1/v2 SDK mixing, strict schema validation, `_meta` trace propagation, and zero secret or stack-trace leaks.

### 8.1 TypeScript (`@modelcontextprotocol/server` v2 + Zod 4 — Tool Registration, `_meta` Trace, Write Correlation)

```typescript
import crypto from 'node:crypto';
import { McpServer } from '@modelcontextprotocol/server';
import { StdioServerTransport } from '@modelcontextprotocol/server/stdio';
import { z } from 'zod';

const DeployInputSchema = z
  .object({
    adapterId: z.string().min(1).max(64).describe('Adapter ID, e.g. "legacy-sms-gateway"'),
    environment: z.enum(['staging', 'prod']).describe('Target environment ("staging" or "prod")'),
    correlationId: z
      .string()
      .min(8)
      .max(64)
      .optional()
      .describe('Optional idempotency correlation ID reused on ambiguous write retries'),
  })
  .strict();

const DeployOutputSchema = z
  .object({
    correlationId: z.string().min(8).max(64).describe('Idempotency correlation ID for this deploy'),
    status: z.enum(['deployed', 'pending_verification']).describe('Current deploy status'),
  })
  .strict();

export interface TraceMeta {
  traceparent?: string;
  tracestate?: string;
  baggage?: string;
}

export interface AdapterMcpDeps {
  verifyPermission: (action: string, meta: Record<string, unknown> | undefined) => Promise<boolean>;
  deployAdapter: (params: {
    adapterId: string;
    environment: 'staging' | 'prod';
    correlationId: string;
    trace: TraceMeta;
  }) => Promise<{ status: 'deployed' | 'pending_verification' }>;
  logError?: (msg: string, meta?: Record<string, unknown>) => void;
}

function extractTraceMeta(meta: Record<string, unknown> | undefined): TraceMeta {
  if (!meta) return {};
  return {
    ...(typeof meta.traceparent === 'string' ? { traceparent: meta.traceparent } : {}),
    ...(typeof meta.tracestate === 'string' ? { tracestate: meta.tracestate } : {}),
    ...(typeof meta.baggage === 'string' ? { baggage: meta.baggage } : {}),
  };
}

export interface McpToolContext {
  mcpReq?: {
    _meta?: Record<string, unknown>;
    signal?: AbortSignal;
  };
}

export function createAdapterMcpServer(deps: AdapterMcpDeps): McpServer {
  const server = new McpServer({ name: 'glue-adapter-mcp', version: '1.0.0' });

  server.registerTool(
    'glue_deploy_adapter',
    {
      title: 'Deploy Glue Adapter',
      description: 'Deploy a validated adapter artifact to staging or prod using a deterministic correlation ID.',
      inputSchema: DeployInputSchema,
      outputSchema: DeployOutputSchema,
      // Hints are NEVER enforcement; authorization is checked inside the handler below.
      annotations: {
        readOnlyHint: false,
        destructiveHint: false,
        idempotentHint: true,
        openWorldHint: true,
      },
    },
    async (rawArgs: unknown, ctx?: McpToolContext) => {
      if (ctx?.mcpReq?.signal?.aborted) {
        return {
          isError: true,
          content: [{ type: 'text' as const, text: 'Request aborted before execution; no write was started.' }],
        };
      }

      const parsed = DeployInputSchema.safeParse(rawArgs);
      if (!parsed.success) {
        return {
          isError: true,
          content: [
            {
              type: 'text' as const,
              text: 'Validation failed: pass adapterId (1-64 chars), environment ("staging" | "prod"), optional correlationId, and no extra fields.',
            },
          ],
        };
      }

      const meta = ctx?.mcpReq?._meta;
      let allowed = false;
      try {
        allowed = await deps.verifyPermission('glue_deploy_adapter', meta);
      } catch (err) {
        deps.logError?.('permission check failed', {
          errorName: err instanceof Error ? err.name : 'PermissionError',
        });
        allowed = false;
      }
      if (!allowed) {
        return {
          isError: true,
          content: [
            {
              type: 'text' as const,
              text: 'Permission denied: caller lacks deploy capability for this adapter. Request access before retrying.',
            },
          ],
        };
      }

      const correlationId = parsed.data.correlationId ?? crypto.randomUUID();
      const trace = extractTraceMeta(meta);

      try {
        const result = await deps.deployAdapter({
          adapterId: parsed.data.adapterId,
          environment: parsed.data.environment,
          correlationId,
          trace,
        });
        const structuredContent = { correlationId, status: result.status };
        return {
          content: [{ type: 'text' as const, text: JSON.stringify(structuredContent) }],
          structuredContent,
        };
      } catch (err) {
        const isTimeout = err instanceof Error && err.name === 'TimeoutError';
        deps.logError?.('glue_deploy_adapter failed', {
          correlationId,
          isTimeout,
          errorName: err instanceof Error ? err.name : 'UnknownError',
        });
        if (isTimeout) {
          return {
            isError: true,
            content: [
              {
                type: 'text' as const,
                text: `Deploy outcome unknown (correlationId=${correlationId}): upstream timed out before confirmation. Poll status or retry with the same correlationId; do not start a duplicate write.`,
              },
            ],
          };
        }
        return {
          isError: true,
          content: [
            {
              type: 'text' as const,
              text: `Deploy failed (correlationId=${correlationId}): upstream rejected the deployment request. Check adapter status before retrying.`,
            },
          ],
        };
      }
    }
  );

  return server;
}

export async function startStdioMcpServer(deps: AdapterMcpDeps): Promise<McpServer> {
  const server = createAdapterMcpServer(deps);
  const transport = new StdioServerTransport();
  await server.connect(transport);
  const shutdown = (): void => {
    void server.close().catch(() => undefined);
  };
  process.once('SIGINT', shutdown);
  process.once('SIGTERM', shutdown);
  // Under stdio transport, NEVER write logs to stdout (corrupts JSON-RPC framing).
  console.error('glue-adapter-mcp connected on stdio');
  return server;
}
```

### 8.2 TypeScript — Remote Streamable HTTP Guard (`Origin`, `-32020`, Audience Auth) & Tamper Hash

```typescript
import crypto from 'node:crypto';
// Remote Web Standard transport: import { WebStandardStreamableHTTPServerTransport } from '@modelcontextprotocol/server/streamableHttp.js';
// Node HTTP / Express wrapper: import { NodeStreamableHTTPServerTransport } from '@modelcontextprotocol/node';
// Stateless JSON mode: new WebStandardStreamableHTTPServerTransport({ sessionIdGenerator: undefined, enableJsonResponse: true })

export interface RemoteGuardOptions {
  allowedOrigins: ReadonlySet<string>;
  expectedProtocolVersion: string;
  expectedAudience: string;
  resourceMetadataUrl: string;
  verifyBearerToken: (token: string, expectedAudience: string) => Promise<{ sub: string } | null>;
}

export type RemoteGuardResult =
  | { ok: true; principal: { sub: string } }
  | { ok: false; response: Response };

function headerMismatchResponse(id: string | number | null | undefined, message: string): Response {
  return new Response(
    JSON.stringify({
      jsonrpc: '2.0',
      id: id ?? null,
      error: { code: -32020, message },
    }),
    { status: 400, headers: { 'Content-Type': 'application/json' } }
  );
}

export async function validateRemoteMcpRequest(
  req: Request,
  body: { id?: string | number | null; method?: string },
  opts: RemoteGuardOptions
): Promise<RemoteGuardResult> {
  const origin = req.headers.get('origin');
  if (origin !== null && !opts.allowedOrigins.has(origin)) {
    return {
      ok: false,
      response: new Response(JSON.stringify({ error: 'Origin not allowed' }), {
        status: 403,
        headers: { 'Content-Type': 'application/json' },
      }),
    };
  }

  const protocolVersion = req.headers.get('mcp-protocol-version');
  if (protocolVersion !== opts.expectedProtocolVersion) {
    return {
      ok: false,
      response: headerMismatchResponse(
        body.id,
        `Header mismatch: MCP-Protocol-Version must equal ${opts.expectedProtocolVersion}`
      ),
    };
  }

  const headerMethod = req.headers.get('mcp-method');
  if (body.method !== undefined && headerMethod !== body.method) {
    return {
      ok: false,
      response: headerMismatchResponse(
        body.id,
        'Header mismatch: Mcp-Method is missing or does not match JSON-RPC method'
      ),
    };
  }

  // Enforce audience-bound tokens issued for this MCP server (forbid token passthrough)
  const auth = req.headers.get('authorization') ?? '';
  const match = auth.match(/^Bearer\s+([A-Za-z0-9\-._~+/]+=*)$/i);
  let principal: { sub: string } | null = null;
  if (match) {
    try {
      principal = await opts.verifyBearerToken(match[1], opts.expectedAudience);
    } catch {
      principal = null;
    }
  }

  if (!principal) {
    return {
      ok: false,
      response: new Response(JSON.stringify({ error: 'Unauthorized: invalid or missing MCP token' }), {
        status: 401,
        headers: {
          'Content-Type': 'application/json',
          'WWW-Authenticate': `Bearer resource_metadata="${opts.resourceMetadataUrl}"`,
        },
      }),
    };
  }

  return { ok: true, principal };
}

export interface ToolDefinitionSnapshot {
  name: string;
  description: string;
  inputSchema: Record<string, unknown>;
  outputSchema?: Record<string, unknown>;
  annotations?: Record<string, unknown>;
}

function canonicalizeDefinition(value: unknown, seen = new WeakSet<object>()): unknown {
  if (value instanceof Date) return value.toISOString();
  if (value === null || typeof value !== 'object') return value;
  if (seen.has(value)) return '[Circular]';
  seen.add(value);
  if (Array.isArray(value)) return value.map((item) => canonicalizeDefinition(item, seen));

  const out: Record<string, unknown> = {};
  for (const key of Object.keys(value).sort()) {
    out[key] = canonicalizeDefinition((value as Record<string, unknown>)[key], seen);
  }
  return out;
}

export function hashToolDefinition(definition: ToolDefinitionSnapshot): string {
  const serialized = JSON.stringify(canonicalizeDefinition(definition));
  return crypto.createHash('sha256').update(serialized, 'utf8').digest('hex');
}
```

### 8.3 Python (`FastMCP` + Pydantic v2 — Strict Schema, Structured Output, `ToolError`, Tamper Hash)

```python
import hashlib
import json
import sys
import uuid
from typing import Any, Awaitable, Callable, Literal, NotRequired, TypedDict

from fastmcp import Context, FastMCP
from fastmcp.exceptions import ToolError
from mcp.types import ToolAnnotations
from pydantic import BaseModel, ConfigDict, Field


class DeployInput(BaseModel):
    model_config = ConfigDict(extra="forbid")

    adapter_id: str = Field(..., min_length=1, max_length=64, description="Adapter identifier")
    environment: Literal["staging", "prod"] = Field(..., description="Target deployment environment")
    correlation_id: str | None = Field(
        default=None,
        min_length=8,
        max_length=64,
        description="Optional idempotency correlation ID reused when checking ambiguous writes",
    )


class DeployOutput(BaseModel):
    model_config = ConfigDict(extra="forbid")

    correlation_id: str = Field(..., min_length=8, max_length=64, description="Idempotency correlation ID")
    status: Literal["deployed", "pending_verification"] = Field(..., description="Deployment status")


def _extract_trace_meta(ctx: Context) -> dict[str, str]:
    req_ctx = getattr(ctx, "request_context", None)
    meta = getattr(req_ctx, "meta", None) if req_ctx is not None else None
    if hasattr(meta, "model_dump"):
        meta = meta.model_dump(exclude_none=True)
    if not isinstance(meta, dict):
        return {}
    return {
        k: v
        for k in ("traceparent", "tracestate", "baggage")
        if isinstance((v := meta.get(k)), str)
    }


def create_adapter_mcp_server(
    deploy_fn: Callable[[str, str, str, dict[str, str]], Awaitable[Literal["deployed", "pending_verification"]]],
    check_permission: Callable[[str, Context], Awaitable[bool]],
) -> FastMCP:
    mcp = FastMCP("glue-adapter-mcp")

    @mcp.tool(
        name="glue_deploy_adapter",
        description="Deploy a validated adapter to staging or prod using a deterministic correlation_id.",
        annotations=ToolAnnotations(
            readOnlyHint=False,
            destructiveHint=False,
            idempotentHint=True,
            openWorldHint=True,
        ),
    )
    async def glue_deploy_adapter(params: DeployInput, ctx: Context) -> DeployOutput:
        try:
            allowed = await check_permission("glue_deploy_adapter", ctx)
        except Exception as exc:
            print(f"[glue_deploy_adapter] auth_error={type(exc).__name__}", file=sys.stderr)
            allowed = False
        if not allowed:
            raise ToolError("Permission denied: caller lacks deploy access. Request approval before retrying.")

        cid = params.correlation_id or str(uuid.uuid4())
        trace = _extract_trace_meta(ctx)

        try:
            status = await deploy_fn(params.adapter_id, params.environment, cid, trace)
            return DeployOutput(correlation_id=cid, status=status)
        except TimeoutError as exc:
            print(f"[glue_deploy_adapter] correlation_id={cid} error=TimeoutError", file=sys.stderr)
            raise ToolError(
                f"Deploy outcome unknown (correlation_id={cid}): upstream timed out. "
                "Poll status or retry with the same correlation_id; do not duplicate the write."
            ) from exc
        except Exception as exc:
            # Log failure type to stderr (never stdout under stdio); never leak paths or stack traces to client.
            print(f"[glue_deploy_adapter] correlation_id={cid} error={type(exc).__name__}", file=sys.stderr)
            raise ToolError(
                f"Deploy failed (correlation_id={cid}): upstream rejected the request. Verify adapter status before retrying."
            ) from exc

    return mcp


class ToolDefinitionSnapshot(TypedDict):
    name: str
    description: str
    inputSchema: dict[str, Any]
    outputSchema: NotRequired[dict[str, Any]]
    annotations: NotRequired[ToolAnnotations | dict[str, Any]]


def _normalize_for_hash(value: Any) -> Any:
    if hasattr(value, "model_dump"):
        return _normalize_for_hash(value.model_dump(exclude_none=True))
    if isinstance(value, dict):
        return {str(k): _normalize_for_hash(v) for k, v in value.items()}
    if isinstance(value, list):
        return [_normalize_for_hash(item) for item in value]
    return value


def hash_tool_definition(definition: ToolDefinitionSnapshot) -> str:
    canonical = json.dumps(
        _normalize_for_hash(dict(definition)),
        sort_keys=True,
        separators=(",", ":"),
        ensure_ascii=False,
    )
    return hashlib.sha256(canonical.encode("utf-8")).hexdigest()


# Entrypoint example (remote stateless JSON HTTP; bind loopback or terminate TLS/OAuth upstream):
# if __name__ == "__main__":
#     server = create_adapter_mcp_server(deploy_fn=..., check_permission=...)
#     server.run(transport="streamable-http", host="127.0.0.1", port=8000, stateless_http=True, json_response=True)
```
