import test from 'node:test';
import assert from 'node:assert/strict';
import { jobPreviewResponse, renderJobPreview, sharedJobId } from '../server/job-preview.mjs';

const id = '0123456789abcdef01234567';
const origin = 'https://jobs.example';
const job = {
  title: 'Senior Engineer',
  companyId: { name: 'Acme' },
  location: 'Lagos',
  description: 'Build products & tools.',
  status: 'published',
};
const request = new Request(`${origin}/shared/jobs/${id}`);

test('shared URLs use a validated job ID', () => {
  assert.equal(sharedJobId(`/shared/jobs/${id}`), id);
  assert.equal(sharedJobId('/shared/jobs/invalid'), null);
});

test('metadata is branded, escaped and specific to the job', () => {
  const html = renderJobPreview({ ...job, title: 'R&D <Engineer>' }, id, origin);
  assert.match(html, /<title>Pincef TalentBridge \| R&amp;D/);
  assert.match(html, /property="og:title" content="Pincef TalentBridge \| R&amp;D/);
  assert.match(html, /Acme in Lagos/);
  assert.ok(html.includes(`${origin}/shared/jobs/${id}`));
  assert.ok(html.includes(`${origin}/#/shared/jobs/${id}`));
  assert.ok(!html.includes('<Engineer>'));
});

test('published jobs return HTML and closed jobs are unavailable', async () => {
  const ok = await jobPreviewResponse(request, id, {
    apiBase: 'https://api.example/api',
    fetchImpl: async url => {
      assert.equal(url, `https://api.example/api/jobs/public/${id}`);
      return Response.json({ data: job });
    },
  });
  assert.equal(ok.status, 200);
  assert.match(await ok.text(), /Senior Engineer/);
  const missing = await jobPreviewResponse(request, id, {
    fetchImpl: async () => new Response(null, { status: 404 }),
  });
  assert.equal(missing.status, 404);
  assert.equal(missing.headers.get('X-Robots-Tag'), 'noindex');
});

test('upstream failures do not cache an unavailable page', async () => {
  const result = await jobPreviewResponse(request, id, {
    fetchImpl: async () => { throw new Error('offline'); },
  });
  assert.equal(result.status, 503);
  assert.equal(result.headers.get('Cache-Control'), 'no-store');
});
