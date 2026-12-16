// 278 (pemilik 2026-12-10): nama dosen dibaca dari teks PDF SK, lampiran SK dari Excel, SK per mahasiswa.
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { ringkasRincian, teksRingkas, namaDosenDariTeks, bacaLampiranExcel, KOLOM_LAMPIRAN, templatLampiran, skMahasiswa, ketLampiran, barisLampiran } from '../../site/surat.js';

const D = [{ id: 'a', nama: 'Rahmat Wibowo Santoso', nidn: '0312345678' }, { id: 'b', nama: 'Dewi Lestari', nidn: '0401010101' },
  { id: 'c', nama: 'Budi', nidn: '' }, { id: 'd', nama: 'Ani Wulan Sari', nidn: 'LUAR-1' }];

test('nama dengan gelar dan huruf besar dikenali; nama satu kata tidak; NIDN dikenali', () => {
  const xs = namaDosenDariTeks('1. Dr. Eng. RAHMAT WIBOWO SANTOSO, S.T., M.T.\n2. NIDN 0401010101 — Budi', D);
  assert.deepEqual(xs.map(x => [x.id, x.lewat]), [['a', 'nama'], ['b', 'nidn']]);
});
test('nama tidak dicocokkan sebagai potongan kata lain', () => {
  assert.deepEqual(namaDosenDariTeks('Dewi Lestarina', D), []);
});
test('lampiran Excel: dosen lewat NIDN atau nama bergelar; baris contoh dan kosong dilewati; dosen tak dikenal dilaporkan', () => {
  const rows = [KOLOM_LAMPIRAN, ...templatLampiran().slice(1), [], ['', 'Dewi Lestari, S.T., M.T.', 'si2101', 'Mektan', 'A', '3', '', '', '', ''],
    ['0312345678', '', '', '', '', '', 'Pembimbing 1', '105219001', 'Ani', ''], ['', 'Orang Asing', '', '', '', '', '', '', '', '']];
  const h = bacaLampiranExcel(rows, D, () => 'DT');
  assert.equal(h.rincian.length, 2);
  assert.deepEqual(h.ids, ['b', 'a']);
  assert.equal(h.rincian[0].kode_mk, 'SI2101'); assert.equal(h.rincian[0].sks, 3); assert.equal(h.rincian[0].status, 'DT');
  assert.equal(h.galat.length, 1); assert.match(h.galat[0], /Orang Asing/);
  assert.equal(ketLampiran(h.rincian[1]), 'Pembimbing 1; 105219001 Ani');
  assert.equal(barisLampiran(h.rincian).length > 0, true);
  assert.equal(teksRingkas(ringkasRincian(h.rincian)), '2 dosen, 1 kelas, 1 mahasiswa');
});
test('kolom wajib hilang memberi galat', () => {
  assert.match(bacaLampiranExcel([['Nama']], D).galat[0], /Kolom tidak ditemukan/);
});
test('SK per mahasiswa: hanya baris dosen itu, atau semua untuk koordinator', () => {
  const xs = [{ id: 1, rincian: [{ dosen_id: 'a', nim: '105219001' }] }, { id: 2, rincian: [{ dosen_id: 'b', nim: '105219001' }] }];
  assert.deepEqual(skMahasiswa(xs, '105219001', 'a').map(s => s.id), [1]);
  assert.deepEqual(skMahasiswa(xs, '105219001').map(s => s.id), [1, 2]);
  assert.deepEqual(skMahasiswa(xs, ''), []);
});

test('draf SK = lampiran memo saja: tanpa badan SK dan tanda tangan', async () => {
  const { isiSurat } = await import('../../site/surat.js');
  const x = isiSurat({ jenis: 'sk', perihal: 'Pembimbing TA', isi: 'Menimbang bahwa', rincian: [{ dosen_id: 'a', nama: 'Dosen A', nim: '1', mhs: 'M', peran: 'Pembimbing 1' }] },
    { konsep: true, lampiranSaja: true, prodi: 'Teknik Contoh' });
  assert.match(x, /LAMPIRAN/); assert.match(x, /TENTANG PEMBIMBING TA/); assert.match(x, /1 dosen, 1 mahasiswa/);
  assert.doesNotMatch(x, /Menimbang/); assert.doesNotMatch(x, /Ditetapkan pada/); assert.doesNotMatch(x, /KONSEP/);
});

test('nomor SK dibaca dari teks PDF', async () => {
  const { nomorSkDariTeks } = await import('../../site/surat.js');
  assert.equal(nomorSkDariTeks('KEPUTUSAN DEKAN\nNOMOR: 012/UP-FT/SK/XII/2026\nTENTANG'), '012/UP-FT/SK/XII/2026');
  assert.equal(nomorSkDariTeks('Nomor 12 / SK / FT / 2026 tentang'), '12/SK/FT/2026');
  assert.equal(nomorSkDariTeks('tanpa nomor di sini'), null);
});
