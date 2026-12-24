import { jobPreviewResponse, sharedJobId } from '../../server/job-preview.mjs';

export default async function handler(request) {
  const url = new URL(request.url);
  const id = sharedJobId(url.pathname) || url.searchParams.get('id');
  if (!['GET', 'HEAD'].includes(request.method)) {
    return new Response('Method not allowed', { status: 405, headers: { Allow: 'GET, HEAD' } });
  }
  return jobPreviewResponse(request, id || '', {
    apiBase: process.env.API_BASE_URL,
    imageUrl: process.env.JOB_PREVIEW_IMAGE_URL,
  });
}
