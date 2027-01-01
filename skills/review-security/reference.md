# Security Review — Framework Reference

Prompt bodies for each security analysis framework. The SKILL.md workflow references this file.

## Contents
- [STRIDE Threat Model](#stride-threat-model)
- [OWASP Top 10](#owasp-top-10)
  - [MCP servers](#mcp-servers)
  - [Supported Go release](#supported-go-release)
  - [Post-quantum key exchange](#post-quantum-key-exchange)
  - [Crypto agility](#crypto-agility)
  - [Weak primitives](#weak-primitives)
  - [TLS minimums](#tls-minimums)
  - [Key management](#key-management)
  - [Content Security Policy and SRI](#content-security-policy-and-sri)
  - [Input limits and uploads](#input-limits-and-uploads)
  - [Security toggles](#security-toggles)
  - [Central authentication](#central-authentication)
  - [Session lifecycle](#session-lifecycle)
  - [Error responses](#error-responses)
- [Automated Security Scanning](#automated-security-scanning)

## STRIDE Threat Model

The prompt body for Subagent A in [SKILL.md § 3](SKILL.md). This is a threat model, not a checklist: the reviewer decides where to look, and STRIDE supplies the vocabulary for what it found.

### Goal

Find realistic ways an attacker crosses a trust boundary that the in-scope code defines or touches. Start from the boundaries, not the categories. Where does data or control move between principals, services, tenants, processes, or privilege levels? For each boundary, name what it protects and who is on the hostile side, then trace how the code enforces it, following callees and third-party source wherever enforcement depends on them.

A boundary the code relies on but does not define (middleware it sits behind, a token another service minted) is in scope. State the assumption and whether the code checks it.

### What a good finding is

- **Attacker**: who they are and what they already hold (anonymous caller, authenticated user of another tenant, operator with log access).
- **Entry point**: the request, message, file, or config value they control, at `path:line`.
- **Asset**: what they reach: data, identity, capability, or availability.
- **Impact**: what they can do that the boundary was meant to prevent.
- **Path**: the code path from entry to impact, cited `path:line` at each hop that matters, including the check that is missing or bypassed.

A finding with no attacker who can reach the entry point is a code-quality note, not a threat. A finding with no traced path is a hypothesis: prefix it `unsure:` and say what would settle it.

### Evidence

- A traced path through the actual code is the minimum. Probe where possible: craft the input, run the handler, grep for the check that should exist. Command output beats reading (`probe-not-assume`).
- When no probe is possible, mark the finding `unverified` and name the gap.
- Report bugs in code the scope touches or calls even when they predate the diff, prefixed `pre-existing:`.
- Check each finding against TODO/FIXME/HACK/XXX comments, README notes, and issue references. Fill the Tracked column from what you find.

### Classification

Label each finding with the one STRIDE letter naming the property it violates: **S** authentication (the caller is not who the code believes), **T** integrity, **R** accountability (no reliable record of who did what), **I** confidentiality, **D** availability, **E** authorization (the caller acts as a more privileged principal). Classify after finding, not before.

A **D** finding needs an attacker who triggers the exhaustion. Operational stability (circuit breakers, bulkheads, graceful shutdown) belongs to **review-reliability**.

### Known misses

Boundaries past reviews skipped. Check each one is covered before returning.

- Token validation that verifies the signature but not issuer, audience, or expiry; identity trusted from a header another service was supposed to set.
- Authorization on the route but not on the object: a caller past the auth gate reads or mutates a resource another tenant or user owns.
- Default-allow: a new route, role, or resource is open until someone adds a rule.
- Fail-open when an auth backend, policy service, or cache is unavailable.
- Secrets or tokens in logs, error responses, URLs, or crash output; errors that reveal internal structure or let a caller enumerate resources.
- Security-relevant actions with no record of actor, action, and target, or a record the actor can alter.

### Output invariants

- Return the **per-category findings** template (SKILL.md § Output Templates) with `S`/`T`/`R`/`I`/`D`/`E` prefixes numbered per letter (`S1`, `S2`, `T1`). The summarizer parses these.
- Every finding MUST carry `path:line` or a function name, a severity (CRITICAL / HIGH / MEDIUM / LOW), and a Tracked value (`—` or the tracking reference).
- Severity follows impact and reachability by the stated attacker, not code smell.
- A letter with nothing found gets its heading and "No findings". An empty category and a skipped category are different results.
- MUST NOT report a finding whose entry point the stated attacker cannot reach, and MUST NOT pad a category to look thorough.

---

## OWASP Top 10

### A01 — Broken Access Control

- Path/resource authorization: are all API paths checked?
- Tenant isolation and data segregation
- CORS and origin policies
- Direct object reference protection
- Secondary or delegated auth paths call the same eligibility check as the direct path; a check that only logs is a bypass
- A scoped or derived credential is a distinct type, cannot reach its parent's root, and does not outlive its parent
- A new deny rule preserves existing explicit exemptions

#### MCP servers

Applies to code or config that serves MCP tools, including gateways and aggregators.

- HIGH: the server accepts tokens not issued for it: no audience check, or an audience shared with the ordinary API, so any API token works. Give the MCP surface its own canonical resource URI and audience (RFC 8707), published in Protected Resource Metadata (RFC 9728). That separation is the opt-in; an extra scope is the fallback only where the audience cannot be separated.
- HIGH: token passthrough: the server forwards the client's token to an upstream API. Get an upstream token by token exchange (RFC 8693) with the upstream audience and narrower scopes, or call in-process with the method's scope checks re-applied.
- HIGH: an aggregator whose combined tool set gives one session private-data tools, untrusted-content tools, and an outbound tool, even when each backend alone is safe. Assess the [lethal trifecta](../review-authoring/reference.md#agent-capability-composition) on the aggregate.
- HIGH: per-tool authorization lost at an aggregator (every backend tool reachable once the session is authenticated). Default deny, with a per-tool allow.
- MEDIUM: tool names not namespaced per backend, so one backend can shadow another's tool.
- MEDIUM: audit records at the aggregator or backend that drop the user or the agent identity.
- MEDIUM: no Protected Resource Metadata, or 403 responses without the required scopes (`insufficient_scope`).

Sources: [MCP authorization](https://modelcontextprotocol.io/specification/draft/basic/authorization), [MCP security best practices](https://modelcontextprotocol.io/specification/draft/basic/security_best_practices), [RFC 8707](https://www.rfc-editor.org/rfc/rfc8707), [RFC 9728](https://www.rfc-editor.org/rfc/rfc9728), [RFC 8693](https://www.rfc-editor.org/rfc/rfc8693).

### A02 — Security Misconfiguration

- Default credentials, debug endpoints, unnecessary features enabled
- Secret handling: environment variables, config files, rotation
- Raw credentials do not cross a serialization boundary (logs, errors, RPC payloads, caches) unredacted
- Secrets are zeroed or released on success, failure, and cancellation paths
- TLS configuration and certificate management; protocol and cipher floors per [TLS minimums](#tls-minimums)
- HTTP security headers (if applicable)

#### Content Security Policy and SRI

- MEDIUM: a CSP that allows `'unsafe-inline'` or `'unsafe-eval'` for scripts, or no CSP on an HTML-serving app. Use nonces or hashes.
- MEDIUM: a third-party script or stylesheet loaded without `integrity` (SRI). Self-host by default; SRI is the fallback.

Sources: [OWASP CSP Cheat Sheet](https://cheatsheetseries.owasp.org/cheatsheets/Content_Security_Policy_Cheat_Sheet.html), [W3C SRI](https://www.w3.org/TR/SRI/).

### A03 — Software Supply Chain Failures

- Dependency pinning: are versions pinned in go.mod, package.json, etc.?
- CI action versions: are GitHub Actions / CI steps pinned to SHA or tag?
- Container image tags: are base images pinned to digest?
- Vulnerability scanning: is dependency scanning configured?

#### Supported Go release

Go supports each release until two newer releases ship (<https://go.dev/doc/devel/release#policy>). Derive the supported set at review time. Versions MUST NOT be hard-coded in a finding rule.

```sh
curl -fsS 'https://go.dev/dl/?mode=json' | jq -r '.[].version'   # e.g. go1.27.5, go1.26.12
```

Without `include=all`, the feed lists only supported releases, one entry per release line, at its latest patch. A release line (`go1.27`) is supported when it appears there.

Check each Go version the build uses:

- `go.mod`: the `go` directive and the `toolchain` line.
- Dockerfile `FROM golang:<version>` (also `review-infrastructure`).
- CI `actions/setup-go` `go-version` (also `review-ci`).

Severity:

- HIGH: the release line is not in the feed. It gets no security fixes. Fix: move to a supported line.
- MEDIUM: a `toolchain` line, image tag, or CI pin on a supported line but below the feed's patch.
- The `go` directive is a minimum, so only its line counts: `go 1.26.0` on a supported line is not a finding, `go 1.25.0` on an unsupported line is HIGH.
- Not a finding: `stable` / `oldstable` in `setup-go`, or a pin with no patch (`golang:1.27`, `go-version: '1.26'`). Digest pinning is a separate check.
- A `go` directive below 1.24 also trips [Post-quantum key exchange](#post-quantum-key-exchange). Report one finding that cites both.
- If the feed is unreachable, report "supported Go set unknown" under Tool Availability. Do not guess.

### A04 — Cryptographic Failures

- Algorithm choices: key derivation, hashing, encryption algorithms
- Key management: entropy, rotation, storage
- Token construction: sufficient entropy, secure random generation
- Certificate validation and TLS version requirements
- Secret and MAC comparisons are constant-time (`crypto/subtle.ConstantTimeCompare`, `hmac.Equal`)
- Hardcoded IVs, nonces, or salts; `InsecureSkipVerify: true` or equivalent disabled TLS verification

#### Post-quantum key exchange

Severity:

- HIGH: a self-controlled endpoint (server, ingress, LB, or sshd that the project runs) whose explicit group, curve, or kex list omits the hybrid ML-KEM group, or that disables it, on a stack that supports it.
- HIGH even when the stack version is unknown (no pinned image or runtime): the explicit list keeps the hybrid off after any upgrade.
- MEDIUM: a client connection to a third party that does not offer the hybrid.
- Not a finding: a third-party client that offers the hybrid with classical fallback.
- LOW note: a runtime or library pinned below PQ support; name the upgrade target. A Go `go` directive below 1.24 is HIGH, not a LOW note: it turns the hybrid off on any toolchain.
- Not a finding: missing ML-DSA or PQ certificates (WebPKI cannot deploy them yet).

Target is the hybrid only: `X25519MLKEM768` (or `SecP256r1MLKEM768`). X25519 alone or pure ML-KEM is not the target. Hybrid TLS needs TLS 1.3; a TLS 1.2 maximum blocks it.

| Stack | Default | How it gets dropped | Fix | Source |
|---|---|---|---|---|
| Go | On since 1.24 when `Config.CurvePreferences` is nil | Non-nil `CurvePreferences` without `tls.X25519MLKEM768`; `GODEBUG=tlsmlkem=0`; a main-module `go` directive below 1.24 (defaults `tlsmlkem=0` on any toolchain) | Leave `CurvePreferences` nil, or add `tls.X25519MLKEM768`; remove the GODEBUG; raise the `go` directive to a Go-supported release | https://go.dev/doc/godebug , https://go.dev/doc/devel/release#policy , https://go.dev/doc/go1.24 , https://pkg.go.dev/crypto/tls#Config |
| OpenSSL 3.5+ | Default groups prefer hybrid PQ KEM groups; default keyshares are `X25519MLKEM768` + `X25519` | An explicit groups list (`Groups`, `-groups`, `SSL_CTX_set1_groups_list`) replaces the default, so one without it drops it | Drop the override, or list `X25519MLKEM768` first | https://openssl-library.org/news/openssl-3.5-notes/ |
| nginx | `ssl_ecdh_curve auto;` uses the OpenSSL built-in list (hybrid on OpenSSL 3.5+) | `ssl_ecdh_curve` sets the server's curve list, so one without it drops it | `ssl_ecdh_curve X25519MLKEM768:X25519:prime256v1;` | https://nginx.org/en/docs/http/ngx_http_ssl_module.html#ssl_ecdh_curve |
| rustls | Available only with the aws-lc-rs provider | Another provider (for example ring) | Use the aws-lc-rs provider | https://docs.rs/crate/rustls/latest/source/src/manual/defaults.rs |
| Java | On by default from JDK 27 (JEP 527) | `jdk.tls.namedGroups` or `SSLParameters::setNamedGroups` without it; JDK below 27 | Remove the override or add `X25519MLKEM768`; LOW note: upgrade to JDK 27 | https://inside.java/2026/02/17/tls-post-quantum-hybrid-key-exchange/ , https://openjdk.org/jeps/527 |
| Node | Bundled OpenSSL 3.5.1 since 24.5.0 | Node below 24.5.0; explicit groups override | LOW note: upgrade to Node 24.5.0 or later | https://nodejs.org/en/blog/release/v24.5.0 |
| Python | Follows the linked OpenSSL (`ssl.OPENSSL_VERSION`) | Linked OpenSSL below 3.5; `SSLContext.set_groups` (3.15+) without it | LOW note: link OpenSSL 3.5+; add the group to `set_groups` | https://docs.python.org/3/library/ssl.html |
| OpenSSH | `mlkem768x25519-sha256` default since 10.0; `sntrup761x25519-sha512` default since 9.0 | A replacing `KexAlgorithms` list without them; `+`, `-`, `^` prefixes edit the default and keep them | Include `mlkem768x25519-sha256`; LOW note: upgrade below 10.0 | https://www.openssh.org/pq.html , https://www.openssh.org/txt/release-10.0 |
| AWS ALB | Console default policy is `ELBSecurityPolicy-TLS13-1-2-Res-PQ-2025-09`; CLI, CloudFormation, and CDK default is non-PQ `ELBSecurityPolicy-2016-08` | Non-PQ security policy on the listener | Select a `...-PQ-2025-09` policy such as `ELBSecurityPolicy-TLS13-1-2-Res-PQ-2025-09` | https://docs.aws.amazon.com/elasticloadbalancing/latest/application/describe-ssl-policies.html |
| GCP LB | On by default since October 2026 for client-to-LB connections | SSL policy `post-quantum-key-exchange` set to `DEFERRED` (off until October 2027) | Remove `DEFERRED` | https://docs.cloud.google.com/load-balancing/docs/post-quantum-tls |
| Azure Front Door | `Standard` key exchange policy includes `X25519MLKEM768` | A `Custom` policy without either hybrid group (`Enhanced` drops `X25519MLKEM768` but keeps `SecP256r1MLKEM768`) | Use `Standard` or `Enhanced`, or add a hybrid group to `Custom` | https://learn.microsoft.com/azure/frontdoor/tls-key-exchange-policy |

Specs: [FIPS 203](https://csrc.nist.gov/pubs/fips/203/final); hybrid TLS 1.3 key exchange is [RFC 10024](https://www.rfc-editor.org/rfc/rfc10024) (formerly draft-ietf-tls-ecdhe-mlkem).

#### Crypto agility

Assume key and algorithm rotation is near-term, not hypothetical. A missing header, envelope, or single selection point is not a YAGNI call.

- HIGH: persisted ciphertext, signatures, or tokens without a leading header (format version, algorithm ID, key ID). Metadata goes first so a reader dispatches before it parses, and old and new records coexist during a migration. A trailing or side-column algorithm marker is also a finding.
- HIGH: records encrypted directly under a long-lived master key (for example a KMS `Encrypt` call per record). Use envelope encryption: per-record data keys wrapped by a key-encryption key, so a KEK rotation re-wraps keys, not data.
- MEDIUM: the algorithm hard-coded at more than one call site (for example `aes.NewCipher` in several handlers). Select it in one place: config or one wrapper package.
- Long-lived data prefers larger symmetric margins: AES-256-GCM, SHA-384.

Sources: [NIST CSWP 39](https://csrc.nist.gov/pubs/cswp/39/upd1/considerations-for-achieving-crypto-agility/final), [NIST SP 800-57 Part 1](https://csrc.nist.gov/pubs/sp/800/57/pt1/r5/final), [NIST IR 8547](https://csrc.nist.gov/pubs/ir/8547/final).

#### Weak primitives

- HIGH: MD5 or SHA-1 for a security purpose (signatures, integrity of untrusted data, password hashing, token derivation). Exception: HMAC-SHA-1 is still approved; note it as LOW for migration.
- HIGH: DES, 3DES, RC4, Blowfish, or ECB mode for any data.
- HIGH: unauthenticated CBC or CTR (no MAC, or MAC-then-encrypt). Prefer an AEAD: AES-GCM, ChaCha20-Poly1305.
- HIGH: RSA or DH below 2048 bits; ECC below 256 bits.
- 256-bit ECC (P-256, X25519, Ed25519, secp256k1): HIGH when the protocol, peer, or platform supports a larger curve (P-384 or larger); LOW when it is the only option. Its effective strength may fall short of 128 bits. Hybrid PQ groups follow [Post-quantum key exchange](#post-quantum-key-exchange), not this bullet.
- HIGH: hand-rolled crypto (custom ciphers, padding, MAC constructions, or random number generators) where a vetted library exists.
- HIGH: a non-CSPRNG (`math/rand`, `Math.random`, `random`) for keys, tokens, nonces, or salts. Use `crypto/rand`, `crypto.getRandomValues`, `secrets`.
- HIGH: passwords stored with a fast hash, or with a KDF below these minimums: Argon2id m=19 MiB, t=2, p=1; scrypt N=2^17, r=8, p=1; bcrypt cost 10; PBKDF2-HMAC-SHA256 600,000 iterations.
- Not a finding: MD5 or SHA-1 as a non-security checksum, cache key, or content ID (for example git object IDs).

Sources: [OWASP Cryptographic Storage Cheat Sheet](https://cheatsheetseries.owasp.org/cheatsheets/Cryptographic_Storage_Cheat_Sheet.html), [OWASP Password Storage Cheat Sheet](https://cheatsheetseries.owasp.org/cheatsheets/Password_Storage_Cheat_Sheet.html), [NIST SP 800-131A](https://csrc.nist.gov/pubs/sp/800/131/a/r2/final).

#### TLS minimums

Applies to code (for example Go `tls.Config`) and to config (load balancer policies, nginx, Envoy, ingress). `review-infrastructure` points here.

- HIGH: TLS 1.0, 1.1, or any SSL version enabled (`MinVersion: tls.VersionTLS10`, `ssl_protocols TLSv1 ...`, a legacy load balancer policy). TLS 1.2 is the floor; prefer 1.3.
- HIGH: NULL, anonymous, EXPORT, RC4, or 3DES cipher suites allowed. Judge an alias (`HIGH`, `DEFAULT`) by its expansion: `openssl ciphers -v '<string>'`.
- HIGH: a database client connection that can fall back to plaintext: Postgres `sslmode` `disable`, `allow`, or `prefer`; MySQL `tls=false` or `preferred`; the same in a connection string or driver option.
- MEDIUM: database TLS without server verification (Postgres `sslmode=require`). Target is `verify-full`.
- HIGH: a load balancer or gateway terminates TLS and forwards plaintext to the backend, unless a mesh with mTLS covers that hop.
- Not a finding: Go `MinVersion` left zero. The default minimum is TLS 1.2.

Sources: [RFC 9325](https://www.rfc-editor.org/rfc/rfc9325) (BCP 195), [RFC 8996](https://www.rfc-editor.org/rfc/rfc8996), [PostgreSQL SSL modes](https://www.postgresql.org/docs/current/libpq-ssl.html#LIBPQ-SSL-PROTECTION).

#### Key management

- HIGH: key material stored with the data or backups it protects (same table, bucket, repo, or backup set). Only key IDs sit beside data.
- HIGH: production keys reachable from dev or test config. Each environment has its own key hierarchy.
- MEDIUM: no defined rotation, revocation, or destruction for a key the project owns, or no inventory of those keys. Record format belongs to [Crypto agility](#crypto-agility).

Sources: [NIST SP 800-57 Part 1](https://csrc.nist.gov/pubs/sp/800/57/pt1/r5/final), [OWASP Key Management Cheat Sheet](https://cheatsheetseries.owasp.org/cheatsheets/Key_Management_Cheat_Sheet.html).

### A05 — Injection

- SQL parameterization: are all queries parameterized (no string concatenation)?
- Policy/expression evaluation: are user-controlled inputs compiled/evaluated safely?
- Template rendering: is user input escaped in templates?
- Command execution: no shell injection vectors
- Insecure deserialization of untrusted input (gob, pickle, YAML with arbitrary types, polymorphic JSON)

#### Input limits and uploads

- MEDIUM: an upload whose type is trusted from the extension or client `Content-Type` instead of the content (magic bytes), or with no size cap.
- MEDIUM: no request body size limit (Go `http.MaxBytesReader`, a proxy `client_max_body_size`), or no nesting and array length limits on parsed input.
- MEDIUM: a JSON endpoint that accepts any `Content-Type`, or silently accepts unknown fields where the schema is closed (Go `DisallowUnknownFields`).

Sources: [OWASP File Upload Cheat Sheet](https://cheatsheetseries.owasp.org/cheatsheets/File_Upload_Cheat_Sheet.html), [OWASP API4:2023](https://owasp.org/API-Security/editions/2023/en/0xa4-unrestricted-resource-consumption/).

### A06 — Insecure Design

- Replay prevention: JTI tracking, nonce enforcement, idempotency keys
- TTL and expiration: are tokens/sessions time-bounded?
- Single points of failure: is a single URL, key, or config a hard dependency?
- Fail-open vs. fail-closed: what happens when a dependency is unavailable?

#### Security toggles

- MEDIUM: a feature flag or config value that disables or weakens a security control (auth bypass, verification off, rate limit off) without restricted write access, an audit trail, and review of changes.
- MEDIUM: a stale security toggle (fully rolled out, or never set) left in code. Remove it.

### A07 — Authentication Failures

- Unauthenticated endpoints: are any endpoints unintentionally open?
- Failed authentication tracking: lockout, logging, alerting
- Token validation: issuer, audience, expiration, algorithm pinning
- Session management: secure cookie flags, session fixation

#### Central authentication

- HIGH: authentication enforced per handler instead of centrally (middleware, interceptor, gateway) with default deny. Anonymous routes come from a reviewed allowlist.
- HIGH: a route the central check does not cover: registered before the middleware, on a separate mux or listener, or added to the anonymous allowlist in the same diff without stated review. A new route behind the central check is not a finding.
- HIGH: API keys or tokens in a URL query string. They land in logs, history, and `Referer`.
- MEDIUM: auth failure messages that reveal which part failed (unknown user vs. wrong password, locked account).

Source: [OWASP API2:2023](https://owasp.org/API-Security/editions/2023/en/0xa2-broken-authentication/).

#### Session lifecycle

- MEDIUM: sessions not invalidated server-side on logout, password change, or MFA reset (deleting the cookie is not invalidation).
- MEDIUM: no idle timeout and no absolute timeout.
- MEDIUM: sensitive operations (credential change, payment, account deletion) without step-up re-authentication.

Source: [OWASP Session Management Cheat Sheet](https://cheatsheetseries.owasp.org/cheatsheets/Session_Management_Cheat_Sheet.html).

### A08 — Software or Data Integrity Failures

- Unsigned data: are trust policies, configs, or artifacts integrity-verified?
- Origin verification: is the source of data/configs validated?
- CI/CD integrity: are build artifacts signed or checksummed?
- Update mechanisms: are updates verified before applying?

### A09 — Security Logging & Alerting Failures

- Audit events: are key security events captured?
- Request logging: are requests logged with sufficient context?
- Alerting: are anomalous patterns (failed auth spikes, privilege escalation) alertable?
- Log retention and accessibility
- Audit log structure and integrity: [review-observability § Security audit logs](../review-observability/reference.md#security-audit-logs)

### A10 — Mishandling of Exceptional Conditions

- Panic/crash paths: can unhandled errors crash the service?
- Silent error swallowing: are errors ignored without logging?
- Shutdown behavior: bounded context, in-flight request draining
- Fallback behavior: what happens when parsing, validation, or external calls fail?

#### Error responses

- MEDIUM: stack traces, debug output, framework default error pages, or raw internal error strings returned to clients in production. Return a generic body with a correlation ID; log the detail server-side.

Source: [OWASP Error Handling Cheat Sheet](https://cheatsheetseries.owasp.org/cheatsheets/Error_Handling_Cheat_Sheet.html).

---

## Automated Security Scanning

The following tools provide automated signal to complement manual STRIDE/OWASP review. They are run opportunistically; if unavailable, manual review proceeds without them.

- **[gosec](https://github.com/securego/gosec)**: AST+SSA security scanner with taint analysis. Run via `go run github.com/securego/gosec/v2/cmd/gosec@latest -fmt json -quiet ./...`. Detects hardcoded credentials, weak crypto, SQL injection, command injection, path traversal, SSRF, and XSS.
- **[govulncheck](https://pkg.go.dev/golang.org/x/vuln/cmd/govulncheck)**: Dependency vulnerability scanner backed by the Go vulnerability database (vuln.go.dev). Run via `go run golang.org/x/vuln/cmd/govulncheck@latest ./...`. Uses static analysis to report only vulnerabilities in functions the code actually calls.
