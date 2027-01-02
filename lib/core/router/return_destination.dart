/// Accepts only an internal public job URL as an auth return destination.
/// This prevents a crafted `returnTo` query from becoming an open redirect.
String? safeSharedJobDestination(String? value) {
  if (value == null || value.isEmpty) return null;
  final uri = Uri.tryParse(value);
  if (uri == null ||
      uri.hasScheme ||
      uri.hasAuthority ||
      uri.hasQuery ||
      uri.hasFragment) {
    return null;
  }
  final segments = uri.pathSegments;
  if (segments.length != 3 ||
      segments[0] != 'shared' ||
      segments[1] != 'jobs' ||
      !RegExp(r'^[a-fA-F0-9]{24}$').hasMatch(segments[2])) {
    return null;
  }
  return '/shared/jobs/${segments[2]}';
}

/// Repairs legacy share links that placed the job route in the URL path but
/// left the current Flutter hash route attached (for example `#/jobs`).
String? legacySharedJobDestination(Uri browserUri) {
  final match =
      RegExp(r'^/shared/jobs/([a-fA-F0-9]{24})/?$').firstMatch(browserUri.path);
  if (match == null || browserUri.fragment.startsWith('/shared/jobs/')) {
    return null;
  }
  return '/shared/jobs/${match.group(1)}';
}

/// Adapts the payment provider's path-based return to Flutter's hash router.
String? paymentCheckoutDestination(Uri browserUri) {
  if (browserUri.path != '/payments' || browserUri.fragment.isNotEmpty) {
    return null;
  }
  final query = browserUri.queryParameters;
  final outcome = query['checkout'];
  if (outcome != 'complete' && outcome != 'cancelled') return null;
  return Uri(path: '/payments', queryParameters: {
    'checkout': outcome!,
    for (final key in ['planId', 'reference', 'trxref'])
      if (query[key]?.isNotEmpty == true) key: query[key]!,
  }).toString();
}

/// Path-based links allow the hosting layer to render job-specific metadata.
Uri sharedJobUrl(Uri currentUri, String jobId) {
  const configuredOrigin = String.fromEnvironment(
    'SHARE_BASE_URL',
    defaultValue: 'https://pinceftalentbridge.com',
  );
  final origin = currentUri.scheme == 'http' || currentUri.scheme == 'https'
      ? currentUri
      : Uri.parse(configuredOrigin);
  return Uri(
    scheme: origin.scheme,
    host: origin.host,
    port: origin.hasPort ? origin.port : null,
    pathSegments: ['shared', 'jobs', jobId],
  );
}

Uri externalJobsDirectoryUrl(Uri currentUri) =>
    _externalJobsOrigin(currentUri).replace(path: '/external-jobs', query: null, fragment: null);

Uri externalJobUrl(Uri currentUri, String jobId) =>
    _externalJobsOrigin(currentUri).replace(
      pathSegments: ['external-jobs', jobId],
      query: null,
      fragment: null,
    );

Uri _externalJobsOrigin(Uri currentUri) {
  const configuredOrigin = String.fromEnvironment(
    'EXTERNAL_JOBS_BASE_URL',
    defaultValue: 'https://web.pinceftalentbridge.com',
  );
  return currentUri.scheme == 'http' || currentUri.scheme == 'https'
      ? currentUri
      : Uri.parse(configuredOrigin);
}
