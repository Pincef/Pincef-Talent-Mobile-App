import { jobPreviewResponse } from '../server/job-preview.mjs';

export default async function handler(req, res) {
  if (!['GET', 'HEAD'].includes(req.method)) {
    res.setHeader('Allow', 'GET, HEAD');
    return res.status(405).send('Method not allowed');
  }
  const id = typeof req.query.id === 'string' ? req.query.id : '';
  const host = req.headers['x-forwarded-host'] || req.headers.host;
  const protocol = req.headers['x-forwarded-proto'] || 'https';
  const request = new Request(`${protocol}://${host}/shared/jobs/${encodeURIComponent(id)}`, {
    method: req.method,
  });
  const response = await jobPreviewResponse(request, id, {
    apiBase: process.env.API_BASE_URL,
    imageUrl: process.env.JOB_PREVIEW_IMAGE_URL,
  });
  response.headers.forEach((value, key) => res.setHeader(key, value));
  return res.status(response.status).send(await response.text());
}
