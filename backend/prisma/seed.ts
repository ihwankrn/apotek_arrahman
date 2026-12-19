import { PrismaClient } from '@prisma/client';
import * as bcrypt from 'bcrypt';

const prisma = new PrismaClient();

async function main() {
  const ownerRole = await prisma.role.upsert({
    where: { name: 'OWNER' },
    update: {},
    create: {
      name: 'OWNER',
      description: 'Pemilik Apotek (akses penuh)',
    },
  });

  const pegawaiRole = await prisma.role.upsert({
    where: { name: 'PEGAWAI' },
    update: {},
    create: {
      name: 'PEGAWAI',
      description: 'Kasir / Pegawai Penjualan',
    },
  });

  const gudangRole = await prisma.role.upsert({
    where: { name: 'MANAJEMEN_BARANG' },
    update: {},
    create: {
      name: 'MANAJEMEN_BARANG',
      description: 'Pengelola Stok & Pembelian',
    },
  });

  const ownerPassword = await bcrypt.hash('owner123', 10);
  const kasirPassword = await bcrypt.hash('kasir123', 10);
  const gudangPassword = await bcrypt.hash('gudang123', 10);

  await prisma.user.upsert({
    where: { username: 'owner' },
    update: {},
    create: {
      username: 'owner',
      password: ownerPassword,
      fullName: 'Owner Apotek',
      roleId: ownerRole.id,
      isActive: true,
    },
  });

  await prisma.user.upsert({
    where: { username: 'kasir' },
    update: {},
    create: {
      username: 'kasir',
      password: kasirPassword,
      fullName: 'Kasir Apotek',
      roleId: pegawaiRole.id,
      isActive: true,
    },
  });

  await prisma.user.upsert({
    where: { username: 'gudang' },
    update: {},
    create: {
      username: 'gudang',
      password: gudangPassword,
      fullName: 'Manajemen Barang',
      roleId: gudangRole.id,
      isActive: true,
    },
  });

  console.log('Seed selesai: role dan akun awal berhasil dibuat.');
}

main()
  .catch((error) => {
    console.error('Seed gagal:', error);
    process.exit(1);
  })
  .finally(async () => {
    await prisma.$disconnect();
  });
