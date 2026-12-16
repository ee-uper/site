// 277 (pemilik 2026-12-10): watermark spesimen di halaman periksa QR.
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { teksWatermark, muatKotak, SPESIMEN_PUBLIK_UKURAN } from '../../site/tanda-tangan.js';

test('teks watermark: prodi + singkatan institusi, cadangan nama institusi', () => {
  assert.equal(teksWatermark({ prodi: 'Teknik Contoh', institusi: 'Universitas Pertamina', situs: { singkatan: 'UPer' } }),
    'HANYA UNTUK VERIFIKASI \u00b7 Teknik Contoh UPer');
  assert.equal(teksWatermark({ prodi: 'Teknik Contoh', institusi: 'Universitas Contoh' }), 'HANYA UNTUK VERIFIKASI \u00b7 Teknik Contoh Universitas Contoh');
  assert.equal(teksWatermark({}), 'HANYA UNTUK VERIFIKASI');
});

test('gambar dimuat ke kotak tanpa diperbesar dan tanpa mengubah perbandingan', () => {
  assert.deepEqual(muatKotak(1200, 400, { lebar: 456, tinggi: 176 }), { w: 456, h: 152 });
  assert.deepEqual(muatKotak(300, 600, { lebar: 456, tinggi: 176 }), { w: 88, h: 176 });
  assert.deepEqual(muatKotak(100, 50), { w: 100, h: 50 });
  assert.ok(SPESIMEN_PUBLIK_UKURAN.lebar <= 600);
});
