# Resume
My resume, hosted at https://rogier.lommers.org/.

# Local Development

Run the site locally from any working directory:

```bash
./run.sh
```

The server starts on `http://localhost:8080` and serves files from `src/assets`. Set `ADDRESS` to override the listen address.
Set `ACCESS_LOGS=true` to enable request access logs. The default is `false`; only the exact value `true` enables them. Each access log includes the method, path, status, duration, response size, client IP, host, HTTP protocol, user agent, and referrer. Query strings are intentionally omitted because they may contain sensitive values.

The analytics dashboard at `/visits` is always available. The app assumes incoming requests are already authenticated and performs no credential, header, or session checks. There is no login form, logout endpoint, or session cookie; `VISITS_USERNAME` and `VISITS_TOKEN` are no longer used. Enforce authentication upstream (for example, at a reverse proxy) and restrict direct access to the app port to prevent bypassing it. Protect both `/visits` and `/visits.css` upstream, and use HTTPS to protect analytics data in transit. The dashboard shows totals, unique IPs, daily visits, top paths, referrers and user agents for the current and previous six UTC calendar days, a 30-day daily visits graph, and the latest 1,000 requests. The dashboard excludes `/visits`, paths under `/visits/`, `/visits.css`, `/favicon.ico`, `/healthz`, and responses with an HTTP 404 status from its request counts. Set `RECORD_404_VISITS=true` to include 404 responses. Query strings are omitted.

Behind Caddy, visits and access logs use the first IP address in `X-Forwarded-For`, falling back to the direct network peer if it is missing or invalid. Caddy's `reverse_proxy` sends this header by default, so the example Caddyfile needs no change or additional configuration. The app does not verify who sent the header: anyone who can connect directly to the app port can spoof their recorded IP, so restrict direct access if accurate analytics matter. Existing stored visits retain their previous IP values; only new requests use the forwarded address.

Visits use bounded in-memory storage by default and reset whenever the server restarts. Set `VISITS_DB_PATH` to a SQLite database file (for example, `/data/visits.db`) to persist visits across restarts. The parent directory must already exist and be writable by the server user; mount it as a persistent volume when running the container. SQLite retains the latest 30 UTC calendar days and automatically creates its schema and indexes. Unset `VISITS_DB_PATH` to switch back to in-memory storage without changing or deleting the database file.

# Build

Build the Linux binary used in the container image:

```bash
CGO_ENABLED=0 GOOS=linux GOARCH=amd64 go build -trimpath -ldflags="-s -w" -o ./bin/resume ./src/*.go
```

Build the binary and a local `rogierlommers/resume:local` Docker image. Nothing is pushed; only CI publishes images:

```bash
./build.sh
```

To build only the image, run `docker build -t rogierlommers/resume:local .`. The Docker build requires `bin/resume` to exist.

# Tests

Run the Go tests:

```bash
go test -race ./...
```

The health endpoint is available at `/healthz` and returns `ok` when the server is running.

# Deployment

Every push to `main` builds, tests and smoke-tests the image, then publishes `rogierlommers/resume:1.0.<run number>` and `rogierlommers/resume:latest` to Docker Hub. The `1.0.<run number>` tag only goes up. The pipeline does not deploy anything itself: What's Up Docker on the server sees each new `1.0.x` tag, sends an email about it, and the update is then applied from the WUD UI. CI needs only the `DOCKERHUB_USERNAME` and `DOCKERHUB_TOKEN` secrets.

# build status badges

[![Build and push image](https://github.com/rogierlommers/resume/actions/workflows/docker-image.yml/badge.svg)](https://github.com/rogierlommers/resume/actions/workflows/docker-image.yml)
