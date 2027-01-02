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
    return values.length ? `<section class="content-section"><h2>${e(heading)}</h2><ul>${values.map(v => `<li>${e(v)}</li>`).join('')}</ul></section>` : '';
  };
  const work = nice(job.workplaceType || 'Work arrangement not specified');
  const employment = nice(job.employmentType || 'Job');
  const skills = Array.isArray(job.requiredSkills) ? job.requiredSkills.map(text).filter(Boolean) : [];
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
</head><body class="job-page"><header class="site-header"><a class="brand" href="/external-jobs"><span class="brand-mark">TB</span><span>${BRAND}<small>Recruitment, connected.</small></span></a><nav><a href="/external-jobs">External jobs</a><a class="nav-login" href="${e(loginLink.href)}">Log in</a><a class="nav-signup" href="${e(signUpLink.href)}">Create account</a></nav></header>
<main class="page-shell"><a class="back-link" href="/external-jobs"><span aria-hidden="true">←</span> Browse external jobs</a><div class="job-layout"><article class="job-main"><section class="job-hero"><div class="eyebrow"><span class="status-dot"></span> OPEN OPPORTUNITY</div><h1>${e(title)}</h1><p class="job-company">${e(company || 'Employer listing')}</p><div class="job-meta"><span><b aria-hidden="true">⌖</b>${e(location || 'Location not specified')}</span><span>${e(work)}</span><span>${e(employment)}</span></div>${skills.length ? `<div class="chips hero-chips">${skills.slice(0, 6).map(skill => `<span>${e(skill)}</span>`).join('')}</div>` : ''}</section>
<section class="content-section description-section"><div class="section-heading"><span class="section-icon">01</span><div><div class="eyebrow">THE OPPORTUNITY</div><h2>About this role</h2></div></div><p class="description-text">${e(description)}</p></section>
${list('Responsibilities', job.responsibilities)}
${list('Required skills', job.requiredSkills)}
${list('Benefits', job.benefits)}
</article><aside class="apply-card"><div class="apply-card-top"><span class="apply-icon" aria-hidden="true">↗</span><span class="secure-label"><span></span> APPLICATION ACCESS</span></div><h2>Ready to take the next step?</h2><p>Sign in to view the employer’s application instructions and continue with this opportunity.</p><a class="primary-button" href="${e(signUpLink.href)}">Sign up to apply <span aria-hidden="true">→</span></a><a class="secondary-link" href="${e(loginLink.href)}">Already have an account? Log in</a><div class="privacy-note"><span aria-hidden="true">▣</span><span>Your application details are shared after sign in.</span></div></aside></div><footer class="site-footer"><a class="brand footer-brand" href="/external-jobs"><span class="brand-mark">TB</span><span>${BRAND}</span></a><span>Connecting people with opportunity.</span></footer></main></body></html>`;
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
    return `<article class="job-card"><div class="card-top"><span class="job-type"><i></i>${escapeHtml(nice(job.workplaceType || 'Open role'))}</span><span class="briefcase" aria-hidden="true">↗</span></div><h2><a href="/external-jobs/${encodeURIComponent(id)}">${escapeHtml(title)}</a></h2><p class="company">${escapeHtml(company || 'Employer listing')}</p><div class="card-location"><span aria-hidden="true">⌖</span>${escapeHtml(location || 'Location not specified')}<span class="meta-divider">·</span>${escapeHtml(nice(job.employmentType || 'Job'))}</div><p class="card-description">${escapeHtml(description.length > 210 ? `${description.slice(0, 207)}…` : description)}</p>${skills.length ? `<div class="chips">${skills.map((skill) => `<span>${escapeHtml(skill)}</span>`).join('')}</div>` : '<div class="chips"><span>View role requirements</span></div>'}<div class="card-footer"><span class="apply-locked"><span aria-hidden="true">▣</span> Apply details after sign in</span><a class="view-link" href="/external-jobs/${encodeURIComponent(id)}">View role <span aria-hidden="true">→</span></a></div></article>`;
  }).join('');
  const queryLabel = filters.search || filters.location ? ` for ${[filters.search, filters.location].filter(Boolean).map(text).join(' in ')}` : '';
  const title = 'External Jobs';
  const description = `Browse ${data.total ?? jobs.length} external job listings${queryLabel} on Pincef TalentBridge. Explore roles, skills, work arrangements, and locations. Sign in to see application instructions.`;
  const canonical = new URL('/external-jobs', origin).href;
  const e = escapeHtml;
  const option = (value, label, current) => `<option value="${e(value)}"${value === current ? ' selected' : ''}>${e(label)}</option>`;
  const loginLink = new URL('/', origin);
  loginLink.hash = '/login';
  const signUpLink = new URL('/', origin);
  signUpLink.hash = '/signup';
  const total = Number(data.total) || jobs.length;
  return `<!doctype html><html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>${BRAND} | ${title}</title><meta name="description" content="${e(description)}"><link rel="canonical" href="${e(canonical)}"><meta property="og:type" content="website"><meta property="og:site_name" content="${BRAND}"><meta property="og:title" content="${BRAND} | ${title}"><meta property="og:description" content="${e(description)}"><meta property="og:url" content="${e(canonical)}"><meta property="og:image" content="${e(absoluteImage(null, origin))}"><meta name="twitter:card" content="summary"><meta name="twitter:title" content="${BRAND} | ${title}"><meta name="twitter:description" content="${e(description)}"><style>${styles()}</style></head><body class="directory-page"><header class="site-header"><a class="brand" href="/external-jobs"><span class="brand-mark">TB</span><span>${BRAND}<small>Recruitment, connected.</small></span></a><nav><a class="active" href="/external-jobs">Find jobs</a><a class="nav-login" href="${e(loginLink.href)}">Log in</a><a class="nav-signup" href="${e(signUpLink.href)}">Create account</a></nav></header><main class="directory-shell"><section class="directory-hero"><div class="hero-copy"><div class="hero-kicker"><span></span> OPPORTUNITY STARTS HERE</div><h1>Find your next<br><em>great role.</em></h1><p>Explore open roles from employers across the TalentBridge network. Find a role that fits your skills and take your next step with confidence.</p><div class="hero-proof"><span class="proof-icon">✦</span><span><strong>${e(total)}</strong> open external ${total === 1 ? 'role' : 'roles'}<small>New opportunities from across the network</small></span></div></div><div class="hero-art" aria-hidden="true"><div class="art-orbit orbit-one"></div><div class="art-orbit orbit-two"></div><div class="art-card art-card-main"><span class="art-card-mark">TB</span><span class="art-card-line line-wide"></span><span class="art-card-line"></span><span class="art-card-line line-short"></span></div><div class="art-card art-card-small"><span class="art-spark">✦</span><span>YOUR NEXT MOVE</span></div><div class="art-sparkle sparkle-one">✦</div><div class="art-sparkle sparkle-two">✦</div></div></section><section class="search-panel"><div class="search-heading"><div><div class="eyebrow">YOUR SEARCH STARTS HERE</div><h2>Explore opportunities</h2></div><span class="search-step">01 <i>/</i> 04</span></div><form class="filters" action="/external-jobs" method="get"><label><span>Role or skill</span><input name="search" value="${e(filters.search || '')}" placeholder="e.g. Product Designer"></label><label><span>Location</span><input name="location" value="${e(filters.location || '')}" placeholder="City or country"></label><label><span>Work style</span><select name="workplaceType">${option('', 'Any arrangement', filters.workplaceType || '')}${option('remote', 'Remote', filters.workplaceType || '')}${option('hybrid', 'Hybrid', filters.workplaceType || '')}${option('on_site', 'On-site', filters.workplaceType || '')}</select></label><label><span>Employment</span><select name="employmentType">${option('', 'Any type', filters.employmentType || '')}${option('full_time', 'Full-time', filters.employmentType || '')}${option('part_time', 'Part-time', filters.employmentType || '')}${option('contract', 'Contract', filters.employmentType || '')}${option('internship', 'Internship', filters.employmentType || '')}</select></label><button type="submit"><span aria-hidden="true">⌕</span> Search roles</button></form></section><section class="results-section"><div class="results-heading"><div><div class="eyebrow">CURATED OPPORTUNITIES</div><h2>Open positions <span class="result-count">${e(total)}</span></h2></div><span class="page-label">Page ${page} of ${totalPages}</span></div>${jobs.length ? `<div class="job-grid">${cards}</div>` : '<section class="empty"><span class="empty-mark">⌕</span><h2>No roles found</h2><p>Try a different title, skill, or location to widen your search.</p><a href="/external-jobs">Clear search <span aria-hidden="true">→</span></a></section>'}<div class="pagination">${page > 1 ? `<a href="${e(hrefForPage(page - 1))}"><span aria-hidden="true">←</span> Previous</a>` : '<span></span>'}<span class="pagination-current">${page} <i>of</i> ${totalPages}</span>${page < totalPages ? `<a href="${e(hrefForPage(page + 1))}">Next <span aria-hidden="true">→</span></a>` : '<span></span>'}</div></section><section class="join-banner"><span class="join-star">✦</span><div><div class="eyebrow">MAKE YOUR NEXT MOVE</div><h2>One profile. More possibilities.</h2><p>Join TalentBridge to unlock application steps and move forward with roles that fit.</p></div><a class="primary-button" href="${e(signUpLink.href)}">Create your free account <span aria-hidden="true">→</span></a></section><footer class="site-footer"><a class="brand footer-brand" href="/external-jobs"><span class="brand-mark">TB</span><span>${BRAND}</span></a><span>Connecting people with opportunity.</span></footer></main></body></html>`;
}

function styles() {
  return `
:root{color-scheme:light;--navy:#1b2a4e;--navy-deep:#111d3b;--orange:#f5821f;--orange-soft:#fff2e7;--ink:#202b43;--muted:#68758c;--line:#e4e8ef;--surface:#fff;--canvas:#f5f6fa;--green:#1c9a69;--shadow:0 16px 45px rgba(20,35,68,.08)}
*{box-sizing:border-box}html{scroll-behavior:smooth}body{margin:0;background:var(--canvas);color:var(--ink);font:15px/1.6 Inter,Manrope,-apple-system,BlinkMacSystemFont,"Segoe UI",sans-serif;-webkit-font-smoothing:antialiased}a{color:inherit}button,input,select{font:inherit}a:focus-visible,button:focus-visible,input:focus-visible,select:focus-visible{outline:3px solid rgba(245,130,31,.4);outline-offset:3px}.site-header{height:78px;padding:0 max(32px,calc((100vw - 1180px)/2));display:flex;align-items:center;justify-content:space-between;gap:22px;background:rgba(255,255,255,.96);border-bottom:1px solid rgba(223,228,237,.8);position:relative;z-index:2}.brand{display:flex;align-items:center;gap:11px;text-decoration:none;color:var(--navy);font-size:15px;font-weight:850;letter-spacing:-.025em}.brand small{display:block;color:#8b94a5;font-size:9px;font-weight:650;letter-spacing:.08em;text-transform:uppercase;line-height:1.3}.brand-mark{width:39px;height:39px;border-radius:12px;display:grid;place-items:center;background:var(--navy);color:#fff;font-size:12px;font-weight:850;letter-spacing:-.06em;box-shadow:0 5px 12px rgba(27,42,78,.18);position:relative}.brand-mark:after{content:"";position:absolute;right:5px;top:5px;width:6px;height:6px;border-radius:50%;background:var(--orange)}nav{display:flex;align-items:center;gap:25px;font-size:12px;font-weight:750;color:#56627a}nav a{text-decoration:none;transition:color .18s ease}nav a:hover,nav .active{color:var(--orange)}nav .nav-login{color:var(--navy)}nav .nav-signup{padding:10px 15px;background:var(--navy);border-radius:9px;color:#fff;box-shadow:0 5px 12px rgba(27,42,78,.13)}nav .nav-signup:hover{background:#293c68;color:#fff}.directory-shell,.page-shell{width:min(1180px,calc(100% - 48px));margin:0 auto}.directory-hero{min-height:340px;margin:34px 0 0;padding:44px 58px;position:relative;overflow:hidden;border-radius:22px;background:radial-gradient(circle at 76% 22%,rgba(245,130,31,.16),transparent 25%),linear-gradient(118deg,var(--navy-deep),#1b2a4e 68%,#263c6b);box-shadow:0 20px 48px rgba(19,31,61,.18);display:flex;align-items:center}.directory-hero:before{content:"";position:absolute;left:0;top:38px;bottom:38px;width:4px;border-radius:0 4px 4px 0;background:var(--orange)}.hero-copy{position:relative;z-index:1;max-width:570px}.hero-kicker{display:flex;align-items:center;gap:9px;color:#ffbb80;font-size:9px;font-weight:850;letter-spacing:.18em}.hero-kicker span{width:7px;height:7px;border-radius:50%;background:var(--orange);box-shadow:0 0 0 5px rgba(245,130,31,.14)}.directory-hero h1{margin:17px 0 10px;color:#fff;font-size:clamp(36px,5vw,54px);line-height:1.04;letter-spacing:-.055em;font-weight:850}.directory-hero h1 em{font-style:normal;color:#ffad65}.directory-hero .hero-copy>p{max-width:475px;margin:0;color:#d1d8e7;font-size:13px;line-height:1.75}.hero-proof{margin-top:24px;display:flex;align-items:center;gap:10px;color:#fff;font-size:12px;font-weight:700}.proof-icon{width:31px;height:31px;display:grid;place-items:center;border:1px solid rgba(255,255,255,.18);border-radius:10px;color:#ffad65}.hero-proof strong{color:#ffad65}.hero-proof small{display:block;color:#aeb9ce;font-size:9px;font-weight:550}.hero-art{position:absolute;right:72px;top:28px;width:330px;height:280px}.art-orbit{position:absolute;border:1px solid rgba(255,255,255,.12);border-radius:50%;transform:rotate(-23deg)}.orbit-one{width:280px;height:180px;right:4px;top:43px}.orbit-two{width:210px;height:260px;right:34px;top:0}.art-card{position:absolute;border:1px solid rgba(255,255,255,.22);background:linear-gradient(145deg,rgba(255,255,255,.16),rgba(255,255,255,.07));backdrop-filter:blur(8px);box-shadow:0 18px 38px rgba(4,11,27,.2);border-radius:17px}.art-card-main{width:170px;height:190px;right:82px;top:41px;padding:22px;transform:rotate(5deg)}.art-card-mark{width:33px;height:33px;display:grid;place-items:center;border-radius:10px;background:var(--orange);font-size:10px;font-weight:850;color:#fff}.art-card-line{display:block;height:7px;width:74%;margin-top:13px;border-radius:9px;background:rgba(255,255,255,.55)}.line-wide{width:91%;height:9px;margin-top:21px}.line-short{width:48%;background:rgba(255,255,255,.25)}.art-card-small{right:0;bottom:38px;width:145px;padding:13px 14px;color:#fff;font-size:8px;letter-spacing:.1em;transform:rotate(-6deg)}.art-spark{display:inline-grid;place-items:center;width:22px;height:22px;margin-right:8px;border-radius:7px;background:var(--orange);font-size:12px}.art-sparkle{position:absolute;color:#ffad65;font-size:19px}.sparkle-one{top:13px;right:81px}.sparkle-two{bottom:43px;left:19px;font-size:13px}.search-panel{position:relative;z-index:1;margin:-26px 20px 0;padding:23px 26px 26px;background:#fff;border:1px solid rgba(225,229,237,.9);border-radius:16px;box-shadow:0 18px 42px rgba(22,36,67,.1)}.search-heading{display:flex;align-items:center;justify-content:space-between;margin-bottom:14px}.eyebrow{color:#db741e;font-size:10px;font-weight:850;letter-spacing:.17em}.search-heading h2{margin:3px 0 0;color:var(--navy);font-size:18px;letter-spacing:-.03em}.search-step{color:#98a1b1;font-size:10px;font-weight:750;letter-spacing:.1em}.search-step i{color:var(--orange);font-style:normal}.filters{display:grid;grid-template-columns:1.55fr 1.15fr 1fr 1fr auto;align-items:end;gap:10px}.filters label{display:block;min-width:0}.filters label>span{display:block;margin:0 0 5px 2px;color:#707c91;font-size:11px;font-weight:750}.filters input,.filters select{width:100%;height:43px;padding:0 12px;border:1px solid #e0e5ed;border-radius:8px;background:#fbfcfe;color:var(--navy);font-size:13px;transition:border-color .18s,box-shadow .18s}.filters input::placeholder{color:#9da6b5}.filters input:focus,.filters select:focus{border-color:var(--orange);box-shadow:0 0 0 3px rgba(245,130,31,.1);outline:0}.filters button{height:43px;padding:0 16px;border:0;border-radius:8px;background:var(--orange);color:white;font-size:11px;font-weight:800;white-space:nowrap;cursor:pointer;box-shadow:0 5px 11px rgba(245,130,31,.18);transition:background .18s,transform .18s}.filters button:hover{background:#e87212;transform:translateY(-1px)}.filters button span{margin-right:5px;font-size:15px}.results-section{padding:31px 20px 0}.results-heading{display:flex;align-items:end;justify-content:space-between;margin-bottom:17px}.results-heading h2{margin:2px 0 0;color:var(--navy);font-size:23px;letter-spacing:-.045em}.result-count{display:inline-grid;place-items:center;min-width:27px;height:24px;margin-left:5px;padding:0 7px;border-radius:7px;background:var(--orange-soft);color:#d76e17;font-size:11px;vertical-align:middle}.page-label{color:#7d8799;font-size:10px;font-weight:650}.job-grid{display:grid;grid-template-columns:repeat(3,minmax(0,1fr));gap:14px}.job-card{min-width:0;padding:19px 19px 15px;border:1px solid #e5e9f0;border-radius:14px;background:#fff;box-shadow:0 5px 15px rgba(24,39,72,.035);display:flex;flex-direction:column;transition:transform .2s ease,border-color .2s ease,box-shadow .2s ease}.job-card:hover{transform:translateY(-3px);border-color:#d5dcea;box-shadow:0 15px 30px rgba(24,39,72,.09)}.card-top{display:flex;justify-content:space-between;align-items:center}.job-type{display:inline-flex;align-items:center;gap:6px;padding:5px 8px;border-radius:6px;background:#f0f3f8;color:#59677f;font-size:10px;font-weight:800;text-transform:uppercase;letter-spacing:.045em}.job-type i{width:6px;height:6px;border-radius:50%;background:var(--orange)}.briefcase{width:29px;height:29px;display:grid;place-items:center;border-radius:9px;background:var(--orange-soft);color:#dd741b;font-size:14px}.job-card h2{margin:12px 0 1px;color:var(--navy);font-size:17px;line-height:1.3;letter-spacing:-.035em}.job-card h2 a{text-decoration:none}.job-card h2 a:hover{color:#db741e}.company{margin:0;color:#54627a;font-size:11px;font-weight:750}.card-location{display:flex;align-items:center;gap:5px;margin-top:10px;color:#798498;font-size:9px;font-weight:600}.card-location>span:first-child{color:var(--orange);font-size:13px}.meta-divider{color:#c0c7d2}.card-description{display:-webkit-box;min-height:58px;margin:12px 0 5px;overflow:hidden;color:#657188;font-size:12px;line-height:1.65;-webkit-line-clamp:3;-webkit-box-orient:vertical}.chips{display:flex;gap:5px;flex-wrap:wrap;margin:9px 0 13px}.chips span{padding:4px 7px;border:1px solid #e8ebf1;border-radius:5px;background:#fbfcfe;color:#5c6980;font-size:10px;font-weight:650}.card-footer{display:flex;align-items:center;justify-content:space-between;gap:8px;margin-top:auto;padding-top:12px;border-top:1px solid #edf0f4}.apply-locked{color:#8b94a5;font-size:10px;font-weight:650}.apply-locked span{margin-right:3px;color:var(--orange)}.view-link{color:var(--navy);font-size:12px;font-weight:800;text-decoration:none;white-space:nowrap}.view-link:hover{color:var(--orange)}.empty{padding:52px 20px;text-align:center;background:#fff;border:1px solid var(--line);border-radius:15px}.empty-mark{width:44px;height:44px;display:grid;place-items:center;margin:0 auto 10px;border-radius:14px;background:var(--orange-soft);color:var(--orange);font-size:25px}.empty h2{margin:0;color:var(--navy);font-size:19px}.empty p{margin:5px 0 12px;color:var(--muted);font-size:11px}.empty a{color:#d76e17;font-size:11px;font-weight:800;text-decoration:none}.pagination{display:grid;grid-template-columns:1fr auto 1fr;align-items:center;margin:19px 0 0}.pagination>a{width:max-content;padding:8px 11px;border:1px solid #e0e5ed;border-radius:8px;background:#fff;color:var(--navy);font-size:11px;font-weight:750;text-decoration:none}.pagination>a:last-of-type{justify-self:end}.pagination>a:hover{border-color:var(--orange);color:#d76e17}.pagination-current{color:#748094;font-size:10px;font-weight:800}.pagination-current i{color:#a0a8b5;font-style:normal;font-weight:550}.join-banner{margin:31px 20px 0;padding:21px 24px;display:flex;align-items:center;gap:16px;border-radius:14px;background:linear-gradient(108deg,#fff,#fff8f2);border:1px solid #f3e4d7}.join-star{width:37px;height:37px;flex:0 0 auto;display:grid;place-items:center;border-radius:11px;background:var(--orange-soft);color:var(--orange);font-size:17px}.join-banner>div{flex:1}.join-banner h2{margin:2px 0;color:var(--navy);font-size:16px;letter-spacing:-.03em}.join-banner p{margin:0;color:#758095;font-size:10px}.primary-button{min-height:42px;padding:0 15px;display:inline-flex;align-items:center;justify-content:center;gap:13px;border-radius:8px;background:var(--orange);color:white;font-size:12px;font-weight:850;text-decoration:none;box-shadow:0 6px 13px rgba(245,130,31,.18);transition:transform .18s,background .18s}.primary-button:hover{background:#e87212;transform:translateY(-1px)}.site-footer{margin:28px 20px 0;padding:18px 0;display:flex;align-items:center;justify-content:space-between;gap:14px;border-top:1px solid #e2e6ee;color:#8790a0;font-size:9px}.footer-brand{font-size:11px}.footer-brand .brand-mark{width:28px;height:28px;border-radius:8px;font-size:8px}.page-shell{max-width:1060px;padding-top:23px}.back-link{display:inline-flex;align-items:center;gap:7px;margin-bottom:15px;color:#68758c;font-size:10px;font-weight:750;text-decoration:none}.back-link:hover{color:var(--orange)}.back-link span{font-size:16px}.job-layout{display:grid;grid-template-columns:minmax(0,1fr) 290px;align-items:start;gap:17px}.job-main{min-width:0}.job-hero,.content-section,.apply-card{border:1px solid var(--line);border-radius:15px;background:#fff;box-shadow:0 7px 20px rgba(25,40,75,.035)}.job-hero{padding:25px 28px;background:linear-gradient(130deg,#fff 55%,#fff9f4)}.job-hero .eyebrow{display:flex;align-items:center;gap:7px}.status-dot{width:6px;height:6px;border-radius:50%;background:var(--green);box-shadow:0 0 0 4px #e6f6ef}.job-hero h1{margin:12px 0 3px;color:var(--navy);font-size:clamp(27px,3vw,36px);line-height:1.12;letter-spacing:-.05em}.job-company{margin:0;color:#56647a;font-size:14px;font-weight:750}.job-meta{display:flex;align-items:center;gap:8px;flex-wrap:wrap;margin-top:16px}.job-meta span{display:inline-flex;align-items:center;gap:5px;padding:6px 9px;border:1px solid #e8ebf1;border-radius:7px;background:#fff;color:#657188;font-size:9px;font-weight:700}.job-meta b{color:var(--orange);font-size:13px}.hero-chips{margin:13px 0 0}.content-section{margin-top:13px;padding:23px 25px}.section-heading{display:flex;align-items:center;gap:12px;margin-bottom:14px}.section-icon{width:32px;height:32px;display:grid;place-items:center;border-radius:9px;background:var(--orange-soft);color:#d76e17;font-size:9px;font-weight:850}.content-section h2{margin:1px 0 0;color:var(--navy);font-size:18px;letter-spacing:-.035em}.description-text{margin:0;color:#59667c;font-size:14px;line-height:1.8;white-space:pre-line}.content-section ul{margin:13px 0 0;padding-left:18px;color:#59667c;font-size:14px;line-height:1.8}.content-section li{padding-left:3px;margin:3px 0}.content-section li::marker{color:var(--orange)}.apply-card{position:sticky;top:18px;padding:21px}.apply-card-top{display:flex;align-items:center;justify-content:space-between}.apply-icon{width:36px;height:36px;display:grid;place-items:center;border-radius:11px;background:var(--navy);color:#fff;font-size:18px}.secure-label{display:flex;align-items:center;gap:6px;color:#7d889b;font-size:7px;font-weight:850;letter-spacing:.12em}.secure-label span{width:6px;height:6px;border-radius:50%;background:var(--green)}.apply-card h2{margin:18px 0 7px;color:var(--navy);font-size:20px;line-height:1.2;letter-spacing:-.04em}.apply-card>p{margin:0;color:#657188;font-size:12px;line-height:1.65}.apply-card .primary-button{width:100%;margin-top:17px}.secondary-link{display:block;margin-top:11px;color:var(--navy);font-size:11px;font-weight:800;text-align:center;text-decoration:none}.secondary-link:hover{color:var(--orange)}.privacy-note{display:flex;gap:8px;margin-top:19px;padding-top:14px;border-top:1px solid #edf0f4;color:#8490a3;font-size:8px;line-height:1.55}.privacy-note span:first-child{color:var(--orange)}.job-page .site-footer{margin:24px 0 0}.directory-page .site-footer{margin-bottom:10px}.directory-page .site-footer>span{margin-right:3px}
@media(max-width:1020px){.job-grid{grid-template-columns:repeat(2,minmax(0,1fr))}.hero-art{right:25px;opacity:.85}.filters{grid-template-columns:1.3fr 1fr 1fr 1fr auto}}
@media(max-width:760px){.site-header{height:68px;padding:0 22px}.directory-shell,.page-shell{width:calc(100% - 32px)}.directory-hero{min-height:300px;margin-top:20px;padding:34px 30px}.hero-art{right:-35px;opacity:.28;transform:scale(.85)}.hero-copy{max-width:520px}.search-panel{margin-left:8px;margin-right:8px;padding:19px}.filters{grid-template-columns:1fr 1fr}.filters button{grid-column:span 2}.results-section{padding:26px 8px 0}.job-layout{grid-template-columns:1fr}.apply-card{position:static;grid-row:1}.job-hero{padding:22px}.content-section{padding:20px}.join-banner{margin-left:8px;margin-right:8px;flex-wrap:wrap}.join-banner .primary-button{margin-left:53px}.site-footer{margin-left:8px;margin-right:8px}}
@media(max-width:520px){.site-header{padding:0 15px}.brand{font-size:12px}.brand small{font-size:7px}.brand-mark{width:34px;height:34px}nav{gap:12px;font-size:9px}nav .nav-signup{padding:8px 10px}.directory-shell,.page-shell{width:calc(100% - 22px)}.directory-hero{min-height:280px;padding:29px 22px;border-radius:16px}.directory-hero:before{top:28px;bottom:28px}.directory-hero h1{font-size:39px}.directory-hero .hero-copy>p{font-size:11px}.hero-art{right:-119px;opacity:.2}.search-panel{margin-top:-18px;padding:17px 14px}.search-heading h2{font-size:16px}.filters{grid-template-columns:1fr}.filters button{grid-column:auto}.results-section{padding-left:1px;padding-right:1px}.results-heading h2{font-size:20px}.page-label{font-size:8px}.job-grid{grid-template-columns:1fr;gap:10px}.job-card{padding:16px}.card-description{min-height:0}.join-banner{padding:17px;gap:11px}.join-banner h2{font-size:14px}.join-banner p{font-size:9px}.join-banner .primary-button{margin-left:48px}.site-footer{align-items:flex-start;flex-direction:column}.page-shell{padding-top:15px}.job-layout{gap:11px}.apply-card{padding:17px}.job-hero{padding:19px 17px}.job-hero h1{font-size:27px}.job-meta{gap:6px}.job-meta span{font-size:8px}.content-section{padding:18px 16px}}
@media(prefers-reduced-motion:reduce){*,*:before,*:after{scroll-behavior:auto!important;transition:none!important}}
`;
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
