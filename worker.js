export default {
  async fetch(request, env) {
    const response = await env.ASSETS.fetch(request);
    const acceptsHtml = request.headers.get('Accept')?.includes('text/html');

    // Let real files, non-page requests, and missing assets keep their normal
    // responses. Browser navigation to a client-side route loads Flutter's
    // entry point without a redirect rule that can loop on /index.html.
    if (
      response.status !== 404 ||
      !acceptsHtml ||
      (request.method !== 'GET' && request.method !== 'HEAD')
    ) {
      return response;
    }

    const indexUrl = new URL('/index.html', request.url);
    return env.ASSETS.fetch(
      new Request(indexUrl, {
        method: request.method,
        headers: request.headers,
      }),
    );
  },
};
