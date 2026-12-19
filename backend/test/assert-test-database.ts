const TEST_DATABASE_NAME = 'apotek_arrahmanfarma_test';

export function assertTestDatabaseTarget() {
  const rawUrl = process.env.DATABASE_URL;
  if (!rawUrl) {
    throw new Error('DATABASE_URL must point to the isolated TEST database');
  }

  const url = new URL(rawUrl);
  const isLocalHost = ['localhost', '127.0.0.1', '::1'].includes(url.hostname);
  if (!isLocalHost || url.pathname !== `/${TEST_DATABASE_NAME}`) {
    throw new Error(`Refusing database integration tests outside ${TEST_DATABASE_NAME}`);
  }
}
