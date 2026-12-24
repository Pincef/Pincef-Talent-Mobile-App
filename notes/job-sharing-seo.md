# Job sharing and SEO

Published jobs are shared at `/shared/jobs/<job-id>`. The hosting layer
fetches the public job API and returns HTML with a title of
`Pincef TalentBridge | <job title>`, a job-specific description, canonical
URL, Open Graph tags and X/Twitter card tags. The page links to the existing
Flutter job experience. Existing hash links continue to work.

## Deployment

Deploy the web project using the included Cloudflare Workers, Netlify or
Vercel configuration. The preview handler must run on the same public origin
used in shared links. A static-only deployment cannot serve dynamic previews.

Set `API_BASE_URL` in the hosting runtime environment to the API base including
`/api` if it differs from `https://api.pinceftalentbridge.com/api`.
For Cloudflare, configure it as a Worker variable. Set the optional
`JOB_PREVIEW_IMAGE_URL` runtime variable to an absolute public branded image
URL. Otherwise the bundled 512px app icon is used.

For native Flutter builds, set `--dart-define=SHARE_BASE_URL=https://your-web-host`
when the public web origin differs from the default
`https://pinceftalentbridge.com`. Web builds use the current origin.

The API LinkedIn publisher also uses the path-based URL and branded article
title. Deploy its change with the web hosting changes. Existing LinkedIn posts
and cached social previews may retain their previous metadata.

## Verification

Run `node --test test/job-preview.test.mjs` for the preview tests and
`flutter test test/shared_job_url_test.dart` for link generation. After
deployment, open a published job's shared URL and inspect its HTML source.
Use the social platform's preview inspector to refresh cached previews.
