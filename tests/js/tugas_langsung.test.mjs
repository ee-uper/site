// Tindakan langsung dari Tugas saya + langkah pertama (pemilik 2026-12-11).
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { saringMenunggu, kurangiTugas, putuskan, JENIS_LANGSUNG } from '../../site/tugas-langsung.js';
import { langkahPertama } from '../../site/beranda-kerja.js';

const KINI = Date.parse('2026-12-11T03:00:00Z');
const hari = d => new Date(KINI - d * 864e5).toISOString();

test('TA: hanya menunggu, belum 14 hari, NIM bimbingan saya; urut tanggal', () => {
  const rows = [
    { id: 3, nim: ' 105a ', nama: 'Mhs A', tanggal: '2026-12-05', status: 'menunggu', diajukan: hari(2) },
    { id: 1, nim: '105A', nama: 'Mhs A', tanggal: '2026-12-01', status: 'menunggu', diajukan: hari(5) },
    { id: 2, nim: '105A', nama: 'Mhs A', tanggal: '2026-11-01', status: 'menunggu', diajukan: hari(20) },   // sah otomatis
    { id: 4, nim: '999', nama: 'Mhs Lain', tanggal: '2026-12-02', status: 'menunggu', diajukan: hari(1) },   // bukan bimbingan saya
    { id: 5, nim: '105A', nama: 'Mhs A', tanggal: '2026-12-03', status: 'dikonfirmasi', diajukan: hari(1) }];
  assert.deepEqual(saringMenunggu(rows, 'bimbingan_ta', new Set(['105A']), KINI).map(r => r.id), [1, 3]);
});

test('KP: disaring per pengajuan dan diberi nama/NIM mahasiswa', () => {
  const rows = [{ id: 7, pengajuan_id: 11, tanggal: '2026-12-02', status: 'menunggu', diajukan: hari(1) },
    { id: 8, pengajuan_id: 12, tanggal: '2026-12-02', status: 'menunggu', diajukan: hari(1) }];
  const xs = saringMenunggu(rows, 'bimbingan_kp', new Map([[11, { nama: 'Mhs B', nim: '106' }]]), KINI);
  assert.equal(xs.length, 1); assert.equal(xs[0].nama, 'Mhs B'); assert.equal(xs[0].nim, '106');
});

test('kurangiTugas: angka di judul ikut turun; habis = butir hilang', () => {
  const xs = [{ jenis: 'bimbingan_ta', n: 3, judul: 'Konfirmasi 3 catatan bimbingan TA' }, { jenis: 'karya', judul: 'x' }];
  const a = kurangiTugas(xs, 'bimbingan_ta', 2);
  assert.equal(a[0].judul, 'Konfirmasi 1 catatan bimbingan TA'); assert.equal(a[0].n, 1);
  assert.deepEqual(kurangiTugas(a, 'bimbingan_ta', 1).map(x => x.jenis), ['karya']);
  assert.ok(JENIS_LANGSUNG.has('bimbingan_kp') && !JENIS_LANGSUNG.has('karya'));
});

test('putuskan memanggil RPC yang sama dengan Bimbingan TA / Pengajuan mahasiswa', async () => {
  const panggil = [];
  const sb = { rpc: async (fn, a) => { panggil.push([fn, a]); return { data: a.p_ids.length, error: null }; } };
  assert.equal(await putuskan(sb, 'bimbingan_ta', [1, 2], true), 2);
  await putuskan(sb, 'bimbingan_kp', [9], false, 'lengkapi arahan');
  assert.deepEqual(panggil, [['ta_bimbingan_konfirmasi', { p_ids: [1, 2], p_setuju: true, p_catatan: null }],
    ['kp_bimbingan_konfirmasi', { p_ids: [9], p_setuju: false, p_catatan: 'lengkapi arahan' }]]);
});

test('langkahPertama: yang tidak diketahui (null) tidak tampil; sisa = yang belum', () => {
  const r = langkahPertama({ profil: true, berhalangan: false, spesimen: null });
  assert.deepEqual(r.langkah.map(x => x.kunci), ['profil', 'berhalangan']);
  assert.equal(r.sisa, 1);
  assert.equal(langkahPertama({ profil: true, berhalangan: true, spesimen: true }).sisa, 0);
});

test('persiapan semester: pilihan semester dan status langkah (pemilik 2026-12-11)', async () => {
  const { pilihanSemester, langkahSemester, ringkasLangkah } = await import('../../site/persiapan-semester.js');
  const des = pilihanSemester(new Date('2026-12-11T03:00:00Z'));
  assert.deepEqual(des.daftar.map(s => s.label), ['Ganjil 2026/2027', 'Genap 2026/2027']); assert.equal(des.bawaan, 1);
  assert.equal(des.daftar[1].ts, 2027);
  const mei = pilihanSemester(new Date('2027-05-01T03:00:00Z'));
  assert.deepEqual(mei.daftar.map(s => s.label), ['Genap 2026/2027', 'Ganjil 2027/2028']); assert.equal(mei.bawaan, 0);
  const L = langkahSemester({ mhs: { jumlah: 10, tanpa_wali: 2 },
    kelas: [{ id: 1, kurikulum: 'K26', kode_mk: 'tc101', kelas_dosen: [{ dosen_id: 'a' }] }, { id: 2, kurikulum: 'K26', kode_mk: 'TC102', kelas_dosen: [] }],
    konfirmasi: ['a'], jadwal: [1], sah: false, sk: [{ status: 'draf' }], rps: [{ kurikulum: 'K26', kode_mk: 'TC101', status: 'disahkan' }] });
  const st = Object.fromEntries(L.map(x => [x.kunci, x.status]));
  assert.deepEqual(st, { mhs: 'sudah', wali: 'sebagian', kelas: 'sudah', pengampu: 'sebagian', berhalangan: 'sudah', jadwal: 'sebagian',
    sah: 'belum', sk: 'sebagian', rps: 'sebagian' });
  assert.equal(ringkasLangkah(L).berikut.kunci, 'wali');
  // Tidak terbaca (null) tidak dihitung sebagai "belum".
  const T = langkahSemester({ mhs: null, kelas: null, sk: null, rps: null });
  assert.deepEqual(T.map(x => x.status), [null, null]); assert.equal(ringkasLangkah(T).total, 0);
});
