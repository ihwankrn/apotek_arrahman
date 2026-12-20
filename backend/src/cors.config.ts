const DEFAULT_CORS_ORIGINS = [
  'http://localhost:3000',
  'http://localhost:5000',
  'http://127.0.0.1:5000',
  'http://localhost:8080',
  'http://127.0.0.1:8080',
];

export function createCorsOptions(
  configuredOrigins?: string,
  nodeEnv: string = process.env.NODE_ENV || 'development',
) {
  const parsedOrigins = configuredOrigins
    ?.split(',')
    .map((origin) => origin.trim())
    .filter((origin) => origin.length > 0);

  if (nodeEnv === 'production' && (!parsedOrigins || parsedOrigins.length === 0)) {
    throw new Error('CORS_ORIGINS wajib diisi pada environment production.');
  }

  const allowedOrigins =
    parsedOrigins && parsedOrigins.length > 0 ? parsedOrigins : DEFAULT_CORS_ORIGINS;

  return {
    origin: (
      origin: string | undefined,
      callback: (error: Error | null, allow?: boolean) => void,
    ) => callback(null, origin === undefined || allowedOrigins.includes(origin)),
    methods: ['GET', 'POST', 'PUT', 'PATCH', 'DELETE', 'OPTIONS'],
    credentials: true,
  };
}
