---
title: Password-backed login uses opaque server-side sessions
date: 2026-10-29
last_updated: 2026-12-05
category: best-practices
module: visits authentication
problem_type: best_practice
component: authentication
severity: high
applies_when:
  - Changing authentication for the visits dashboard
  - Adding session cookies backed by VISITS_TOKEN
tags: [authentication, sessions, cookies, password-security]
---

# Password-backed login uses opaque server-side sessions

## Context

The pending local change removes application-level authentication from `/visits` at the user's request. Incoming requests are assumed to be authenticated upstream; the app does not validate that assumption. `VISITS_USERNAME`, `VISITS_TOKEN`, login/logout handlers, session storage, and the sign-out control are no longer used. See `readme.md` for the current deployment contract. The password-session guidance below is historical, not a requirement to reintroduce authentication.

Previously, `VISITS_TOKEN` was a human-entered password as well as an environment secret. Deriving a stateless signed-session key directly from that value would let anyone who obtained a cookie test password guesses offline against its signature. A stolen cookie should grant no more than its bounded session lifetime.

The former dashboard required both `VISITS_USERNAME` and `VISITS_TOKEN` and compared hashes of both submitted values in constant time with the same error for every mismatch, so the response did not reveal which credential was correct.

## Historical Guidance

Create session identifiers with `crypto/rand`, return the opaque identifier in the cookie, and retain only its SHA-256 hash in server memory. Validate the cookie through that server-side map rather than through a password-derived signature.

The former visits session had a 12-hour absolute expiry, was removed on sign-out, was lost on restart, and used `HttpOnly` and `SameSite=Strict`. It received `Secure` when Go handled TLS directly or the reverse proxy supplied `X-Forwarded-Proto: https`. Session storage was capped so repeated successful logins could not grow memory without a bound.

## Why This Matters

An opaque random identifier contains no verifier for the configured password. Stealing one still requires incident response, but it does not create an offline password oracle and it stops working at expiry, sign-out, server restart, or eviction. Keeping only a hash server-side also avoids retaining usable cookie values in process state.

## When to Apply

- When changing cookie generation or session validation.
- When considering stateless sessions derived from `VISITS_TOKEN`.
- When moving sessions to shared persistence for multiple server replicas.

## Examples

If password-backed application sessions are reintroduced, test a wrong username, a wrong password, missing configuration, successful login, cookie attributes, absolute expiry, sign-out invalidation, and the session-count bound.

For the current upstream-authenticated model, regression tests instead verify that a plain dashboard request succeeds without a redirect or cookie, obsolete credentials and invalid session cookies do not gate access, and removed login/logout routes return 404. Keep HTML escaping and `Cache-Control: no-store` independently of authentication. Restrict direct app access upstream: removing a login handler is not evidence that a reverse proxy actually enforces authentication.

## Related

- `src/main.go` registers the dashboard without authentication routes.
- `src/visits.go` renders the dashboard without credential or session checks.
- `src/visits_test.go` covers authentication-free access, escaping, and removed routes.
- `readme.md` documents the upstream authentication and HTTPS requirements.
