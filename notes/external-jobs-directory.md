# External jobs directory

The Cloudflare worker serves the external listing directory at `/external-jobs` and individual listing pages at `/external-jobs/<job-id>`. These pages render from the public API, use path-based links, and expose job titles, descriptions, skills, company and location. Public API responses omit application instructions, application email, and application URL.

Apply buttons route to Flutter signup or login with a return destination for the job. After authentication, the Flutter shared-job view requests the protected application details. Existing individual share URLs at `/shared/jobs/<job-id>` continue to render job-specific SEO metadata.

The Flutter candidate job browser requests internal listings only and links to the worker directory for external opportunities. Deploy the API and web worker together so the worker's `/jobs/external` request is supported.
