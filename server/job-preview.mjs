const DEFAULT_API = 'https://api.pinceftalentbridge.com/api';
const BRAND = 'Pincef TalentBridge';

export function sharedJobId(pathname) {
  return /^\/shared\/jobs\/([a-f\d]{24})\/?$/i.exec(pathname)?.[1] ?? null;
}

function text(value) {
  if (typeof value !== 'string') return '';
  return value.replace(/<[^>]*>/g, ' ')
    .replace(/&nbsp;/gi, ' ').replace(/&amp;/gi, '&')
    .replace(/&quot;/gi, '"').replace(/&#39;|&apos;/gi, "'")
    .replace(/\s+/g, ' ').trim();
}

function escapeHtml(value) {
  return String(value).replace(/[&<>"']/g, char => ({
    '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;',
  })[char]);
}

function absoluteImage(value, origin) {
  try {
    const url = new URL(value || '/icons/Icon-512.png', origin);
    if (url.protocol === 'https:' || url.protocol === 'http:') return url.href;
  } catch { /* Use the bundled brand icon. */ }
  return new URL('/icons/Icon-512.png', origin).href;
}

export function renderJobPreview(job, id, origin, imageUrl) {
  const title = text(job.title) || 'Job opportunity';
  const company = text(job.companyId?.name || job.companyName);
  const location = text(job.location);
  const description = text(job.description);
  const pageTitle = `${BRAND} | ${title}`;
  const summary = [
    `${title}${company ? ` at ${company}` : ''}${location ? ` in ${location}` : ''}.`,
    description,
  ].filter(Boolean).join(' ');
  const metaDescription = summary.length > 160
    ? summary.slice(0, 157).replace(/\s+\S*$/, '') + '…' : summary;
  const canonical = new URL(`/shared/jobs/${id}`, origin).href;
  const appLink = new URL('/', origin);
  appLink.hash = `/shared/jobs/${id}`;
  const image = absoluteImage(imageUrl, origin);
  const e = escapeHtml;
  const list = (heading, items) => {
    const values = Array.isArray(items) ? items.map(text).filter(Boolean) : [];
    return values.length ? `<section><h2>${e(heading)}</h2><ul>${values.map(v => `<li>${e(v)}</li>`).join('')}</ul></section>` : '';
  };
  return `<!doctype html>
<html lang="en"><head><meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>${e(pageTitle)}</title>
<meta name="description" content="${e(metaDescription)}">
<link rel="canonical" href="${e(canonical)}">
<meta property="og:type" content="website">
<meta property="og:site_name" content="${BRAND}">
<meta property="og:title" content="${e(pageTitle)}">
<meta property="og:description" content="${e(metaDescription)}">
<meta property="og:url" content="${e(canonical)}">
<meta property="og:image" content="${e(image)}">
<meta name="twitter:card" content="summary">
<meta name="twitter:title" content="${e(pageTitle)}">
<meta name="twitter:description" content="${e(metaDescription)}">
<meta name="twitter:image" content="${e(image)}">
<style>body{margin:0;background:#f7f8fa;color:#1b2a4e;font:16px/1.6 system-ui,sans-serif}main{max-width:760px;margin:32px auto;padding:28px;background:white;border-radius:16px}h1,h2{line-height:1.25}a{color:#1b2a4e}.apply{display:inline-block;background:#1b2a4e;color:white;padding:12px 20px;border-radius:8px;text-decoration:none}header{font-weight:700}section{margin:24px 0}@media(max-width:800px){main{margin:12px;padding:20px}}</style>
</head><body><main><header>${BRAND}</header>
<h1>${e(title)}</h1>
<p>${e([company, location].filter(Boolean).join(' · '))}</p>
<a class="apply" href="${e(appLink.href)}">View and apply on ${BRAND}</a>
<section><h2>Job description</h2><p>${e(description)}</p></section>
${list('Responsibilities', job.responsibilities)}
${list('Required skills', job.requiredSkills)}
${list('Benefits', job.benefits)}
</main></body></html>`;
}

export async function jobPreviewResponse(request, id, options = {}) {
  const response = (body, status, headers = {}) => new Response(
    request.method === 'HEAD' ? null : body,
    { status, headers: { 'Content-Type': 'text/html; charset=utf-8', ...headers } },
  );
  if (!/^[a-f\d]{24}$/i.test(id)) return response('Job not found', 404);
  const apiBase = (options.apiBase || DEFAULT_API).replace(/\/+$/, '');
  try {
    const result = await (options.fetchImpl || fetch)(`${apiBase}/jobs/public/${id}`, {
      headers: { Accept: 'application/json' },
      signal: AbortSignal.timeout(8000),
    });
    if (result.status === 404 || result.status === 400) {
      return response('<!doctype html><title>Job unavailable | Pincef TalentBridge</title><h1>Job unavailable</h1>', 404, {
        'X-Robots-Tag': 'noindex', 'Cache-Control': 'no-store',
      });
    }
    if (!result.ok) throw new Error('Job API unavailable');
    const { data: job } = await result.json();
    if (!job || job.status !== 'published' || !text(job.title)) throw new Error('Invalid job response');
    return response(renderJobPreview(job, id, new URL(request.url).origin, options.imageUrl), 200, {
      'Cache-Control': 'public, max-age=60, s-maxage=60',
    });
  } catch {
    return response('<!doctype html><title>Temporarily unavailable | Pincef TalentBridge</title><h1>Please try again shortly</h1>', 503, {
      'Cache-Control': 'no-store', 'Retry-After': '30',
    });
  }
}
