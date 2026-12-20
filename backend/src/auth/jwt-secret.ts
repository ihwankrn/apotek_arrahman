export const DEV_JWT_SECRET_FALLBACK = 'dev-secret-key-change-in-production';
const MIN_PRODUCTION_SECRET_LENGTH = 32;

export function resolveJwtSecret(
  configuredSecret?: string,
  nodeEnv: string = process.env.NODE_ENV || 'development',
): string {
  const secret = configuredSecret?.trim();
  const isProduction = nodeEnv === 'production';

  if (isProduction) {
    if (!secret) {
      throw new Error('JWT_SECRET wajib diisi pada environment production.');
    }
    if (secret === DEV_JWT_SECRET_FALLBACK) {
      throw new Error('JWT_SECRET production tidak boleh menggunakan nilai default development.');
    }
    if (secret.length < MIN_PRODUCTION_SECRET_LENGTH) {
      throw new Error(
        `JWT_SECRET production minimal harus ${MIN_PRODUCTION_SECRET_LENGTH} karakter.`,
      );
    }
    return secret;
  }

  return secret || DEV_JWT_SECRET_FALLBACK;
}
