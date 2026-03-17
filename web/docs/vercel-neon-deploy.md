# MyFinance Web Deployment: Vercel + Neon

This is the recommended production stack for `web/`:

- App/API hosting: Vercel
- Database: Neon Postgres
- AI provider: OpenAI via server-side env vars only

## 1. Before you deploy

1. Rotate the current local `OPENAI_API_KEY` if it has ever been exposed outside your machine.
2. Create a Neon project and a production database.
3. Keep your Prisma schema as the source of truth.

## 2. Required production environment variables

Set these in Vercel for the production environment:

- `DATABASE_URL`
- `DIRECT_DATABASE_URL`
- `OPENAI_API_KEY`
- `OPENAI_MODEL`
- `APP_SECRET`

Recommended values:

- `OPENAI_MODEL=gpt-4.1-mini`
- `APP_SECRET` should be a random string at least 32 characters long

## 3. Vercel project settings

When creating the Vercel project:

- Root directory: `web`
- Install command: `npm install`
- Build command: `npm run build:vercel`
- Output setting: use the default Next.js output

`build:vercel` runs:

1. `prisma generate`
2. `prisma migrate deploy`
3. `next build`

That keeps the database schema aligned during deploys.

## 4. Neon database setup

Use the production connection strings from Neon like this:

- `DATABASE_URL`: pooled connection string from Neon (`-pooler` host)
- `DIRECT_DATABASE_URL`: direct non-pooled connection string from Neon

This is important for Prisma on Vercel:

- runtime app traffic should use the pooled URL
- Prisma migrations should use the direct URL

After the first successful deploy, verify the tables exist:

- `User`
- `Transaction`
- `Budget`
- `Goal`
- `AIInsight`
- `CoachMessage`

## 5. Health check

After deployment, verify:

- `https://YOUR_DOMAIN/api/health`

Expected healthy response:

```json
{
  "ok": true,
  "service": "myfinance-web",
  "checks": {
    "database": true,
    "ai": true
  }
}
```

If `database` is `false`, the app cannot reach Postgres.
If `ai` is `false`, the app is running but `OPENAI_API_KEY` is missing.

## 6. Neon connection strings

In Neon:

1. Copy the pooled connection string for `DATABASE_URL`
2. Disable connection pooling in the connection dialog
3. Copy the direct connection string for `DIRECT_DATABASE_URL`

You need both in Vercel.

## 7. iPhone app connection

In the iOS app AI Coach screen, set the coach endpoint to your deployed base URL:

```text
https://YOUR_DOMAIN
```

Do not include `/api/ai-chat`. The app already appends that route.

Examples:

- `https://myfinance-web.vercel.app`
- `https://api.myfinance.app`

## 8. Recommended domain structure

Best simple setup:

- Web app + API: `app.myfinance.app`

If you later separate marketing from app/API:

- App/API: `app.myfinance.app`
- Marketing site: `www.myfinance.app`

## 9. Post-deploy checks

Run these after the first production deploy:

1. Sign up a test user
2. Sign in
3. Add a transaction
4. Save a budget
5. Open AI Coach and send a test message
6. Confirm `/api/health` returns `ok: true`

## 10. Notes

- Vercel Hobby is fine for a private beta, but expect to move to Pro when usage becomes real.
- Keep OpenAI calls server-side only.
- Do not store OpenAI keys in the iOS app.
