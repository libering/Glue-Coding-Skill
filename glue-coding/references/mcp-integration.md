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
