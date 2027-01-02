import {
  externalDirectoryResponse,
  externalJobId,
  jobPreviewResponse,
  sharedJobId,
} from './server/job-preview.mjs';

export default {
  async fetch(request, env) {
    const id = sharedJobId(new URL(request.url).pathname);
    const externalId = externalJobId(new URL(request.url).pathname);
    if (request.method === 'GET' || request.method === 'HEAD') {
      if (new URL(request.url).pathname.replace(/\/$/, '') === '/external-jobs') {
        return externalDirectoryResponse(request, {
          apiBase: env.API_BASE_URL,
        });
      }
    }
    if ((id || externalId) && (request.method === 'GET' || request.method === 'HEAD')) {
      return jobPreviewResponse(request, id || externalId, {
        apiBase: env.API_BASE_URL,
        imageUrl: env.JOB_PREVIEW_IMAGE_URL,
      });
    }

    const response = await env.ASSETS.fetch(request);
    const acceptsHtml = request.headers.get('Accept')?.includes('text/html');
    if (response.status !== 404 || !acceptsHtml ||
        (request.method !== 'GET' && request.method !== 'HEAD')) {
      return response;
    }
    return env.ASSETS.fetch(new Request(new URL('/index.html', request.url), {
      method: request.method,
      headers: request.headers,
    }));
  },
};
