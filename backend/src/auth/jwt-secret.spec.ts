import { DEV_JWT_SECRET_FALLBACK, resolveJwtSecret } from './jwt-secret';

describe('resolveJwtSecret', () => {
  it('uses dev fallback outside production when secret is unset', () => {
    expect(resolveJwtSecret(undefined, 'development')).toBe(DEV_JWT_SECRET_FALLBACK);
    expect(resolveJwtSecret('   ', 'test')).toBe(DEV_JWT_SECRET_FALLBACK);
  });

  it('uses configured secret outside production when provided', () => {
    expect(resolveJwtSecret('custom-dev-secret', 'development')).toBe('custom-dev-secret');
  });

  it('rejects missing secret in production', () => {
    expect(() => resolveJwtSecret(undefined, 'production')).toThrow(/wajib diisi/i);
  });

  it('rejects dev fallback placeholder in production', () => {
    expect(() => resolveJwtSecret(DEV_JWT_SECRET_FALLBACK, 'production')).toThrow(/default/i);
  });

  it('rejects short secret in production', () => {
    expect(() => resolveJwtSecret('too-short-secret', 'production')).toThrow(/minimal/i);
  });

  it('accepts strong secret in production', () => {
    const strongSecret = 'a1b2c3d4e5f6g7h8i9j0k1l2m3n4o5p6q7r8';
    expect(resolveJwtSecret(strongSecret, 'production')).toBe(strongSecret);
  });
});
