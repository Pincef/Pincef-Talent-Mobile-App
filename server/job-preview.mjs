const DEFAULT_API = 'https://api.pinceftalentbridge.com/api';
const BRAND = 'Pincef TalentBridge';

export function sharedJobId(pathname) {
  return /^\/shared\/jobs\/([a-f\d]{24})\/?$/i.exec(pathname)?.[1] ?? null;
}

export function externalJobId(pathname) {
  return /^\/external-jobs\/([a-f\d]{24})\/?$/i.exec(pathname)?.[1] ?? null;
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
  const signUpLink = new URL('/', origin);
  signUpLink.hash = `/signup?returnTo=${encodeURIComponent(`/shared/jobs/${id}`)}`;
  const loginLink = new URL('/', origin);
  loginLink.hash = `/login?returnTo=${encodeURIComponent(`/shared/jobs/${id}`)}`;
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
</head><body><main><header><a href="/external-jobs">${BRAND}</a></header>
<h1>${e(title)}</h1>
<p>${e([company, location].filter(Boolean).join(' · '))}</p>
<div class="actions"><a class="apply" href="${e(signUpLink.href)}">Sign up to see how to apply</a><a href="${e(loginLink.href)}">Already have an account? Log in</a></div>
${job.isExternalListing ? '<p class="gate">Application instructions are available after you sign in.</p>' : ''}
<section><h2>Job description</h2><p>${e(description)}</p></section>
${list('Responsibilities', job.responsibilities)}
${list('Required skills', job.requiredSkills)}
${list('Benefits', job.benefits)}
</main></body></html>`;
}

function nice(value) {
  return text(value).replaceAll('_', ' ').replace(/\b\w/g, (letter) => letter.toUpperCase());
}

export function renderExternalDirectory(data, origin, filters = {}) {
  const jobs = Array.isArray(data.jobs) ? data.jobs : [];
  const page = Number(data.page) || 1;
  const totalPages = Number(data.totalPages) || 1;
  const params = new URLSearchParams();
  for (const key of ['search', 'location', 'employmentType', 'workplaceType']) {
    if (filters[key]) params.set(key, filters[key]);
  }
  const hrefForPage = (target) => {
    const query = new URLSearchParams(params);
    query.set('page', String(target));
    return `/external-jobs?${query.toString()}`;
  };
  const cards = jobs.map((job) => {
    const id = String(job._id || job.id || '');
    const title = text(job.title) || 'Job opportunity';
    const company = text(job.companyName || job.companyId?.name);
    const location = text(job.location);
    const skills = Array.isArray(job.requiredSkills) ? job.requiredSkills.map(text).filter(Boolean).slice(0, 5) : [];
    const description = text(job.description);
    return `<article class="job-card"><div class="eyebrow">${escapeHtml(nice(job.workplaceType || 'Work arrangement not specified'))} · ${escapeHtml(nice(job.employmentType || 'Job'))}</div><h2><a href="/external-jobs/${encodeURIComponent(id)}">${escapeHtml(title)}</a></h2><p class="company">${escapeHtml([company, location].filter(Boolean).join(' · '))}</p><p>${escapeHtml(description.length > 210 ? `${description.slice(0, 207)}…` : description)}</p><div class="chips">${skills.map((skill) => `<span>${escapeHtml(skill)}</span>`).join('')}</div><a class="view-link" href="/external-jobs/${encodeURIComponent(id)}">View job</a></article>`;
  }).join('');
  const queryLabel = filters.search || filters.location ? ` for ${[filters.search, filters.location].filter(Boolean).map(text).join(' in ')}` : '';
  const title = 'External Jobs';
  const description = `Browse ${data.total ?? jobs.length} external job listings${queryLabel} on Pincef TalentBridge. View roles, requirements, and locations. Sign in to see application instructions.`;
  const canonical = new URL('/external-jobs', origin).href;
  const e = escapeHtml;
  const option = (value, label, current) => `<option value="${e(value)}"${value === current ? ' selected' : ''}>${e(label)}</option>`;
  return `<!doctype html><html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>${BRAND} | ${title}</title><meta name="description" content="${e(description)}"><link rel="canonical" href="${e(canonical)}"><meta property="og:type" content="website"><meta property="og:site_name" content="${BRAND}"><meta property="og:title" content="${BRAND} | ${title}"><meta property="og:description" content="${e(description)}"><meta property="og:url" content="${e(canonical)}"><meta property="og:image" content="${e(absoluteImage(null, origin))}"><meta name="twitter:card" content="summary"><meta name="twitter:title" content="${BRAND} | ${title}"><meta name="twitter:description" content="${e(description)}"><style>
${styles()}
.directory{max-width:1120px}.intro{margin:26px 0}.filters{display:grid;grid-template-columns:2fr 1.3fr 1fr 1fr auto;gap:10px;padding:18px;background:#f7f8fa;border:1px solid #e4e8ef;border-radius:14px}.filters input,.filters select{min-width:0;padding:11px 12px;border:1px solid #d9deea;border-radius:8px;background:white;color:#1b2a4e;font:inherit}.filters button{border:0;border-radius:8px;background:#f18a32;color:#fff;padding:10px 16px;font:inherit;font-weight:700;cursor:pointer}.results{margin:18px 0;color:#617086}.grid{display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:15px}.job-card{padding:20px;border:1px solid #e4e8ef;border-radius:14px;background:#fff}.job-card h2{font-size:19px;margin:8px 0}.job-card h2 a{color:#1b2a4e;text-decoration:none}.job-card h2 a:hover{text-decoration:underline}.job-card p{color:#56647a}.eyebrow{font-size:11px;text-transform:uppercase;letter-spacing:.05em;color:#d76e17;font-weight:700}.company{font-weight:650}.chips{display:flex;gap:6px;flex-wrap:wrap;margin:12px 0}.chips span{font-size:11px;background:#edf1f6;border-radius:99px;padding:4px 9px}.view-link{font-weight:700;color:#1b2a4e}.pagination{display:flex;justify-content:center;gap:12px;margin:24px}.pagination a{padding:9px 14px;border:1px solid #d9deea;border-radius:8px;text-decoration:none}
@media(max-width:850px){.filters{grid-template-columns:1fr 1fr}.grid{grid-template-columns:1fr}}@media(max-width:520px){.filters{grid-template-columns:1fr}}
</style></head><body><main class="directory"><header><a href="/external-jobs">${BRAND}</a><nav><a href="/external-jobs">External jobs</a><a href="${e((() => { const u = new URL('/', origin); u.hash = '/login'; return u.href; })())}">Log in</a><a href="${e((() => { const u = new URL('/', origin); u.hash = '/signup'; return u.href; })())}">Sign up</a></nav></header><div class="intro"><h1>External jobs</h1><p>Browse public opportunities from employers. Sign in to see how to apply.</p></div><form class="filters" action="/external-jobs" method="get"><input name="search" value="${e(filters.search || '')}" placeholder="Job title or skill"><input name="location" value="${e(filters.location || '')}" placeholder="City or country"><select name="workplaceType">${option('', 'Any work arrangement', filters.workplaceType || '')}${option('remote', 'Remote', filters.workplaceType || '')}${option('hybrid', 'Hybrid', filters.workplaceType || '')}${option('on_site', 'On-site', filters.workplaceType || '')}</select><select name="employmentType">${option('', 'Any employment type', filters.employmentType || '')}${option('full_time', 'Full-time', filters.employmentType || '')}${option('part_time', 'Part-time', filters.employmentType || '')}${option('contract', 'Contract', filters.employmentType || '')}${option('internship', 'Internship', filters.employmentType || '')}</select><button type="submit">Search jobs</button></form><p class="results">${e(data.total ?? jobs.length)} jobs available</p>${jobs.length ? `<section class="grid">${cards}</section>` : '<section class="empty"><h2>No jobs found</h2><p>Try another title, skill, or location.</p></section>'}<div class="pagination">${page > 1 ? `<a href="${e(hrefForPage(page - 1))}">Previous</a>` : ''}<span>Page ${page} of ${totalPages}</span>${page < totalPages ? `<a href="${e(hrefForPage(page + 1))}">Next</a>` : ''}</div><footer>© ${new Date().getFullYear()} Pincef TalentBridge</footer></main></body></html>`;
}

function styles() {
  return 'body{margin:0;background:#f7f8fa;color:#1b2a4e;font:16px/1.6 system-ui,sans-serif}main{max-width:760px;margin:32px auto;padding:28px;background:white;border-radius:16px}h1,h2{line-height:1.25}a{color:#1b2a4e}header{display:flex;justify-content:space-between;gap:16px;font-weight:750}nav{display:flex;gap:16px;font-weight:600}footer{margin-top:30px;color:#65738a;font-size:12px}.apply{display:inline-block;background:#1b2a4e;color:white;padding:12px 20px;border-radius:8px;text-decoration:none}.actions{display:flex;flex-wrap:wrap;align-items:center;gap:14px}.gate{color:#63718a;font-size:13px}.empty{padding:36px;text-align:center;background:#fff;border:1px solid #e4e8ef;border-radius:14px}@media(max-width:800px){main{margin:12px;padding:20px}header{flex-direction:column}nav{flex-wrap:wrap}}';
}

export async function externalDirectoryResponse(request, options = {}) {
  const response = (body, status, headers = {}) => new Response(request.method === 'HEAD' ? null : body, {
    status, headers: { 'Content-Type': 'text/html; charset=utf-8', ...headers },
  });
  const url = new URL(request.url);
  const filters = Object.fromEntries(['search', 'location', 'employmentType', 'workplaceType'].map((key) => [key, (url.searchParams.get(key) || '').trim().slice(0, 120)]));
  const page = Math.min(10000, Math.max(1, Number(url.searchParams.get('page')) || 1));
  const query = new URLSearchParams({ page: String(page), limit: '24' });
  for (const [key, value] of Object.entries(filters)) if (value) query.set(key, value);
  const apiBase = (options.apiBase || DEFAULT_API).replace(/\/+$/, '');
  try {
    const result = await (options.fetchImpl || fetch)(`${apiBase}/jobs/external?${query.toString()}`, {
      headers: { Accept: 'application/json' }, signal: AbortSignal.timeout(8000),
    });
    if (!result.ok) throw new Error('Job API unavailable');
    const { data } = await result.json();
    if (!data || !Array.isArray(data.jobs)) throw new Error('Invalid external jobs response');
    return response(renderExternalDirectory(data, url.origin, filters), 200, { 'Cache-Control': 'public, max-age=60, s-maxage=60' });
  } catch {
    return response('<!doctype html><title>Jobs unavailable | Pincef TalentBridge</title><main><h1>External jobs are temporarily unavailable</h1><p>Please try again shortly.</p></main>', 503, { 'Cache-Control': 'no-store', 'Retry-After': '30' });
  }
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
