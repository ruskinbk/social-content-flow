# Social Content Flow

A multi-client social content planning and publishing dashboard. Frontend: static HTML/CSS/JS on GitHub Pages. Backend: Cloudflare Workers. Data/auth/storage: Supabase.

> **Implementation status:** the dashboard, Supabase schema, caption endpoint, scheduled-post polling and secure user-scoped API foundation are included. The six social publishing adapters are intentionally placeholders. Real publishing requires platform-specific OAuth, media upload, token storage/refresh and app review. Do not treat this starter as production-ready until those adapters and operational controls are completed.

## Repository structure

```text
frontend/                 GitHub Pages static app
  index.html
  assets/css/styles.css
  assets/js/app.js
worker/                   Cloudflare Worker API + cron trigger
  src/index.js
  src/platforms/index.js
  wrangler.toml
supabase/schema.sql       Database, RLS and private media bucket
.github/workflows/        GitHub Pages deployment
```

## 1. Supabase setup

1. Create a Supabase project.
2. Open **SQL Editor**, run `supabase/schema.sql`.
3. In **Authentication → URL Configuration**, add the GitHub Pages URL to Site URL / Redirect URLs.
4. Enable email OTP / magic-link authentication.
5. Copy the Project URL and anon/publishable key. In the app's Settings page, enter those public values and the deployed Worker URL.
6. The `social-media` bucket is private. This starter uploads media to it; production publishing adapters should create short-lived signed URLs or stream media to platforms where required.

Never put the Supabase service-role key in the frontend.

## 2. GitHub Pages deployment

1. Create a GitHub repository, e.g. `social-content-flow`.
2. Upload the contents of this project to the repository root (the `frontend` folder is the Pages publishing directory).
3. In **Settings → Pages**, choose **GitHub Actions**.
4. Add the workflow below as `.github/workflows/pages.yml`.
5. Push to `main`. The site will deploy to `https://YOUR-USERNAME.github.io/social-content-flow/`.
6. Add that exact URL to Supabase Auth redirect URLs.

## 3. Cloudflare Worker deployment

```bash
cd worker
npm install
npx wrangler login
npx wrangler secret put SUPABASE_URL
npx wrangler secret put SUPABASE_ANON_KEY
npx wrangler secret put SUPABASE_SERVICE_ROLE_KEY
npx wrangler secret put OPENAI_API_KEY
npx wrangler deploy
```

Set `APP_ORIGIN` in `worker/wrangler.toml` to your exact GitHub Pages origin. For production, replace wildcard CORS in `worker/src/index.js` with an allowlist matching that origin. Set `OPENAI_MODEL` as a normal Worker variable if desired.

The Worker cron runs every five minutes and checks for due posts. Confirm cron execution in Cloudflare dashboard/logs after deployment.

## 4. Frontend configuration

Open the deployed app → Settings:
- Supabase URL
- Supabase anon/publishable key
- Cloudflare Worker URL

Save, then reload. Use the email sign-in link to authenticate. Local demo mode keeps temporary data in browser memory and is not a multi-user database.

## 5. API endpoints

- `GET /health` — health check.
- `POST /api/captions` — authenticated AI caption generation. JSON: `{ "title": "...", "brief": "...", "platforms": ["instagram", "facebook"] }`.
- `POST /api/publish` — authenticated request to publish an existing owned post. JSON: `{ "post_id": "uuid" }`.

The browser sends a Supabase access token in the Authorization header. The Worker validates it with Supabase Auth and scopes manual publish requests to that user's post. Scheduled publishing uses the Worker service role and the post's owner ID.

## 6. Platform integration checklist

Implement each adapter in `worker/src/platforms/index.js` or split into individual files. For each provider:

1. Create a developer application and configure OAuth redirect URI.
2. Request only required scopes and complete app review / business verification as required.
3. Implement OAuth authorization-code exchange and refresh-token lifecycle.
4. Encrypt tokens at rest using a dedicated key-management/encryption design; do not expose tokens through client-readable tables.
5. Associate each connected social identity with an owner and optional client workspace.
6. Validate media type, dimensions, duration, size and platform-specific publishing constraints.
7. Implement upload/container creation, processing status polling and final publish call.
8. Persist provider post IDs, status, errors and retry metadata.
9. Test against provider sandbox/test accounts and verify duplicate prevention/idempotency.

Platform notes:
- **Facebook:** publish to Pages using Meta Graph API and Page permissions.
- **Instagram:** professional accounts and Meta publishing permissions; media must be accessible to Meta as required.
- **TikTok:** Content Posting API; app audit and user consent affect visibility/direct-post capability.
- **YouTube:** Google OAuth and resumable video upload through YouTube Data API; quota and channel authorization apply.
- **X:** API access/tier and media endpoint availability may involve cost and limits.
- **LinkedIn:** member or organization posting permissions; organization access requires appropriate authorization.

## 7. Production hardening before public launch

- Replace wildcard CORS with exact origin allowlist.
- Add rate limits, request-size limits, abuse monitoring and audit logs.
- Add OAuth callback endpoints and encrypted credential storage (do not store raw tokens in browser).
- Add idempotency keys, per-platform retry/backoff and partial-success status handling.
- Add signed upload/download URLs and retention controls.
- Add membership/roles and workspace access policies before inviting team members.
- Add timezone selection, scheduling conflict handling and token-expiry alerts.
- Add deletion/export flows and privacy policy / terms.
- Validate every user-supplied media URL and never fetch arbitrary URLs without SSRF protection.

## 8. Current limitations

The starter UI supports creating drafts, workspaces, uploading media, and storing post records when Supabase is configured. AI captions work after the Worker has an OpenAI API key. The account screen currently explains connection requirements; OAuth account linking is not yet implemented. The platform adapter functions intentionally return clear configuration errors until each API flow is implemented. The cron scheduler is a baseline and needs idempotent queue/locking before high-volume use.
