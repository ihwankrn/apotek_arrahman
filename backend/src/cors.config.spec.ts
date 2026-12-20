import { createCorsOptions } from './cors.config';

describe('createCorsOptions', () => {
  function isOriginAllowed(
    options: ReturnType<typeof createCorsOptions>,
    origin: string | undefined,
  ): Promise<boolean> {
    return new Promise((resolve, reject) => {
      options.origin(origin, (error, allowed) => {
        if (error) {
          reject(error);
          return;
        }
        resolve(allowed === true);
      });
    });
  }

  it('allows only the explicitly configured, trimmed origins', async () => {
    const options = createCorsOptions(' http://localhost:56281, http://127.0.0.1:56281 ');

    await expect(isOriginAllowed(options, 'http://localhost:56281')).resolves.toBe(true);
    await expect(isOriginAllowed(options, 'http://127.0.0.1:56281')).resolves.toBe(true);
    await expect(isOriginAllowed(options, 'http://localhost:56282')).resolves.toBe(false);
    await expect(isOriginAllowed(options, '*')).resolves.toBe(false);
  });

  it('allows requests without an Origin header for native clients', async () => {
    const options = createCorsOptions('http://localhost:5000');

    await expect(isOriginAllowed(options, undefined)).resolves.toBe(true);
  });

  it('uses explicit local Flutter Web origins when no list is configured', async () => {
    const options = createCorsOptions('', 'development');

    await expect(isOriginAllowed(options, 'http://localhost:5000')).resolves.toBe(true);
    await expect(isOriginAllowed(options, 'http://127.0.0.1:5000')).resolves.toBe(true);
    await expect(isOriginAllowed(options, 'http://localhost:56281')).resolves.toBe(false);
  });

  it('throws when CORS_ORIGINS is empty in production', () => {
    expect(() => createCorsOptions('', 'production')).toThrow(/CORS_ORIGINS/i);
    expect(() => createCorsOptions(undefined, 'production')).toThrow(/CORS_ORIGINS/i);
  });
});
