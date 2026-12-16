-- instal-lengkap bagian 3 dari 3 (paket f38a7bec). Jalankan berurutan mulai bagian 1, masing-masing SEKALI, tiap bagian di tab New query baru (panduan tahap 4).
SELECT pg_catalog.set_config('search_path', '', false);
SET check_function_bodies = false;
SET client_min_messages = warning;

SELECT pg_catalog.setval('public.masukan_mahasiswa_id_seq', 1, false);

SELECT pg_catalog.setval('public.mhs_email_alt_riwayat_id_seq', 1, false);

SELECT pg_catalog.setval('public.mhs_kabar_antre_id_seq', 1, false);

SELECT pg_catalog.setval('public.mk_padanan_sah_log_id_seq', 1, false);

SELECT pg_catalog.setval('public.mk_rps_pengesahan_id_seq', 1, false);

SELECT pg_catalog.setval('public.mk_rps_review_id_seq', 1, false);

SELECT pg_catalog.setval('public.mk_rps_riwayat_id_seq', 1, false);

SELECT pg_catalog.setval('public.mk_rps_tinjauan_id_seq', 1, false);

SELECT pg_catalog.setval('public.mk_rps_tinjauan_log_id_seq', 1, false);

SELECT pg_catalog.setval('public.mk_rps_ttd_id_seq', 1, false);

SELECT pg_catalog.setval('public.mk_silabus_log_id_seq', 1, false);

SELECT pg_catalog.setval('public.mk_struktur_riwayat_id_seq', 1, false);

SELECT pg_catalog.setval('public.pemangku_id_seq', 1, false);

SELECT pg_catalog.setval('public.pemangku_masukan_id_seq', 1, false);

SELECT pg_catalog.setval('public.pengajuan_berkas_id_seq', 1, false);

SELECT pg_catalog.setval('public.pengajuan_mahasiswa_id_seq', 1, false);

SELECT pg_catalog.setval('public.pengajuan_riwayat_id_seq', 1, false);

SELECT pg_catalog.setval('public.pengelola_prodi_id_seq', 1, false);

SELECT pg_catalog.setval('public.pengumuman_mahasiswa_id_seq', 1, false);

SELECT pg_catalog.setval('public.peringatan_keamanan_id_seq', 1, false);

SELECT pg_catalog.setval('public.perwalian_catatan_id_seq', 1, false);

SELECT pg_catalog.setval('public.portofolio_berkas_id_seq', 1, false);

SELECT pg_catalog.setval('public.potret_skor_id_seq', 1, false);

SELECT pg_catalog.setval('public.rapat_id_seq', 1, false);

SELECT pg_catalog.setval('public.rapat_peserta_id_seq', 1, false);

SELECT pg_catalog.setval('public.rapat_tindak_id_seq', 1, false);

SELECT pg_catalog.setval('public.ref_bidang_keahlian_id_seq', 1, false);

SELECT pg_catalog.setval('public.ref_cpl_id_seq', 1, false);

SELECT pg_catalog.setval('public.ref_cpl_korelasi_id_seq', 1, false);

SELECT pg_catalog.setval('public.ref_mata_kuliah_id_seq', 1, false);

SELECT pg_catalog.setval('public.ref_mk_cpl_id_seq', 1, false);

SELECT pg_catalog.setval('public.ref_mk_padanan_id_seq', 1, false);

SELECT pg_catalog.setval('public.ref_profil_lulusan_id_seq', 1, false);

SELECT pg_catalog.setval('public.ref_tema_peta_jalan_id_seq', 1, false);

SELECT pg_catalog.setval('public.ref_topik_keahlian_id_seq', 1, false);

SELECT pg_catalog.setval('public.sdm_rencana_id_seq', 1, false);

SELECT pg_catalog.setval('public.soal_validasi_id_seq', 1, false);

SELECT pg_catalog.setval('public.spmi_standar_id_seq', 1, false);

SELECT pg_catalog.setval('public.spmi_standar_revisi_id_seq', 1, false);

SELECT pg_catalog.setval('public.surat_id_seq', 1, false);

SELECT pg_catalog.setval('public.surat_jejak_id_seq', 1, false);

SELECT pg_catalog.setval('public.survei_id_seq', 1, false);

SELECT pg_catalog.setval('public.survei_jawaban_id_seq', 1, false);

SELECT pg_catalog.setval('public.ta_bimbingan_id_seq', 1, false);

SELECT pg_catalog.setval('public.ta_kecuali_urutan_id_seq', 1, false);

SELECT pg_catalog.setval('public.ta_kuota_id_seq', 1, false);

SELECT pg_catalog.setval('public.ta_nilai_id_seq', 1, false);

SELECT pg_catalog.setval('public.ta_rubrik_id_seq', 3, true);

SELECT pg_catalog.setval('public.ta_ubah_id_seq', 1, false);

SELECT pg_catalog.setval('public.ta_ubah_ttd_id_seq', 1, false);

SELECT pg_catalog.setval('public.tanya_jawab_id_seq', 1, false);

SELECT pg_catalog.setval('public.tautan_ami_id_seq', 1, false);

SELECT pg_catalog.setval('public.testimoni_id_seq', 1, false);

SELECT pg_catalog.setval('public.ttd_dokumen_id_seq', 1, false);

SELECT pg_catalog.setval('public.ujian_jadwal_id_seq', 1, false);

SELECT pg_catalog.setval('public.yudisium_periode_id_seq', 1, false);

SELECT pg_catalog.setval('public.yudisium_salinan_id_seq', 1, false);

ALTER TABLE ONLY public.agenda_tugas
    ADD CONSTRAINT agenda_tugas_asal_id_key UNIQUE (asal_id);

ALTER TABLE ONLY public.agenda_tugas
    ADD CONSTRAINT agenda_tugas_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.ajuan_bkd
    ADD CONSTRAINT ajuan_bkd_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.ajuan_hapus
    ADD CONSTRAINT ajuan_hapus_karya_id_key UNIQUE (karya_id);

ALTER TABLE ONLY public.ajuan_hapus
    ADD CONSTRAINT ajuan_hapus_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.ajuan_prestasi
    ADD CONSTRAINT ajuan_prestasi_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.ajuan_ubah
    ADD CONSTRAINT ajuan_ubah_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.ami_temuan
    ADD CONSTRAINT ami_temuan_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.asisten_lamaran
    ADD CONSTRAINT asisten_lamaran_kode_key UNIQUE (kode);

ALTER TABLE ONLY public.asisten_lamaran
    ADD CONSTRAINT asisten_lamaran_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.asisten_lamaran
    ADD CONSTRAINT asisten_lamaran_rekrutmen_id_nim_key UNIQUE (rekrutmen_id, nim);

ALTER TABLE ONLY public.asisten_rekrutmen
    ADD CONSTRAINT asisten_rekrutmen_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.berhalangan_konfirmasi
    ADD CONSTRAINT berhalangan_konfirmasi_pkey PRIMARY KEY (dosen_id, tahun_akademik, semester);

ALTER TABLE ONLY public.berkas_buang_antre
    ADD CONSTRAINT berkas_buang_antre_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.butir_bukti
    ADD CONSTRAINT butir_bukti_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.cpl_berkas
    ADD CONSTRAINT cpl_berkas_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.cpl_kelas
    ADD CONSTRAINT cpl_kelas_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.cpl_kelas
    ADD CONSTRAINT cpl_kelas_tahun_akademik_semester_kode_mk_kelas_key UNIQUE (tahun_akademik, semester, kode_mk, kelas);

ALTER TABLE ONLY public.cpl_ringkasan
    ADD CONSTRAINT cpl_ringkasan_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.dokumen
    ADD CONSTRAINT dokumen_jenis_tahun_judul_key UNIQUE (jenis, tahun, judul);

ALTER TABLE ONLY public.dokumen
    ADD CONSTRAINT dokumen_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.dosen_ampu_ts
    ADD CONSTRAINT dosen_ampu_ts_pkey PRIMARY KEY (dosen_id, tahun_akademik);

ALTER TABLE ONLY public.dosen_berhalangan
    ADD CONSTRAINT dosen_berhalangan_dosen_id_tahun_akademik_semester_hari_slo_key UNIQUE (dosen_id, tahun_akademik, semester, hari, slot_id);

ALTER TABLE ONLY public.dosen_berhalangan
    ADD CONSTRAINT dosen_berhalangan_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.dosen_berhalangan_rentang
    ADD CONSTRAINT dosen_berhalangan_rentang_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.dosen_berhalangan_tgl
    ADD CONSTRAINT dosen_berhalangan_tgl_pkey PRIMARY KEY (id);

ALTER TABLE public.dosen
    ADD CONSTRAINT dosen_dtps_tetap_check CHECK (((NOT dtps) OR (kategori = 'tetap'::text))) NOT VALID;

ALTER TABLE ONLY public.dosen
    ADD CONSTRAINT dosen_email_key UNIQUE (email);

ALTER TABLE public.dosen
    ADD CONSTRAINT dosen_email_wajib_check CHECK (((email IS NOT NULL) OR ((peran <> 'admin'::text) AND (NOT COALESCE(dtps, false))))) NOT VALID;

ALTER TABLE ONLY public.dosen
    ADD CONSTRAINT dosen_nidn_key UNIQUE (nidn);

ALTER TABLE ONLY public.dosen
    ADD CONSTRAINT dosen_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.evaluasi_mk
    ADD CONSTRAINT evaluasi_mk_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.evaluasi_mk
    ADD CONSTRAINT evaluasi_mk_tahun_akademik_semester_kode_mk_dosen_id_key UNIQUE (tahun_akademik, semester, kode_mk, dosen_id);

ALTER TABLE ONLY public.evaluasi_tindak
    ADD CONSTRAINT evaluasi_tindak_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.galat_halaman
    ADD CONSTRAINT galat_halaman_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.galat_halaman
    ADD CONSTRAINT galat_halaman_sidik_key UNIQUE (sidik);

ALTER TABLE ONLY public.hari_libur
    ADD CONSTRAINT hari_libur_pkey PRIMARY KEY (tanggal);

ALTER TABLE ONLY public.hibah_ajuan
    ADD CONSTRAINT hibah_ajuan_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.hibah_panggilan
    ADD CONSTRAINT hibah_panggilan_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.hibah_tim
    ADD CONSTRAINT hibah_tim_pkey PRIMARY KEY (ajuan_id, dosen_id);

ALTER TABLE ONLY public.insentif_pengajuan
    ADD CONSTRAINT insentif_pengajuan_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.insentif_publikasi
    ADD CONSTRAINT insentif_publikasi_karya_id_key UNIQUE (karya_id);

ALTER TABLE ONLY public.insentif_publikasi
    ADD CONSTRAINT insentif_publikasi_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.jadwal_hari
    ADD CONSTRAINT jadwal_hari_pkey PRIMARY KEY (hari);

ALTER TABLE ONLY public.jadwal_kuliah
    ADD CONSTRAINT jadwal_kuliah_pkey PRIMARY KEY (kelas_id);

ALTER TABLE ONLY public.jadwal_kuliah_sah
    ADD CONSTRAINT jadwal_kuliah_sah_pkey PRIMARY KEY (tahun_akademik, semester);

ALTER TABLE ONLY public.jadwal_slot
    ADD CONSTRAINT jadwal_slot_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.jadwal_ta
    ADD CONSTRAINT jadwal_ta_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.jejak
    ADD CONSTRAINT jejak_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.kabar_kegiatan
    ADD CONSTRAINT kabar_kegiatan_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.kalender_akademik
    ADD CONSTRAINT kalender_akademik_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.karya_bukti
    ADD CONSTRAINT karya_bukti_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.karya_mahasiswa
    ADD CONSTRAINT karya_mahasiswa_karya_id_nim_key UNIQUE (karya_id, nim);

ALTER TABLE ONLY public.karya_mahasiswa
    ADD CONSTRAINT karya_mahasiswa_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.karya_mitra
    ADD CONSTRAINT karya_mitra_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.karya_penulis
    ADD CONSTRAINT karya_penulis_pkey PRIMARY KEY (karya_id, dosen_id);

ALTER TABLE ONLY public.karya
    ADD CONSTRAINT karya_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.karya_sitasi
    ADD CONSTRAINT karya_sitasi_pkey PRIMARY KEY (karya_id, tahun);

ALTER TABLE ONLY public.kegiatan_dosen
    ADD CONSTRAINT kegiatan_dosen_pkey PRIMARY KEY (kegiatan_id, dosen_id);

ALTER TABLE ONLY public.kegiatan
    ADD CONSTRAINT kegiatan_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.kelas_batal
    ADD CONSTRAINT kelas_batal_kelas_id_tanggal_key UNIQUE (kelas_id, tanggal);

ALTER TABLE ONLY public.kelas_batal
    ADD CONSTRAINT kelas_batal_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.kelas_dosen
    ADD CONSTRAINT kelas_dosen_pkey PRIMARY KEY (kelas_id, dosen_id);

ALTER TABLE ONLY public.kelas_kuliah
    ADD CONSTRAINT kelas_kuliah_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.kelas_kuliah
    ADD CONSTRAINT kelas_kuliah_tahun_akademik_semester_kurikulum_kode_mk_kela_key UNIQUE (tahun_akademik, semester, kurikulum, kode_mk, kelas);

ALTER TABLE ONLY public.kelas_pertemuan
    ADD CONSTRAINT kelas_pertemuan_kelas_id_pertemuan_ke_key UNIQUE (kelas_id, pertemuan_ke);

ALTER TABLE ONLY public.kelas_pertemuan
    ADD CONSTRAINT kelas_pertemuan_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.koordinator
    ADD CONSTRAINT koordinator_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.kp_bimbingan
    ADD CONSTRAINT kp_bimbingan_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.kp_dispensasi
    ADD CONSTRAINT kp_dispensasi_kode_verifikasi_key UNIQUE (kode_verifikasi);

ALTER TABLE ONLY public.kp_dispensasi
    ADD CONSTRAINT kp_dispensasi_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.kp_instansi_keputusan
    ADD CONSTRAINT kp_instansi_keputusan_pkey PRIMARY KEY (kunci);

ALTER TABLE ONLY public.kp_kuota
    ADD CONSTRAINT kp_kuota_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.kp_seminar
    ADD CONSTRAINT kp_seminar_pkey PRIMARY KEY (pengajuan_id);

ALTER TABLE ONLY public.kp_tolak_instansi
    ADD CONSTRAINT kp_tolak_instansi_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.kunjungan_publik
    ADD CONSTRAINT kunjungan_publik_pkey PRIMARY KEY (tanggal, halaman, rujukan, peristiwa);

ALTER TABLE ONLY public.lab_alat
    ADD CONSTRAINT lab_alat_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.lab_induksi_k3
    ADD CONSTRAINT lab_induksi_k3_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.lab_klien
    ADD CONSTRAINT lab_klien_laboratorium_id_instansi_pekerjaan_tahun_key UNIQUE (laboratorium_id, instansi, pekerjaan, tahun);

ALTER TABLE ONLY public.lab_klien
    ADD CONSTRAINT lab_klien_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.lab_layanan
    ADD CONSTRAINT lab_layanan_laboratorium_id_nama_key UNIQUE (laboratorium_id, nama);

ALTER TABLE ONLY public.lab_layanan
    ADD CONSTRAINT lab_layanan_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.lab_perawatan
    ADD CONSTRAINT lab_perawatan_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.lab_permintaan
    ADD CONSTRAINT lab_permintaan_kode_key UNIQUE (kode);

ALTER TABLE ONLY public.lab_permintaan
    ADD CONSTRAINT lab_permintaan_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.lab_pinjam
    ADD CONSTRAINT lab_pinjam_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.lab_sertifikat
    ADD CONSTRAINT lab_sertifikat_laboratorium_id_nama_key UNIQUE (laboratorium_id, nama);

ALTER TABLE ONLY public.lab_sertifikat
    ADD CONSTRAINT lab_sertifikat_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.laboratorium
    ADD CONSTRAINT laboratorium_nama_key UNIQUE (nama);

ALTER TABLE ONLY public.laboratorium
    ADD CONSTRAINT laboratorium_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.laporan_semester
    ADD CONSTRAINT laporan_semester_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.laporan_semester
    ADD CONSTRAINT laporan_semester_tahun_akademik_semester_key UNIQUE (tahun_akademik, semester);

ALTER TABLE ONLY public.layanan_kunci
    ADD CONSTRAINT layanan_kunci_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.layanan_nilai
    ADD CONSTRAINT layanan_nilai_pkey PRIMARY KEY (pengajuan_id);

ALTER TABLE ONLY public.led_narasi
    ADD CONSTRAINT led_narasi_pkey PRIMARY KEY (kunci);

ALTER TABLE ONLY public.led_penugasan
    ADD CONSTRAINT led_penugasan_pkey PRIMARY KEY (kelompok);

ALTER TABLE ONLY public.led_tim
    ADD CONSTRAINT led_tim_dosen_id_key UNIQUE (dosen_id);

ALTER TABLE ONLY public.led_tim
    ADD CONSTRAINT led_tim_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.lkps_bimbingan_utama
    ADD CONSTRAINT lkps_bimbingan_utama_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.lkps_bimbingan_utama
    ADD CONSTRAINT lkps_bimbingan_utama_unik UNIQUE (nidn, tahun_akademik);

ALTER TABLE ONLY public.lkps_bkd
    ADD CONSTRAINT lkps_bkd_nidn_tahun_akademik_semester_key UNIQUE (nidn, tahun_akademik, semester);

ALTER TABLE ONLY public.lkps_bkd
    ADD CONSTRAINT lkps_bkd_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.lkps_bukti
    ADD CONSTRAINT lkps_bukti_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.lkps_dokumen_k3l
    ADD CONSTRAINT lkps_dokumen_k3l_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.lkps_fasilitas_k3l
    ADD CONSTRAINT lkps_fasilitas_k3l_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.lkps_kepuasan_pengguna
    ADD CONSTRAINT lkps_kepuasan_pengguna_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.lkps_kepuasan_pengguna
    ADD CONSTRAINT lkps_kepuasan_pengguna_tahun_akademik_aspek_key UNIQUE (tahun_akademik, aspek);

ALTER TABLE ONLY public.lkps_kerjasama
    ADD CONSTRAINT lkps_kerjasama_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.lkps_keuangan
    ADD CONSTRAINT lkps_keuangan_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.lkps_keuangan
    ADD CONSTRAINT lkps_keuangan_unik UNIQUE (tahun_akademik, pos);

ALTER TABLE ONLY public.lkps_kohort_lulusan
    ADD CONSTRAINT lkps_kohort_lulusan_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.lkps_kohort_lulusan
    ADD CONSTRAINT lkps_kohort_lulusan_tahun_masuk_key UNIQUE (tahun_masuk);

ALTER TABLE ONLY public.lkps_luaran_mahasiswa
    ADD CONSTRAINT lkps_luaran_mahasiswa_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.lkps_mahasiswa_angkatan
    ADD CONSTRAINT lkps_mahasiswa_angkatan_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.lkps_mahasiswa_angkatan
    ADD CONSTRAINT lkps_mahasiswa_angkatan_tahun_akademik_key UNIQUE (tahun_akademik);

ALTER TABLE ONLY public.lkps_mahasiswa_ta
    ADD CONSTRAINT lkps_mahasiswa_ta_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.lkps_mahasiswa_ta
    ADD CONSTRAINT lkps_mahasiswa_ta_tahun_akademik_key UNIQUE (tahun_akademik);

ALTER TABLE ONLY public.lkps_penggunaan_dana
    ADD CONSTRAINT lkps_penggunaan_dana_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.lkps_penggunaan_dana
    ADD CONSTRAINT lkps_penggunaan_dana_tahun_akademik_jenis_key UNIQUE (tahun_akademik, jenis);

ALTER TABLE ONLY public.lkps_peta_jalan
    ADD CONSTRAINT lkps_peta_jalan_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.lkps_prasarana
    ADD CONSTRAINT lkps_prasarana_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.lkps_prestasi_mahasiswa
    ADD CONSTRAINT lkps_prestasi_mahasiswa_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.lkps_prodi_upps
    ADD CONSTRAINT lkps_prodi_upps_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.lkps_publikasi_mahasiswa
    ADD CONSTRAINT lkps_publikasi_mahasiswa_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.lkps_sarana_standar
    ADD CONSTRAINT lkps_sarana_standar_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.lkps_spmi_ppepp
    ADD CONSTRAINT lkps_spmi_ppepp_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.lkps_spmi_ppepp
    ADD CONSTRAINT lkps_spmi_ppepp_tahap_key UNIQUE (tahap);

ALTER TABLE ONLY public.lkps_target_kinerja
    ADD CONSTRAINT lkps_target_kinerja_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.lkps_tendik
    ADD CONSTRAINT lkps_tendik_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.lkps_tracer_lulusan
    ADD CONSTRAINT lkps_tracer_lulusan_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.lkps_tracer_lulusan
    ADD CONSTRAINT lkps_tracer_lulusan_tahun_lulus_key UNIQUE (tahun_lulus);

ALTER TABLE ONLY public.lkps_vmts
    ADD CONSTRAINT lkps_vmts_jenis_key UNIQUE (jenis);

ALTER TABLE ONLY public.lkps_vmts
    ADD CONSTRAINT lkps_vmts_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.lowongan
    ADD CONSTRAINT lowongan_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.mahasiswa
    ADD CONSTRAINT mahasiswa_pkey PRIMARY KEY (nim);

ALTER TABLE ONLY public.mahasiswa_semester
    ADD CONSTRAINT mahasiswa_semester_pkey PRIMARY KEY (nim, ts, semester);

ALTER TABLE ONLY public.masukan_mahasiswa
    ADD CONSTRAINT masukan_mahasiswa_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.mhs_ajakan_terkirim
    ADD CONSTRAINT mhs_ajakan_terkirim_pkey PRIMARY KEY (pengajuan_id, jenis, acuan);

ALTER TABLE ONLY public.mhs_email_alt
    ADD CONSTRAINT mhs_email_alt_calon_hash_key UNIQUE (calon_hash);

ALTER TABLE ONLY public.mhs_email_alt
    ADD CONSTRAINT mhs_email_alt_pkey PRIMARY KEY (nim);

ALTER TABLE ONLY public.mhs_email_alt_riwayat
    ADD CONSTRAINT mhs_email_alt_riwayat_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.mhs_kabar_antre
    ADD CONSTRAINT mhs_kabar_antre_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.mk_koordinator_semester
    ADD CONSTRAINT mk_koordinator_semester_pkey PRIMARY KEY (kurikulum, kode_mk, tahun_akademik, semester);

ALTER TABLE ONLY public.mk_padanan_sah_log
    ADD CONSTRAINT mk_padanan_sah_log_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.mk_padanan_sah
    ADD CONSTRAINT mk_padanan_sah_pkey PRIMARY KEY (kurikulum_lama, kurikulum_baru);

ALTER TABLE ONLY public.mk_rps_pengesahan
    ADD CONSTRAINT mk_rps_pengesahan_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.mk_rps
    ADD CONSTRAINT mk_rps_pkey PRIMARY KEY (kurikulum, kode_mk);

ALTER TABLE ONLY public.mk_rps_review
    ADD CONSTRAINT mk_rps_review_kurikulum_kode_mk_reviewer_id_key UNIQUE (kurikulum, kode_mk, reviewer_id);

ALTER TABLE ONLY public.mk_rps_review
    ADD CONSTRAINT mk_rps_review_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.mk_rps_riwayat
    ADD CONSTRAINT mk_rps_riwayat_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.mk_rps_tinjauan
    ADD CONSTRAINT mk_rps_tinjauan_kurikulum_kode_mk_tahun_akademik_semester_key UNIQUE (kurikulum, kode_mk, tahun_akademik, semester);

ALTER TABLE ONLY public.mk_rps_tinjauan_log
    ADD CONSTRAINT mk_rps_tinjauan_log_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.mk_rps_tinjauan
    ADD CONSTRAINT mk_rps_tinjauan_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.mk_rps_ttd
    ADD CONSTRAINT mk_rps_ttd_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.mk_silabus_log
    ADD CONSTRAINT mk_silabus_log_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.mk_silabus
    ADD CONSTRAINT mk_silabus_pkey PRIMARY KEY (kurikulum, kode_mk);

ALTER TABLE ONLY public.mk_struktur
    ADD CONSTRAINT mk_struktur_pkey PRIMARY KEY (kurikulum, kode_mk);

ALTER TABLE ONLY public.mk_struktur_riwayat
    ADD CONSTRAINT mk_struktur_riwayat_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.pemakaian_halaman
    ADD CONSTRAINT pemakaian_halaman_pkey PRIMARY KEY (tanggal, halaman, dosen_id);

ALTER TABLE ONLY public.pemakaian_harian
    ADD CONSTRAINT pemakaian_harian_pkey PRIMARY KEY (tanggal);

ALTER TABLE ONLY public.pemangku_masukan
    ADD CONSTRAINT pemangku_masukan_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.pemangku
    ADD CONSTRAINT pemangku_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.pengajuan_berkas
    ADD CONSTRAINT pengajuan_berkas_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.pengajuan_mahasiswa
    ADD CONSTRAINT pengajuan_mahasiswa_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.pengajuan_mahasiswa
    ADD CONSTRAINT pengajuan_mahasiswa_token_hash_key UNIQUE (token_hash);

ALTER TABLE ONLY public.pengajuan_riwayat
    ADD CONSTRAINT pengajuan_riwayat_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.pengajuan_token_lain
    ADD CONSTRAINT pengajuan_token_lain_pkey PRIMARY KEY (token_hash);

ALTER TABLE ONLY public.pengaturan
    ADD CONSTRAINT pengaturan_pkey PRIMARY KEY (kunci);

ALTER TABLE ONLY public.pengelola_prodi
    ADD CONSTRAINT pengelola_prodi_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.pengumuman_mahasiswa
    ADD CONSTRAINT pengumuman_mahasiswa_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.peringatan_keamanan
    ADD CONSTRAINT peringatan_keamanan_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.perwalian_catatan
    ADD CONSTRAINT perwalian_catatan_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.pintasan_saya
    ADD CONSTRAINT pintasan_saya_pkey PRIMARY KEY (dosen_id);

ALTER TABLE ONLY public.portofolio_berkas
    ADD CONSTRAINT portofolio_berkas_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.potret_skor
    ADD CONSTRAINT potret_skor_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.profil_prodi
    ADD CONSTRAINT profil_prodi_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.rapat_peserta
    ADD CONSTRAINT rapat_peserta_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.rapat
    ADD CONSTRAINT rapat_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.rapat_tindak
    ADD CONSTRAINT rapat_tindak_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.rapat
    ADD CONSTRAINT rapat_token_hadir_key UNIQUE (token_hadir);

ALTER TABLE ONLY public.ref_bidang_keahlian
    ADD CONSTRAINT ref_bidang_keahlian_kode_key UNIQUE (kode);

ALTER TABLE ONLY public.ref_bidang_keahlian
    ADD CONSTRAINT ref_bidang_keahlian_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.ref_cpl_korelasi
    ADD CONSTRAINT ref_cpl_korelasi_kurikulum_asal_cpl_asal_kurikulum_tujuan_c_key UNIQUE (kurikulum_asal, cpl_asal, kurikulum_tujuan, cpl_tujuan);

ALTER TABLE ONLY public.ref_cpl_korelasi
    ADD CONSTRAINT ref_cpl_korelasi_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.ref_cpl
    ADD CONSTRAINT ref_cpl_kurikulum_kode_key UNIQUE (kurikulum, kode);

ALTER TABLE ONLY public.ref_cpl
    ADD CONSTRAINT ref_cpl_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.ref_kata_visi
    ADD CONSTRAINT ref_kata_visi_pkey PRIMARY KEY (kata);

ALTER TABLE ONLY public.ref_kategori_publikasi
    ADD CONSTRAINT ref_kategori_publikasi_pkey PRIMARY KEY (kode);

ALTER TABLE ONLY public.ref_kelompok_dana
    ADD CONSTRAINT ref_kelompok_dana_pkey PRIMARY KEY (kode);

ALTER TABLE ONLY public.ref_mata_kuliah
    ADD CONSTRAINT ref_mata_kuliah_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.ref_mk_cpl
    ADD CONSTRAINT ref_mk_cpl_kurikulum_kode_mk_cpl_key UNIQUE (kurikulum, kode_mk, cpl);

ALTER TABLE ONLY public.ref_mk_cpl
    ADD CONSTRAINT ref_mk_cpl_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.ref_mk_padanan
    ADD CONSTRAINT ref_mk_padanan_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.ref_profil_lulusan
    ADD CONSTRAINT ref_profil_lulusan_kurikulum_kode_key UNIQUE (kurikulum, kode);

ALTER TABLE ONLY public.ref_profil_lulusan
    ADD CONSTRAINT ref_profil_lulusan_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.ref_skema_dana
    ADD CONSTRAINT ref_skema_dana_pkey PRIMARY KEY (kode);

ALTER TABLE ONLY public.ref_tema_peta_jalan
    ADD CONSTRAINT ref_tema_peta_jalan_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.ref_topik_keahlian
    ADD CONSTRAINT ref_topik_keahlian_kode_key UNIQUE (kode);

ALTER TABLE ONLY public.ref_topik_keahlian
    ADD CONSTRAINT ref_topik_keahlian_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.sdm_rencana
    ADD CONSTRAINT sdm_rencana_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.sidik_pdf
    ADD CONSTRAINT sidik_pdf_pkey PRIMARY KEY (sidik);

ALTER TABLE ONLY public.soal_validasi
    ADD CONSTRAINT soal_validasi_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.soal_validasi
    ADD CONSTRAINT soal_validasi_tahun_akademik_semester_kurikulum_kode_mk_ase_key UNIQUE (tahun_akademik, semester, kurikulum, kode_mk, asesmen);

ALTER TABLE ONLY public.spmi_capaian
    ADD CONSTRAINT spmi_capaian_pkey PRIMARY KEY (standar_id, tahun_ts);

ALTER TABLE ONLY public.spmi_standar
    ADD CONSTRAINT spmi_standar_kode_key UNIQUE (kode);

ALTER TABLE ONLY public.spmi_standar
    ADD CONSTRAINT spmi_standar_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.spmi_standar_revisi
    ADD CONSTRAINT spmi_standar_revisi_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.status_sistem
    ADD CONSTRAINT status_sistem_pkey PRIMARY KEY (kunci);

ALTER TABLE ONLY public.surat_jejak
    ADD CONSTRAINT surat_jejak_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.surat_jenis
    ADD CONSTRAINT surat_jenis_pkey PRIMARY KEY (kode);

ALTER TABLE ONLY public.surat_kabar
    ADD CONSTRAINT surat_kabar_pkey PRIMARY KEY (surat_id, dosen_id);

ALTER TABLE ONLY public.surat_nomor_urut
    ADD CONSTRAINT surat_nomor_urut_pkey PRIMARY KEY (urutan, tahun);

ALTER TABLE ONLY public.surat
    ADD CONSTRAINT surat_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.survei_jawaban
    ADD CONSTRAINT survei_jawaban_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.survei_jawaban
    ADD CONSTRAINT survei_jawaban_survei_id_klien_key UNIQUE (survei_id, klien);

ALTER TABLE ONLY public.survei
    ADD CONSTRAINT survei_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.survei
    ADD CONSTRAINT survei_token_key UNIQUE (token);

ALTER TABLE ONLY public.ta_arsip
    ADD CONSTRAINT ta_arsip_pkey PRIMARY KEY (nim);

ALTER TABLE ONLY public.ta_berkas
    ADD CONSTRAINT ta_berkas_pkey PRIMARY KEY (tahap, kode);

ALTER TABLE ONLY public.ta_bimbingan
    ADD CONSTRAINT ta_bimbingan_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.ta_kecuali_urutan
    ADD CONSTRAINT ta_kecuali_urutan_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.ta_kk_dekat
    ADD CONSTRAINT ta_kk_dekat_pkey PRIMARY KEY (kk_a, kk_b);

ALTER TABLE ONLY public.ta_kuota
    ADD CONSTRAINT ta_kuota_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.ta_nilai
    ADD CONSTRAINT ta_nilai_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.ta_pengingat_terkirim
    ADD CONSTRAINT ta_pengingat_terkirim_pkey PRIMARY KEY (jadwal_id, jenis, tanggal);

ALTER TABLE ONLY public.ta_rubrik
    ADD CONSTRAINT ta_rubrik_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.ta_rubrik
    ADD CONSTRAINT ta_rubrik_tahap_versi_key UNIQUE (tahap, versi);

ALTER TABLE ONLY public.ta_syarat_bimbingan
    ADD CONSTRAINT ta_syarat_bimbingan_pkey PRIMARY KEY (tahap);

ALTER TABLE ONLY public.ta_ubah
    ADD CONSTRAINT ta_ubah_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.ta_ubah_ttd
    ADD CONSTRAINT ta_ubah_ttd_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.tanya_jawab
    ADD CONSTRAINT tanya_jawab_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.target_baku
    ADD CONSTRAINT target_baku_pkey PRIMARY KEY (tahun, jabatan, indikator);

ALTER TABLE ONLY public.target_dosen
    ADD CONSTRAINT target_dosen_pkey PRIMARY KEY (tahun, dosen_id, indikator);

ALTER TABLE ONLY public.tautan_ami
    ADD CONSTRAINT tautan_ami_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.tautan_ami
    ADD CONSTRAINT tautan_ami_token_key UNIQUE (token);

ALTER TABLE ONLY public.templat_email
    ADD CONSTRAINT templat_email_pkey PRIMARY KEY (kunci);

ALTER TABLE ONLY public.testimoni
    ADD CONSTRAINT testimoni_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.ttd_dokumen
    ADD CONSTRAINT ttd_dokumen_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.ttd_qr
    ADD CONSTRAINT ttd_qr_pkey PRIMARY KEY (kode);

ALTER TABLE ONLY public.ttd_spesimen
    ADD CONSTRAINT ttd_spesimen_pkey PRIMARY KEY (dosen_id);

ALTER TABLE ONLY public.ujian_jadwal
    ADD CONSTRAINT ujian_jadwal_kelas_id_jenis_key UNIQUE (kelas_id, jenis);

ALTER TABLE ONLY public.ujian_jadwal
    ADD CONSTRAINT ujian_jadwal_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.ujian_pengawas
    ADD CONSTRAINT ujian_pengawas_pkey PRIMARY KEY (ujian_id, dosen_id);

ALTER TABLE ONLY public.yudisium_berkas
    ADD CONSTRAINT yudisium_berkas_pkey PRIMARY KEY (kode);

ALTER TABLE ONLY public.yudisium_kabar
    ADD CONSTRAINT yudisium_kabar_pkey PRIMARY KEY (pengajuan_id);

ALTER TABLE ONLY public.yudisium_periode
    ADD CONSTRAINT yudisium_periode_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.yudisium_salinan
    ADD CONSTRAINT yudisium_salinan_pkey PRIMARY KEY (id);

CREATE INDEX agenda_tugas_mulai ON public.agenda_tugas USING btree (status, mulai);

CREATE UNIQUE INDEX ajuan_bkd_menunggu ON public.ajuan_bkd USING btree (bkd_id) WHERE (status = 'menunggu'::text);

CREATE UNIQUE INDEX ajuan_prestasi_menunggu ON public.ajuan_prestasi USING btree (prestasi_id) WHERE (status = 'menunggu'::text);

CREATE UNIQUE INDEX ajuan_ubah_karya_menunggu ON public.ajuan_ubah USING btree (karya_id) WHERE ((status = 'menunggu'::text) AND (karya_id IS NOT NULL));

CREATE UNIQUE INDEX ajuan_ubah_profil_menunggu ON public.ajuan_ubah USING btree (dosen_id) WHERE ((status = 'menunggu'::text) AND (dosen_id IS NOT NULL));

CREATE INDEX butir_bukti_butir ON public.butir_bukti USING btree (butir);

CREATE INDEX butir_bukti_sha256 ON public.butir_bukti USING btree (sha256) WHERE (sha256 IS NOT NULL);

CREATE UNIQUE INDEX butir_bukti_unik_dokumen ON public.butir_bukti USING btree (butir, COALESCE((unsur)::integer, 0), dokumen_id) WHERE (dokumen_id IS NOT NULL);

CREATE UNIQUE INDEX butir_bukti_unik_jenis ON public.butir_bukti USING btree (butir, COALESCE((unsur)::integer, 0), jenis_dokumen) WHERE (jenis_dokumen IS NOT NULL);

CREATE INDEX cpl_berkas_kelas ON public.cpl_berkas USING btree (kelas_id, diunggah DESC);

CREATE INDEX dokumen_sha256 ON public.dokumen USING btree (sha256) WHERE (sha256 IS NOT NULL);

CREATE INDEX dosen_berhalangan_rentang_tanggal ON public.dosen_berhalangan_rentang USING btree (selesai, mulai);

CREATE UNIQUE INDEX dosen_berhalangan_tgl_unik ON public.dosen_berhalangan_tgl USING btree (dosen_id, tanggal, COALESCE(slot_id, (0)::bigint));

CREATE UNIQUE INDEX dosen_email_alternatif_unik ON public.dosen USING btree (lower(email_alternatif)) WHERE (email_alternatif IS NOT NULL);

CREATE INDEX evaluasi_mk_dosen ON public.evaluasi_mk USING btree (dosen_id);

CREATE INDEX evaluasi_tindak_evaluasi ON public.evaluasi_tindak USING btree (evaluasi_id);

CREATE INDEX evaluasi_tindak_pj ON public.evaluasi_tindak USING btree (pj_id);

CREATE INDEX hibah_ajuan_status ON public.hibah_ajuan USING btree (status, tahun_usulan);

CREATE INDEX hibah_tim_dosen ON public.hibah_tim USING btree (dosen_id);

CREATE UNIQUE INDEX hibah_tim_satu_ketua ON public.hibah_tim USING btree (ajuan_id) WHERE (peran = 'ketua'::text);

CREATE INDEX insentif_publikasi_pengajuan ON public.insentif_publikasi USING btree (pengajuan_id);

CREATE INDEX insentif_publikasi_pengklaim ON public.insentif_publikasi USING btree (pengklaim_id);

CREATE UNIQUE INDEX jadwal_ta_pengajuan ON public.jadwal_ta USING btree (pengajuan_id);

CREATE INDEX jadwal_ta_tanggal ON public.jadwal_ta USING btree (tanggal);

CREATE INDEX jejak_oleh ON public.jejak USING btree (oleh);

CREATE INDEX jejak_tabel_baris ON public.jejak USING btree (tabel, baris);

CREATE INDEX jejak_waktu ON public.jejak USING btree (waktu DESC);

CREATE INDEX kabar_kegiatan_tanggal ON public.kabar_kegiatan USING btree (tanggal DESC);

CREATE INDEX kalender_akademik_mulai ON public.kalender_akademik USING btree (mulai);

CREATE INDEX karya_bukti_karya ON public.karya_bukti USING btree (karya_id);

CREATE INDEX karya_bukti_sha256 ON public.karya_bukti USING btree (sha256) WHERE (sha256 IS NOT NULL);

CREATE UNIQUE INDEX karya_doi_unik ON public.karya USING btree (lower(TRIM(BOTH FROM doi))) WHERE ((doi IS NOT NULL) AND (TRIM(BOTH FROM doi) <> ''::text));

CREATE INDEX karya_induk_idx ON public.karya USING btree (induk_id);

CREATE INDEX karya_judul_norm ON public.karya USING btree (judul_norm);

CREATE INDEX karya_kat ON public.karya USING btree (kategori, status);

CREATE INDEX karya_kerjasama_idx ON public.karya USING btree (kerjasama_id);

CREATE INDEX karya_mitra_kolom_lama ON public.karya USING btree (lower(TRIM(BOTH FROM mitra_institusi))) WHERE ((mitra_institusi IS NOT NULL) AND (TRIM(BOTH FROM mitra_institusi) <> ''::text));

CREATE INDEX karya_skema ON public.karya USING btree (skema_kode);

CREATE INDEX karya_sub_jenis ON public.karya USING btree (kategori, sub_jenis) WHERE (sub_jenis IS NOT NULL);

CREATE INDEX karya_tahun ON public.karya USING btree (tahun);

CREATE INDEX kegiatan_dosen_dosen ON public.kegiatan_dosen USING btree (dosen_id);

CREATE INDEX kegiatan_mulai ON public.kegiatan USING btree (mulai);

CREATE INDEX kelas_batal_kelas ON public.kelas_batal USING btree (kelas_id);

CREATE INDEX kelas_dosen_dosen ON public.kelas_dosen USING btree (dosen_id);

CREATE UNIQUE INDEX kelas_dosen_satu_koordinator ON public.kelas_dosen USING btree (kelas_id) WHERE (peran = 'koordinator'::text);

CREATE INDEX kelas_kuliah_periode ON public.kelas_kuliah USING btree (tahun_akademik, semester);

CREATE INDEX kelas_pertemuan_kelas ON public.kelas_pertemuan USING btree (kelas_id);

CREATE INDEX km_karya ON public.karya_mahasiswa USING btree (karya_id);

CREATE INDEX km_koresp ON public.karya_mahasiswa USING btree (korespondensi) WHERE korespondensi;

CREATE INDEX km_nim ON public.karya_mahasiswa USING btree (nim);

CREATE INDEX km_nim_baku ON public.karya_mahasiswa USING btree (public.nim_baku(nim));

CREATE INDEX kmi_karya ON public.karya_mitra USING btree (karya_id);

CREATE INDEX kmi_nama ON public.karya_mitra USING btree (lower(TRIM(BOTH FROM institusi)));

CREATE UNIQUE INDEX kmi_unik ON public.karya_mitra USING btree (karya_id, lower(TRIM(BOTH FROM institusi)));

CREATE INDEX koordinator_dosen ON public.koordinator USING btree (dosen_id);

CREATE INDEX kp_bimbingan_pengajuan ON public.kp_bimbingan USING btree (pengajuan_id, tanggal);

CREATE INDEX kp_dispensasi_pengajuan ON public.kp_dispensasi USING btree (pengajuan_id);

CREATE INDEX kp_dosen ON public.karya_penulis USING btree (dosen_id);

CREATE INDEX kp_koresp ON public.karya_penulis USING btree (korespondensi) WHERE korespondensi;

CREATE UNIQUE INDEX kp_kuota_unik ON public.kp_kuota USING btree (ts, COALESCE(dosen_id, '00000000-0000-0000-0000-000000000000'::uuid));

CREATE INDEX kp_tolak_instansi_pengajuan ON public.kp_tolak_instansi USING btree (pengajuan_id);

CREATE INDEX lab_alat_lab ON public.lab_alat USING btree (laboratorium_id);

CREATE INDEX lab_induksi_lab ON public.lab_induksi_k3 USING btree (laboratorium_id, tanggal);

CREATE INDEX lab_klien_lab ON public.lab_klien USING btree (laboratorium_id, tahun DESC);

CREATE INDEX lab_layanan_lab ON public.lab_layanan USING btree (laboratorium_id, urutan);

CREATE INDEX lab_perawatan_alat ON public.lab_perawatan USING btree (alat_id, tanggal);

CREATE INDEX lab_permintaan_email ON public.lab_permintaan USING btree (lower(email), status);

CREATE INDEX lab_permintaan_lab ON public.lab_permintaan USING btree (laboratorium_id, status);

CREATE INDEX lab_pinjam_alat ON public.lab_pinjam USING btree (alat_id);

CREATE UNIQUE INDEX lab_pinjam_kode ON public.lab_pinjam USING btree (kode) WHERE (kode IS NOT NULL);

CREATE INDEX lab_pinjam_status ON public.lab_pinjam USING btree (status);

CREATE INDEX lab_sertifikat_lab ON public.lab_sertifikat USING btree (laboratorium_id);

CREATE UNIQUE INDEX laporan_semester_kode ON public.laporan_semester USING btree (kode_verifikasi) WHERE (kode_verifikasi IS NOT NULL);

CREATE INDEX lkps_bukti_baris ON public.lkps_bukti USING btree (tabel, baris_id);

CREATE UNIQUE INDEX lkps_bukti_dokumen_unik ON public.lkps_bukti USING btree (tabel, baris_id, dokumen_id) WHERE (dokumen_id IS NOT NULL);

CREATE INDEX lkps_bukti_sha256 ON public.lkps_bukti USING btree (sha256) WHERE (sha256 IS NOT NULL);

CREATE INDEX lkps_prestasi_status ON public.lkps_prestasi_mahasiswa USING btree (status);

CREATE INDEX lowongan_status ON public.lowongan USING btree (status, batas);

CREATE INDEX mahasiswa_semester_wali ON public.mahasiswa_semester USING btree (wali_id, ts, semester);

CREATE INDEX masukan_mahasiswa_dikirim ON public.masukan_mahasiswa USING btree (dikirim DESC);

CREATE UNIQUE INDEX masukan_mahasiswa_kode ON public.masukan_mahasiswa USING btree (kode);

CREATE INDEX mhs_email_alt_riwayat_nim ON public.mhs_email_alt_riwayat USING btree (nim, waktu DESC);

CREATE INDEX mhs_kabar_antre_tunggu ON public.mhs_kabar_antre USING btree (dibuat) WHERE (selesai IS NULL);

CREATE INDEX mk_padanan_sah_log_pasangan ON public.mk_padanan_sah_log USING btree (kurikulum_lama, kurikulum_baru, pada DESC);

CREATE UNIQUE INDEX mk_rps_kode_verifikasi ON public.mk_rps USING btree (kode_verifikasi) WHERE (kode_verifikasi IS NOT NULL);

CREATE INDEX mk_rps_pengesahan_mk ON public.mk_rps_pengesahan USING btree (kurikulum, kode_mk, waktu);

CREATE INDEX mk_rps_review_reviewer ON public.mk_rps_review USING btree (reviewer_id);

CREATE INDEX mk_rps_riwayat_mk ON public.mk_rps_riwayat USING btree (kurikulum, kode_mk, waktu DESC);

CREATE INDEX mk_rps_tinjauan_log_t ON public.mk_rps_tinjauan_log USING btree (tinjauan_id, waktu);

CREATE INDEX mk_rps_ttd_mk ON public.mk_rps_ttd USING btree (kurikulum, kode_mk, waktu DESC);

CREATE INDEX mk_silabus_log_mk ON public.mk_silabus_log USING btree (kurikulum, kode_mk, id);

CREATE INDEX mk_struktur_riwayat_mk ON public.mk_struktur_riwayat USING btree (kurikulum, kode_mk, waktu DESC);

CREATE INDEX pemangku_masukan_tanggal ON public.pemangku_masukan USING btree (tanggal);

CREATE INDEX pengajuan_berkas_induk ON public.pengajuan_berkas USING btree (pengajuan_id);

CREATE INDEX pengajuan_mahasiswa_nim ON public.pengajuan_mahasiswa USING btree (nim);

CREATE INDEX pengajuan_mahasiswa_status ON public.pengajuan_mahasiswa USING btree (status);

CREATE INDEX pengajuan_riwayat_induk ON public.pengajuan_riwayat USING btree (pengajuan_id, waktu);

CREATE INDEX pengajuan_token_lain_asal ON public.pengajuan_token_lain USING btree (asal_id);

CREATE INDEX pengajuan_token_lain_tujuan ON public.pengajuan_token_lain USING btree (pengajuan_id);

CREATE INDEX peringatan_keamanan_belum ON public.peringatan_keamanan USING btree (id) WHERE (dikirim IS NULL);

CREATE INDEX perwalian_catatan_nim ON public.perwalian_catatan USING btree (nim, ts, semester);

CREATE INDEX portofolio_berkas_mk ON public.portofolio_berkas USING btree (tahun_akademik, semester, kode_mk);

CREATE UNIQUE INDEX potret_skor_otomatis_bulan ON public.potret_skor USING btree (bulan) WHERE otomatis;

CREATE UNIQUE INDEX rapat_peserta_dosen ON public.rapat_peserta USING btree (rapat_id, dosen_id) WHERE (dosen_id IS NOT NULL);

CREATE UNIQUE INDEX rapat_peserta_klien ON public.rapat_peserta USING btree (rapat_id, klien) WHERE (klien IS NOT NULL);

CREATE INDEX rapat_tanggal ON public.rapat USING btree (tanggal DESC);

CREATE INDEX rapat_tindak_pj ON public.rapat_tindak USING btree (pj_dosen_id);

CREATE INDEX rapat_tindak_rapat ON public.rapat_tindak USING btree (rapat_id, urutan);

CREATE INDEX ref_cpl_korelasi_tujuan ON public.ref_cpl_korelasi USING btree (kurikulum_tujuan, cpl_tujuan);

CREATE UNIQUE INDEX ref_mata_kuliah_id ON public.ref_mata_kuliah USING btree (id);

CREATE UNIQUE INDEX ref_mata_kuliah_kurikulum_kode ON public.ref_mata_kuliah USING btree (kurikulum, kode);

CREATE INDEX ref_mk_cpl_cpl ON public.ref_mk_cpl USING btree (kurikulum, cpl);

CREATE UNIQUE INDEX ref_mk_padanan_unik ON public.ref_mk_padanan USING btree (kurikulum_lama, kode_lama, COALESCE(kode_baru, ''::text));

CREATE INDEX ref_topik_keahlian_bidang ON public.ref_topik_keahlian USING btree (bidang, urutan);

CREATE INDEX sdm_rencana_dosen ON public.sdm_rencana USING btree (dosen_id);

CREATE INDEX sdm_rencana_tahun ON public.sdm_rencana USING btree (tahun_target);

CREATE INDEX sidik_pdf_kode ON public.sidik_pdf USING btree (kode);

CREATE INDEX spmi_standar_revisi_standar ON public.spmi_standar_revisi USING btree (standar_id);

CREATE INDEX surat_jejak_surat ON public.surat_jejak USING btree (surat_id);

CREATE INDEX surat_kategori_semester ON public.surat USING btree (kategori, tahun_akademik, semester);

CREATE UNIQUE INDEX surat_kode_verifikasi ON public.surat USING btree (kode_verifikasi) WHERE (kode_verifikasi IS NOT NULL);

CREATE UNIQUE INDEX surat_nomor_unik ON public.surat USING btree (nomor) WHERE (nomor IS NOT NULL);

CREATE INDEX surat_tanggal ON public.surat USING btree (tanggal);

CREATE INDEX ta_bimbingan_nim ON public.ta_bimbingan USING btree (upper(btrim(nim)), tanggal);

CREATE UNIQUE INDEX ta_kecuali_urutan_nim_tahap ON public.ta_kecuali_urutan USING btree (upper(btrim(nim)), tahap);

CREATE UNIQUE INDEX ta_kuota_unik_smt ON public.ta_kuota USING btree (ts, semester, COALESCE(dosen_id, '00000000-0000-0000-0000-000000000000'::uuid));

CREATE UNIQUE INDEX ta_nilai_penilai ON public.ta_nilai USING btree (jadwal_id, bagian, COALESCE(penilai_nidn, ('luar:'::text || lower(btrim(penilai_nama)))));

CREATE INDEX ta_ubah_pengajuan ON public.ta_ubah USING btree (pengajuan_id);

CREATE INDEX ta_ubah_ttd_dosen ON public.ta_ubah_ttd USING btree (dosen_id);

CREATE INDEX ta_ubah_ttd_ubah ON public.ta_ubah_ttd USING btree (ubah_id);

CREATE INDEX target_dosen_dosen ON public.target_dosen USING btree (dosen_id);

CREATE INDEX ttd_dokumen_status ON public.ttd_dokumen USING btree (status, diajukan DESC);

CREATE INDEX ttd_qr_ref ON public.ttd_qr USING btree (jenis, ref_id);

CREATE INDEX ujian_jadwal_tanggal ON public.ujian_jadwal USING btree (tanggal);

CREATE UNIQUE INDEX yudisium_salinan_unik ON public.yudisium_salinan USING btree (berkas_id, folder_id) WHERE (berkas_id IS NOT NULL);

CREATE TRIGGER agenda_cap BEFORE INSERT OR UPDATE ON public.agenda_tugas FOR EACH ROW EXECUTE FUNCTION public.agenda_cap();

CREATE TRIGGER agenda_ulang AFTER INSERT OR UPDATE OF status ON public.agenda_tugas FOR EACH ROW EXECUTE FUNCTION public.agenda_ulang();

CREATE TRIGGER asisten_rapikan BEFORE INSERT OR UPDATE ON public.asisten_lamaran FOR EACH ROW EXECUTE FUNCTION public.asisten_rapikan();

CREATE TRIGGER asisten_rapikan BEFORE INSERT OR UPDATE ON public.asisten_rekrutmen FOR EACH ROW EXECUTE FUNCTION public.asisten_rapikan();

CREATE TRIGGER cabut_token_lain AFTER UPDATE OF tautan_dikirim ON public.pengajuan_mahasiswa FOR EACH ROW WHEN ((new.tautan_dikirim IS DISTINCT FROM old.tautan_dikirim)) EXECUTE FUNCTION public.mhs_cabut_token_lain();

CREATE TRIGGER catat_jejak AFTER INSERT OR DELETE OR UPDATE ON public.agenda_tugas FOR EACH ROW EXECUTE FUNCTION public.catat_jejak();

CREATE TRIGGER catat_jejak AFTER INSERT OR DELETE OR UPDATE ON public.ami_temuan FOR EACH ROW EXECUTE FUNCTION public.catat_jejak();

CREATE TRIGGER catat_jejak AFTER INSERT OR DELETE OR UPDATE ON public.berhalangan_konfirmasi FOR EACH ROW EXECUTE FUNCTION public.catat_jejak();

CREATE TRIGGER catat_jejak AFTER INSERT OR DELETE OR UPDATE ON public.butir_bukti FOR EACH ROW EXECUTE FUNCTION public.catat_jejak();

CREATE TRIGGER catat_jejak AFTER INSERT OR DELETE OR UPDATE ON public.cpl_berkas FOR EACH ROW EXECUTE FUNCTION public.catat_jejak();

CREATE TRIGGER catat_jejak AFTER INSERT OR DELETE OR UPDATE ON public.cpl_kelas FOR EACH ROW EXECUTE FUNCTION public.catat_jejak();

CREATE TRIGGER catat_jejak AFTER INSERT OR DELETE OR UPDATE ON public.cpl_ringkasan FOR EACH ROW EXECUTE FUNCTION public.catat_jejak();

CREATE TRIGGER catat_jejak AFTER INSERT OR DELETE OR UPDATE ON public.dokumen FOR EACH ROW EXECUTE FUNCTION public.catat_jejak();

CREATE TRIGGER catat_jejak AFTER INSERT OR DELETE OR UPDATE ON public.dosen FOR EACH ROW EXECUTE FUNCTION public.catat_jejak();

CREATE TRIGGER catat_jejak AFTER INSERT OR DELETE OR UPDATE ON public.dosen_berhalangan FOR EACH ROW EXECUTE FUNCTION public.catat_jejak();

CREATE TRIGGER catat_jejak AFTER INSERT OR DELETE OR UPDATE ON public.dosen_berhalangan_rentang FOR EACH ROW EXECUTE FUNCTION public.catat_jejak();

CREATE TRIGGER catat_jejak AFTER INSERT OR DELETE OR UPDATE ON public.dosen_berhalangan_tgl FOR EACH ROW EXECUTE FUNCTION public.catat_jejak();

CREATE TRIGGER catat_jejak AFTER INSERT OR DELETE OR UPDATE ON public.evaluasi_mk FOR EACH ROW EXECUTE FUNCTION public.catat_jejak();

CREATE TRIGGER catat_jejak AFTER INSERT OR DELETE OR UPDATE ON public.evaluasi_tindak FOR EACH ROW EXECUTE FUNCTION public.catat_jejak();

CREATE TRIGGER catat_jejak AFTER INSERT OR DELETE OR UPDATE ON public.karya FOR EACH ROW EXECUTE FUNCTION public.catat_jejak();

CREATE TRIGGER catat_jejak AFTER INSERT OR DELETE OR UPDATE ON public.karya_bukti FOR EACH ROW EXECUTE FUNCTION public.catat_jejak();

CREATE TRIGGER catat_jejak AFTER INSERT OR DELETE OR UPDATE ON public.karya_mahasiswa FOR EACH ROW EXECUTE FUNCTION public.catat_jejak();

CREATE TRIGGER catat_jejak AFTER INSERT OR DELETE OR UPDATE ON public.karya_mitra FOR EACH ROW EXECUTE FUNCTION public.catat_jejak();

CREATE TRIGGER catat_jejak AFTER INSERT OR DELETE OR UPDATE ON public.karya_penulis FOR EACH ROW EXECUTE FUNCTION public.catat_jejak();

CREATE TRIGGER catat_jejak AFTER INSERT OR DELETE OR UPDATE ON public.koordinator FOR EACH ROW EXECUTE FUNCTION public.catat_jejak();

CREATE TRIGGER catat_jejak AFTER INSERT OR DELETE OR UPDATE ON public.kp_bimbingan FOR EACH ROW EXECUTE FUNCTION public.catat_jejak();

CREATE TRIGGER catat_jejak AFTER INSERT OR DELETE OR UPDATE ON public.kp_dispensasi FOR EACH ROW EXECUTE FUNCTION public.catat_jejak();

CREATE TRIGGER catat_jejak AFTER INSERT OR DELETE OR UPDATE ON public.kp_seminar FOR EACH ROW EXECUTE FUNCTION public.catat_jejak();

CREATE TRIGGER catat_jejak AFTER INSERT OR DELETE OR UPDATE ON public.lab_klien FOR EACH ROW EXECUTE FUNCTION public.catat_jejak();

CREATE TRIGGER catat_jejak AFTER INSERT OR DELETE OR UPDATE ON public.lab_layanan FOR EACH ROW EXECUTE FUNCTION public.catat_jejak();

CREATE TRIGGER catat_jejak AFTER INSERT OR DELETE OR UPDATE ON public.lab_permintaan FOR EACH ROW EXECUTE FUNCTION public.catat_jejak();

CREATE TRIGGER catat_jejak AFTER INSERT OR DELETE OR UPDATE ON public.lab_sertifikat FOR EACH ROW EXECUTE FUNCTION public.catat_jejak();

CREATE TRIGGER catat_jejak AFTER INSERT OR DELETE OR UPDATE ON public.led_narasi FOR EACH ROW EXECUTE FUNCTION public.catat_jejak();

CREATE TRIGGER catat_jejak AFTER INSERT OR DELETE OR UPDATE ON public.led_penugasan FOR EACH ROW EXECUTE FUNCTION public.catat_jejak();

CREATE TRIGGER catat_jejak AFTER INSERT OR DELETE OR UPDATE ON public.led_tim FOR EACH ROW EXECUTE FUNCTION public.catat_jejak();

CREATE TRIGGER catat_jejak AFTER INSERT OR DELETE OR UPDATE ON public.lkps_bkd FOR EACH ROW EXECUTE FUNCTION public.catat_jejak();

CREATE TRIGGER catat_jejak AFTER INSERT OR DELETE OR UPDATE ON public.lkps_bukti FOR EACH ROW EXECUTE FUNCTION public.catat_jejak();

CREATE TRIGGER catat_jejak AFTER INSERT OR DELETE OR UPDATE ON public.lkps_dokumen_k3l FOR EACH ROW EXECUTE FUNCTION public.catat_jejak();

CREATE TRIGGER catat_jejak AFTER INSERT OR DELETE OR UPDATE ON public.lkps_fasilitas_k3l FOR EACH ROW EXECUTE FUNCTION public.catat_jejak();

CREATE TRIGGER catat_jejak AFTER INSERT OR DELETE OR UPDATE ON public.lkps_kepuasan_pengguna FOR EACH ROW EXECUTE FUNCTION public.catat_jejak();

CREATE TRIGGER catat_jejak AFTER INSERT OR DELETE OR UPDATE ON public.lkps_kerjasama FOR EACH ROW EXECUTE FUNCTION public.catat_jejak();

CREATE TRIGGER catat_jejak AFTER INSERT OR DELETE OR UPDATE ON public.lkps_kohort_lulusan FOR EACH ROW EXECUTE FUNCTION public.catat_jejak();

CREATE TRIGGER catat_jejak AFTER INSERT OR DELETE OR UPDATE ON public.lkps_luaran_mahasiswa FOR EACH ROW EXECUTE FUNCTION public.catat_jejak();

CREATE TRIGGER catat_jejak AFTER INSERT OR DELETE OR UPDATE ON public.lkps_mahasiswa_ta FOR EACH ROW EXECUTE FUNCTION public.catat_jejak();

CREATE TRIGGER catat_jejak AFTER INSERT OR DELETE OR UPDATE ON public.lkps_penggunaan_dana FOR EACH ROW EXECUTE FUNCTION public.catat_jejak();

CREATE TRIGGER catat_jejak AFTER INSERT OR DELETE OR UPDATE ON public.lkps_peta_jalan FOR EACH ROW EXECUTE FUNCTION public.catat_jejak();

CREATE TRIGGER catat_jejak AFTER INSERT OR DELETE OR UPDATE ON public.lkps_prasarana FOR EACH ROW EXECUTE FUNCTION public.catat_jejak();

CREATE TRIGGER catat_jejak AFTER INSERT OR DELETE OR UPDATE ON public.lkps_prestasi_mahasiswa FOR EACH ROW EXECUTE FUNCTION public.catat_jejak();

CREATE TRIGGER catat_jejak AFTER INSERT OR DELETE OR UPDATE ON public.lkps_prodi_upps FOR EACH ROW EXECUTE FUNCTION public.catat_jejak();

CREATE TRIGGER catat_jejak AFTER INSERT OR DELETE OR UPDATE ON public.lkps_publikasi_mahasiswa FOR EACH ROW EXECUTE FUNCTION public.catat_jejak();

CREATE TRIGGER catat_jejak AFTER INSERT OR DELETE OR UPDATE ON public.lkps_spmi_ppepp FOR EACH ROW EXECUTE FUNCTION public.catat_jejak();

CREATE TRIGGER catat_jejak AFTER INSERT OR DELETE OR UPDATE ON public.lkps_target_kinerja FOR EACH ROW EXECUTE FUNCTION public.catat_jejak();

CREATE TRIGGER catat_jejak AFTER INSERT OR DELETE OR UPDATE ON public.lkps_tendik FOR EACH ROW EXECUTE FUNCTION public.catat_jejak();

CREATE TRIGGER catat_jejak AFTER INSERT OR DELETE OR UPDATE ON public.lkps_tracer_lulusan FOR EACH ROW EXECUTE FUNCTION public.catat_jejak();

CREATE TRIGGER catat_jejak AFTER INSERT OR DELETE OR UPDATE ON public.lkps_vmts FOR EACH ROW EXECUTE FUNCTION public.catat_jejak();

CREATE TRIGGER catat_jejak AFTER INSERT OR DELETE OR UPDATE ON public.pengaturan FOR EACH ROW EXECUTE FUNCTION public.catat_jejak();

CREATE TRIGGER catat_jejak AFTER INSERT OR DELETE OR UPDATE ON public.ref_bidang_keahlian FOR EACH ROW EXECUTE FUNCTION public.catat_jejak();

CREATE TRIGGER catat_jejak AFTER INSERT OR DELETE OR UPDATE ON public.ref_cpl FOR EACH ROW EXECUTE FUNCTION public.catat_jejak();

CREATE TRIGGER catat_jejak AFTER INSERT OR DELETE OR UPDATE ON public.ref_cpl_korelasi FOR EACH ROW EXECUTE FUNCTION public.catat_jejak();

CREATE TRIGGER catat_jejak AFTER INSERT OR DELETE OR UPDATE ON public.ref_kata_visi FOR EACH ROW EXECUTE FUNCTION public.catat_jejak();

CREATE TRIGGER catat_jejak AFTER INSERT OR DELETE OR UPDATE ON public.ref_kategori_publikasi FOR EACH ROW EXECUTE FUNCTION public.catat_jejak();

CREATE TRIGGER catat_jejak AFTER INSERT OR DELETE OR UPDATE ON public.ref_kelompok_dana FOR EACH ROW EXECUTE FUNCTION public.catat_jejak();

CREATE TRIGGER catat_jejak AFTER INSERT OR DELETE OR UPDATE ON public.ref_mata_kuliah FOR EACH ROW EXECUTE FUNCTION public.catat_jejak();

CREATE TRIGGER catat_jejak AFTER INSERT OR DELETE OR UPDATE ON public.ref_mk_cpl FOR EACH ROW EXECUTE FUNCTION public.catat_jejak();

CREATE TRIGGER catat_jejak AFTER INSERT OR DELETE OR UPDATE ON public.ref_skema_dana FOR EACH ROW EXECUTE FUNCTION public.catat_jejak();

CREATE TRIGGER catat_jejak AFTER INSERT OR DELETE OR UPDATE ON public.ref_tema_peta_jalan FOR EACH ROW EXECUTE FUNCTION public.catat_jejak();

CREATE TRIGGER catat_jejak AFTER INSERT OR DELETE OR UPDATE ON public.ref_topik_keahlian FOR EACH ROW EXECUTE FUNCTION public.catat_jejak();

CREATE TRIGGER catat_jejak AFTER INSERT OR DELETE OR UPDATE ON public.sidik_pdf FOR EACH ROW EXECUTE FUNCTION public.catat_jejak();

CREATE TRIGGER catat_jejak AFTER INSERT OR DELETE OR UPDATE ON public.spmi_capaian FOR EACH ROW EXECUTE FUNCTION public.catat_jejak();

CREATE TRIGGER catat_jejak AFTER INSERT OR DELETE OR UPDATE ON public.spmi_standar FOR EACH ROW EXECUTE FUNCTION public.catat_jejak();

CREATE TRIGGER catat_jejak AFTER INSERT OR DELETE OR UPDATE ON public.spmi_standar_revisi FOR EACH ROW EXECUTE FUNCTION public.catat_jejak();

CREATE TRIGGER catat_jejak AFTER INSERT OR DELETE OR UPDATE ON public.ta_arsip FOR EACH ROW EXECUTE FUNCTION public.catat_jejak();

CREATE TRIGGER catat_jejak AFTER INSERT OR DELETE OR UPDATE ON public.ta_berkas FOR EACH ROW EXECUTE FUNCTION public.catat_jejak();

CREATE TRIGGER catat_jejak AFTER INSERT OR DELETE OR UPDATE ON public.ta_bimbingan FOR EACH ROW EXECUTE FUNCTION public.catat_jejak();

CREATE TRIGGER catat_jejak AFTER INSERT OR DELETE OR UPDATE ON public.ta_kecuali_urutan FOR EACH ROW EXECUTE FUNCTION public.catat_jejak();

CREATE TRIGGER catat_jejak AFTER INSERT OR DELETE OR UPDATE ON public.ta_nilai FOR EACH ROW EXECUTE FUNCTION public.catat_jejak();

CREATE TRIGGER catat_jejak AFTER INSERT OR DELETE OR UPDATE ON public.ta_rubrik FOR EACH ROW EXECUTE FUNCTION public.catat_jejak();

CREATE TRIGGER catat_jejak AFTER INSERT OR DELETE OR UPDATE ON public.ta_syarat_bimbingan FOR EACH ROW EXECUTE FUNCTION public.catat_jejak();

CREATE TRIGGER catat_jejak AFTER INSERT OR DELETE OR UPDATE ON public.ta_ubah FOR EACH ROW EXECUTE FUNCTION public.catat_jejak();

CREATE TRIGGER catat_jejak AFTER INSERT OR DELETE OR UPDATE ON public.ta_ubah_ttd FOR EACH ROW EXECUTE FUNCTION public.catat_jejak();

CREATE TRIGGER catat_jejak AFTER INSERT OR DELETE OR UPDATE ON public.target_baku FOR EACH ROW EXECUTE FUNCTION public.catat_jejak();

CREATE TRIGGER catat_jejak AFTER INSERT OR DELETE OR UPDATE ON public.target_dosen FOR EACH ROW EXECUTE FUNCTION public.catat_jejak();

CREATE TRIGGER catat_jejak AFTER INSERT OR DELETE OR UPDATE ON public.ttd_dokumen FOR EACH ROW EXECUTE FUNCTION public.catat_jejak();

CREATE TRIGGER catat_jejak AFTER INSERT OR DELETE OR UPDATE ON public.ttd_qr FOR EACH ROW EXECUTE FUNCTION public.catat_jejak();

CREATE TRIGGER catat_jejak AFTER INSERT OR DELETE OR UPDATE ON public.yudisium_periode FOR EACH ROW EXECUTE FUNCTION public.catat_jejak();

CREATE TRIGGER catat_jejak AFTER INSERT OR DELETE OR UPDATE ON public.yudisium_salinan FOR EACH ROW EXECUTE FUNCTION public.catat_jejak();

CREATE TRIGGER catat_koordinator_semester AFTER INSERT OR UPDATE OF koordinator_nidn ON public.ref_mata_kuliah FOR EACH ROW EXECUTE FUNCTION public.catat_koordinator_semester();

CREATE TRIGGER dosen_berhalangan_diisi_oleh BEFORE INSERT OR UPDATE ON public.dosen_berhalangan FOR EACH ROW EXECUTE FUNCTION public.berhalangan_diisi_oleh();

CREATE TRIGGER dosen_berhalangan_rentang_cek BEFORE INSERT OR UPDATE ON public.dosen_berhalangan_rentang FOR EACH ROW EXECUTE FUNCTION public.berhalangan_rentang_cek();

CREATE TRIGGER dosen_berhalangan_rentang_diisi_oleh BEFORE INSERT OR UPDATE ON public.dosen_berhalangan_rentang FOR EACH ROW EXECUTE FUNCTION public.berhalangan_diisi_oleh();

CREATE TRIGGER dosen_berhalangan_tgl_diisi_oleh BEFORE INSERT OR UPDATE ON public.dosen_berhalangan_tgl FOR EACH ROW EXECUTE FUNCTION public.berhalangan_diisi_oleh();

CREATE TRIGGER formulir_ttd_berkas_buang AFTER DELETE ON public.pengajuan_berkas FOR EACH ROW EXECUTE FUNCTION public.formulir_ttd_berkas_jaga();

CREATE TRIGGER formulir_ttd_berkas_jaga BEFORE INSERT ON public.pengajuan_berkas FOR EACH ROW EXECUTE FUNCTION public.formulir_ttd_berkas_jaga();

CREATE TRIGGER hapus_bukti_prestasi AFTER DELETE ON public.lkps_prestasi_mahasiswa FOR EACH ROW EXECUTE FUNCTION public.hapus_bukti_prestasi();

CREATE TRIGGER jadwal_slot_hapus_rentang AFTER DELETE ON public.jadwal_slot FOR EACH ROW EXECUTE FUNCTION public.berhalangan_rentang_slot_hapus();

CREATE TRIGGER jadwal_ta_jaga_penguji BEFORE INSERT OR UPDATE OF penguji, penguji_luar, pengajuan_id ON public.jadwal_ta FOR EACH ROW EXECUTE FUNCTION public.jadwal_ta_jaga_penguji();

CREATE TRIGGER jaga_email_alternatif BEFORE INSERT OR UPDATE OF email, email_alternatif ON public.dosen FOR EACH ROW EXECUTE FUNCTION public.jaga_email_alternatif();

CREATE TRIGGER jaga_evaluasi_mk BEFORE UPDATE ON public.evaluasi_mk FOR EACH ROW EXECUTE FUNCTION public.jaga_evaluasi_mk();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.agenda_tugas FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.ajuan_bkd FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.ajuan_hapus FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.ajuan_prestasi FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.ajuan_ubah FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.ami_temuan FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.asisten_lamaran FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.asisten_rekrutmen FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.berhalangan_konfirmasi FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.berkas_buang_antre FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.butir_bukti FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.cpl_berkas FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.cpl_kelas FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.cpl_ringkasan FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.dokumen FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE ON public.dosen FOR EACH ROW EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.dosen_ampu_ts FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.dosen_berhalangan FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.dosen_berhalangan_rentang FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.dosen_berhalangan_tgl FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.evaluasi_mk FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.evaluasi_tindak FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.galat_halaman FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.hari_libur FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.hibah_ajuan FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.hibah_panggilan FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.hibah_tim FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.insentif_pengajuan FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.insentif_publikasi FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.jadwal_hari FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.jadwal_kuliah FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.jadwal_kuliah_sah FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.jadwal_slot FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.jadwal_ta FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.kabar_kegiatan FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.kalender_akademik FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.karya FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.karya_bukti FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.karya_mahasiswa FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.karya_mitra FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.karya_penulis FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.karya_sitasi FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.kegiatan FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.kegiatan_dosen FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.kelas_batal FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.kelas_dosen FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.kelas_kuliah FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.kelas_pertemuan FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.koordinator FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.kp_bimbingan FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.kp_dispensasi FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.kp_instansi_keputusan FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.kp_kuota FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.kp_seminar FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.kp_tolak_instansi FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.kunjungan_publik FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.lab_alat FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.lab_induksi_k3 FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.lab_klien FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.lab_layanan FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.lab_perawatan FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.lab_permintaan FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.lab_pinjam FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.lab_sertifikat FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.laboratorium FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.laporan_semester FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.layanan_kunci FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.layanan_nilai FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.led_narasi FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.led_penugasan FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.led_tim FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.lkps_bimbingan_utama FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.lkps_bkd FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.lkps_bukti FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.lkps_dokumen_k3l FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.lkps_fasilitas_k3l FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.lkps_kepuasan_pengguna FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.lkps_kerjasama FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.lkps_keuangan FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.lkps_kohort_lulusan FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.lkps_luaran_mahasiswa FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.lkps_mahasiswa_angkatan FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.lkps_mahasiswa_ta FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.lkps_penggunaan_dana FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.lkps_peta_jalan FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.lkps_prasarana FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.lkps_prestasi_mahasiswa FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.lkps_prodi_upps FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.lkps_publikasi_mahasiswa FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.lkps_sarana_standar FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.lkps_spmi_ppepp FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.lkps_target_kinerja FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.lkps_tendik FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.lkps_tracer_lulusan FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.lkps_vmts FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.lowongan FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.mahasiswa FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.mahasiswa_semester FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.masukan_mahasiswa FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.mhs_ajakan_terkirim FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.mhs_email_alt FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.mhs_email_alt_riwayat FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.mhs_kabar_antre FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.mk_koordinator_semester FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.mk_padanan_sah FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.mk_padanan_sah_log FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.mk_rps FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.mk_rps_pengesahan FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.mk_rps_review FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.mk_rps_riwayat FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.mk_rps_tinjauan FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.mk_rps_tinjauan_log FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.mk_rps_ttd FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.mk_silabus FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.mk_silabus_log FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.mk_struktur FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.mk_struktur_riwayat FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.pemakaian_harian FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.pemangku FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.pemangku_masukan FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.pengajuan_berkas FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.pengajuan_mahasiswa FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.pengajuan_riwayat FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.pengajuan_token_lain FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.pengaturan FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.pengelola_prodi FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.pengumuman_mahasiswa FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.peringatan_keamanan FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.perwalian_catatan FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.pintasan_saya FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.portofolio_berkas FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.potret_skor FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.profil_prodi FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.rapat FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.rapat_peserta FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.rapat_tindak FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.ref_bidang_keahlian FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.ref_cpl FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.ref_cpl_korelasi FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.ref_kata_visi FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.ref_kategori_publikasi FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.ref_kelompok_dana FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.ref_mata_kuliah FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.ref_mk_cpl FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.ref_mk_padanan FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.ref_profil_lulusan FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.ref_skema_dana FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.ref_tema_peta_jalan FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.ref_topik_keahlian FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.sdm_rencana FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.sidik_pdf FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.soal_validasi FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.spmi_capaian FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.spmi_standar FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.spmi_standar_revisi FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.status_sistem FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.surat FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.surat_jejak FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.surat_jenis FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.surat_kabar FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.surat_nomor_urut FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.survei FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.survei_jawaban FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.ta_arsip FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.ta_berkas FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.ta_bimbingan FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.ta_kecuali_urutan FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.ta_kk_dekat FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.ta_kuota FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.ta_nilai FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.ta_pengingat_terkirim FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.ta_rubrik FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.ta_syarat_bimbingan FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.ta_ubah FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.ta_ubah_ttd FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.tanya_jawab FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.target_baku FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.target_dosen FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.tautan_ami FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.templat_email FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.testimoni FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.ttd_dokumen FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.ttd_qr FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.ttd_spesimen FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.ujian_jadwal FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.ujian_pengawas FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.yudisium_berkas FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.yudisium_kabar FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.yudisium_periode FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hanya_baca BEFORE INSERT OR DELETE OR UPDATE OR TRUNCATE ON public.yudisium_salinan FOR EACH STATEMENT EXECUTE FUNCTION public.jaga_hanya_baca();

CREATE TRIGGER jaga_hibah_ajuan BEFORE UPDATE ON public.hibah_ajuan FOR EACH ROW EXECUTE FUNCTION public.jaga_hibah_ajuan();

CREATE TRIGGER jaga_kegiatan BEFORE UPDATE ON public.kegiatan FOR EACH ROW EXECUTE FUNCTION public.jaga_kegiatan();

CREATE TRIGGER jaga_mk_rps BEFORE INSERT OR UPDATE ON public.mk_rps FOR EACH ROW EXECUTE FUNCTION public.jaga_mk_rps();

CREATE TRIGGER jaga_mk_rps_tinjauan BEFORE INSERT OR UPDATE ON public.mk_rps_tinjauan FOR EACH ROW EXECUTE FUNCTION public.jaga_mk_rps_tinjauan();

CREATE TRIGGER jaga_rapat BEFORE UPDATE ON public.rapat FOR EACH ROW EXECUTE FUNCTION public.jaga_rapat();

CREATE TRIGGER jejak_mk_rps BEFORE INSERT OR UPDATE ON public.mk_rps FOR EACH ROW EXECUTE FUNCTION public.jejak_mk_rps();

CREATE TRIGGER jejak_mk_struktur BEFORE INSERT OR UPDATE ON public.mk_struktur FOR EACH ROW EXECUTE FUNCTION public.jejak_mk_struktur();

CREATE TRIGGER jejak_portofolio BEFORE INSERT ON public.portofolio_berkas FOR EACH ROW EXECUTE FUNCTION public.jejak_portofolio();

CREATE TRIGGER karya_induk_periksa BEFORE INSERT OR UPDATE ON public.karya FOR EACH ROW EXECUTE FUNCTION public.periksa_induk();

CREATE TRIGGER kegiatan_hapus_draf AFTER DELETE ON public.kegiatan FOR EACH ROW EXECUTE FUNCTION public.kegiatan_hapus_draf();

CREATE TRIGGER kelas_batal_rapikan BEFORE INSERT OR UPDATE ON public.kelas_batal FOR EACH ROW EXECUTE FUNCTION public.kelas_batal_rapikan();

CREATE TRIGGER kelas_pertemuan_rapikan BEFORE INSERT OR UPDATE ON public.kelas_pertemuan FOR EACH ROW EXECUTE FUNCTION public.kelas_pertemuan_rapikan();

CREATE TRIGGER km_tandai_sipil BEFORE INSERT OR UPDATE ON public.karya_mahasiswa FOR EACH ROW EXECUTE FUNCTION public.km_tandai_sipil();

CREATE TRIGGER kp_instansi_keputusan_rapikan BEFORE INSERT OR UPDATE ON public.kp_instansi_keputusan FOR EACH ROW EXECUTE FUNCTION public.kp_instansi_keputusan_rapikan();

CREATE TRIGGER kp_periksa_bimbingan BEFORE UPDATE OF tahap, status ON public.pengajuan_mahasiswa FOR EACH ROW EXECUTE FUNCTION public.kp_periksa_bimbingan();

CREATE TRIGGER kp_periksa_seminar BEFORE UPDATE OF status ON public.pengajuan_mahasiswa FOR EACH ROW EXECUTE FUNCTION public.kp_periksa_seminar();

CREATE TRIGGER lab_klien_rapikan BEFORE INSERT OR UPDATE ON public.lab_klien FOR EACH ROW EXECUTE FUNCTION public.lab_klien_rapikan();

CREATE TRIGGER lab_layanan_rapikan BEFORE INSERT OR UPDATE ON public.lab_layanan FOR EACH ROW EXECUTE FUNCTION public.lab_layanan_rapikan();

CREATE TRIGGER lab_perawatan_ke_alat AFTER INSERT ON public.lab_perawatan FOR EACH ROW EXECUTE FUNCTION public.lab_perawatan_ke_alat();

CREATE TRIGGER lab_permintaan_rapikan BEFORE INSERT OR UPDATE ON public.lab_permintaan FOR EACH ROW EXECUTE FUNCTION public.lab_permintaan_rapikan();

CREATE TRIGGER lab_pinjam_status BEFORE INSERT OR UPDATE ON public.lab_pinjam FOR EACH ROW EXECUTE FUNCTION public.lab_pinjam_status();

CREATE TRIGGER lab_rapikan BEFORE INSERT OR UPDATE ON public.lab_alat FOR EACH ROW EXECUTE FUNCTION public.lab_rapikan();

CREATE TRIGGER lab_rapikan BEFORE INSERT OR UPDATE ON public.lab_induksi_k3 FOR EACH ROW EXECUTE FUNCTION public.lab_rapikan();

CREATE TRIGGER lab_rapikan BEFORE INSERT OR UPDATE ON public.lab_perawatan FOR EACH ROW EXECUTE FUNCTION public.lab_rapikan();

CREATE TRIGGER lab_rapikan BEFORE INSERT OR UPDATE ON public.lab_pinjam FOR EACH ROW EXECUTE FUNCTION public.lab_rapikan();

CREATE TRIGGER lab_sertifikat_rapikan BEFORE INSERT OR UPDATE ON public.lab_sertifikat FOR EACH ROW EXECUTE FUNCTION public.lab_sertifikat_rapikan();

CREATE TRIGGER layanan_akademik_jaga BEFORE UPDATE OF status ON public.pengajuan_mahasiswa FOR EACH ROW EXECUTE FUNCTION public.layanan_akademik_jaga();

CREATE TRIGGER layanan_akademik_stempel BEFORE UPDATE ON public.pengajuan_mahasiswa FOR EACH ROW EXECUTE FUNCTION public.layanan_akademik_stempel();

CREATE TRIGGER led_tim_sinkron AFTER INSERT OR DELETE OR UPDATE OF dosen_id ON public.led_tim FOR EACH ROW EXECUTE FUNCTION public.sinkron_tim_penyusun();

CREATE TRIGGER lowongan_rapikan BEFORE INSERT OR UPDATE ON public.lowongan FOR EACH ROW EXECUTE FUNCTION public.lowongan_rapikan();

CREATE TRIGGER mahasiswa_segarkan_karya AFTER INSERT OR DELETE OR UPDATE OF nim ON public.mahasiswa FOR EACH ROW EXECUTE FUNCTION public.mahasiswa_segarkan_karya();

CREATE TRIGGER masukan_mahasiswa_rapikan BEFORE INSERT OR UPDATE ON public.masukan_mahasiswa FOR EACH ROW EXECUTE FUNCTION public.masukan_mahasiswa_rapikan();

CREATE TRIGGER mhs_email_alt_jejak AFTER INSERT OR DELETE OR UPDATE ON public.mhs_email_alt FOR EACH ROW EXECUTE FUNCTION public.mhs_email_alt_jejak();

CREATE TRIGGER mhs_email_alt_rapikan BEFORE INSERT OR UPDATE ON public.mhs_email_alt FOR EACH ROW EXECUTE FUNCTION public.mhs_email_alt_rapikan();

CREATE TRIGGER pemangku_rapikan BEFORE INSERT OR UPDATE ON public.pemangku FOR EACH ROW EXECUTE FUNCTION public.pemangku_rapikan();

CREATE TRIGGER pemangku_rapikan BEFORE INSERT OR UPDATE ON public.pemangku_masukan FOR EACH ROW EXECUTE FUNCTION public.pemangku_rapikan();

CREATE TRIGGER pengajuan_tandai_sipil BEFORE INSERT OR UPDATE OF data, nim, nama ON public.pengajuan_mahasiswa FOR EACH ROW WHEN ((new.jenis = ANY (ARRAY['lomba'::text, 'luaran'::text]))) EXECUTE FUNCTION public.pengajuan_tandai_sipil();

CREATE TRIGGER periksa_keamanan AFTER INSERT ON public.jejak FOR EACH ROW EXECUTE FUNCTION public.periksa_keamanan();

CREATE TRIGGER pintasan_saya_periksa BEFORE INSERT OR UPDATE ON public.pintasan_saya FOR EACH ROW EXECUTE FUNCTION public.pintasan_saya_periksa();

CREATE TRIGGER ref_mk_padanan_berubah AFTER INSERT OR DELETE OR UPDATE ON public.ref_mk_padanan FOR EACH ROW EXECUTE FUNCTION public.padanan_berubah();

CREATE TRIGGER rps_b_berubah AFTER INSERT OR UPDATE ON public.mk_struktur FOR EACH ROW EXECUTE FUNCTION public.rps_b_berubah();

CREATE TRIGGER sdm_rencana_rapikan BEFORE INSERT OR UPDATE ON public.sdm_rencana FOR EACH ROW EXECUTE FUNCTION public.sdm_rencana_rapikan();

CREATE TRIGGER surat_kabar_isi AFTER INSERT OR UPDATE OF status, dosen_ids ON public.surat FOR EACH ROW EXECUTE FUNCTION public.surat_kabar_isi();

CREATE TRIGGER surat_rapikan BEFORE INSERT OR UPDATE ON public.surat FOR EACH ROW EXECUTE FUNCTION public.surat_rapikan();

CREATE TRIGGER surat_rapikan BEFORE INSERT OR UPDATE ON public.surat_jenis FOR EACH ROW EXECUTE FUNCTION public.surat_rapikan();

CREATE TRIGGER surat_rapikan BEFORE INSERT OR UPDATE ON public.surat_nomor_urut FOR EACH ROW EXECUTE FUNCTION public.surat_rapikan();

CREATE TRIGGER surat_sah_rincian BEFORE UPDATE ON public.surat FOR EACH ROW EXECUTE FUNCTION public.surat_sah_rincian();

CREATE TRIGGER ta_jaga_ba BEFORE INSERT OR DELETE OR UPDATE ON public.jadwal_ta FOR EACH ROW EXECUTE FUNCTION public.ta_jaga_ba();

CREATE TRIGGER ta_jaga_kemiripan BEFORE UPDATE OF status ON public.pengajuan_mahasiswa FOR EACH ROW EXECUTE FUNCTION public.ta_jaga_kemiripan();

CREATE TRIGGER ta_jaga_urutan BEFORE UPDATE OF status ON public.pengajuan_mahasiswa FOR EACH ROW EXECUTE FUNCTION public.ta_jaga_urutan();

CREATE TRIGGER ta_periksa_berkas BEFORE UPDATE OF status ON public.pengajuan_mahasiswa FOR EACH ROW EXECUTE FUNCTION public.ta_periksa_berkas();

CREATE TRIGGER ta_periksa_bimbingan BEFORE UPDATE OF status ON public.pengajuan_mahasiswa FOR EACH ROW EXECUTE FUNCTION public.ta_periksa_bimbingan();

CREATE TRIGGER ta_periksa_kemiripan BEFORE UPDATE OF status ON public.pengajuan_mahasiswa FOR EACH ROW EXECUTE FUNCTION public.ta_periksa_kemiripan();

CREATE TRIGGER ta_syarat_mk_pilihan BEFORE INSERT OR UPDATE ON public.pengajuan_mahasiswa FOR EACH ROW EXECUTE FUNCTION public.ta_syarat_mk_pilihan();

CREATE TRIGGER ta_tolak_nilai_riwayat BEFORE INSERT OR UPDATE ON public.ta_nilai FOR EACH ROW EXECUTE FUNCTION public.ta_tolak_nilai_riwayat();

CREATE TRIGGER trg_turunkan BEFORE INSERT OR UPDATE ON public.karya FOR EACH ROW EXECUTE FUNCTION public.turunkan_kategori_lkps();

CREATE TRIGGER ttd_qr_cabut AFTER INSERT OR DELETE OR UPDATE OF formulir ON public.insentif_publikasi FOR EACH ROW EXECUTE FUNCTION public.ttd_qr_cabut_insentif();

ALTER TABLE ONLY public.agenda_tugas
    ADD CONSTRAINT agenda_tugas_asal_id_fkey FOREIGN KEY (asal_id) REFERENCES public.agenda_tugas(id) ON DELETE SET NULL;

ALTER TABLE ONLY public.ajuan_bkd
    ADD CONSTRAINT ajuan_bkd_bkd_id_fkey FOREIGN KEY (bkd_id) REFERENCES public.lkps_bkd(id) ON DELETE CASCADE;

ALTER TABLE ONLY public.ajuan_bkd
    ADD CONSTRAINT ajuan_bkd_oleh_fkey FOREIGN KEY (oleh) REFERENCES public.dosen(id);

ALTER TABLE ONLY public.ajuan_hapus
    ADD CONSTRAINT ajuan_hapus_karya_id_fkey FOREIGN KEY (karya_id) REFERENCES public.karya(id) ON DELETE CASCADE;

ALTER TABLE ONLY public.ajuan_hapus
    ADD CONSTRAINT ajuan_hapus_oleh_fkey FOREIGN KEY (oleh) REFERENCES public.dosen(id);

ALTER TABLE ONLY public.ajuan_prestasi
    ADD CONSTRAINT ajuan_prestasi_oleh_fkey FOREIGN KEY (oleh) REFERENCES public.dosen(id);

ALTER TABLE ONLY public.ajuan_prestasi
    ADD CONSTRAINT ajuan_prestasi_prestasi_id_fkey FOREIGN KEY (prestasi_id) REFERENCES public.lkps_prestasi_mahasiswa(id) ON DELETE CASCADE;

ALTER TABLE ONLY public.ajuan_ubah
    ADD CONSTRAINT ajuan_ubah_dosen_id_fkey FOREIGN KEY (dosen_id) REFERENCES public.dosen(id) ON DELETE CASCADE;

ALTER TABLE ONLY public.ajuan_ubah
    ADD CONSTRAINT ajuan_ubah_karya_id_fkey FOREIGN KEY (karya_id) REFERENCES public.karya(id) ON DELETE CASCADE;

ALTER TABLE ONLY public.ajuan_ubah
    ADD CONSTRAINT ajuan_ubah_oleh_fkey FOREIGN KEY (oleh) REFERENCES public.dosen(id);

ALTER TABLE ONLY public.ami_temuan
    ADD CONSTRAINT ami_temuan_standar_id_fkey FOREIGN KEY (standar_id) REFERENCES public.spmi_standar(id) ON DELETE SET NULL;

ALTER TABLE ONLY public.asisten_lamaran
    ADD CONSTRAINT asisten_lamaran_rekrutmen_id_fkey FOREIGN KEY (rekrutmen_id) REFERENCES public.asisten_rekrutmen(id) ON DELETE CASCADE;

ALTER TABLE ONLY public.asisten_rekrutmen
    ADD CONSTRAINT asisten_rekrutmen_laboratorium_id_fkey FOREIGN KEY (laboratorium_id) REFERENCES public.laboratorium(id) ON DELETE SET NULL;

ALTER TABLE ONLY public.asisten_rekrutmen
    ADD CONSTRAINT asisten_rekrutmen_pj_dosen_id_fkey FOREIGN KEY (pj_dosen_id) REFERENCES public.dosen(id) ON DELETE SET NULL;

ALTER TABLE ONLY public.asisten_rekrutmen
    ADD CONSTRAINT asisten_rekrutmen_sk_surat_id_fkey FOREIGN KEY (sk_surat_id) REFERENCES public.surat(id) ON DELETE SET NULL;

ALTER TABLE ONLY public.berhalangan_konfirmasi
    ADD CONSTRAINT berhalangan_konfirmasi_dosen_id_fkey FOREIGN KEY (dosen_id) REFERENCES public.dosen(id) ON DELETE CASCADE;

ALTER TABLE ONLY public.butir_bukti
    ADD CONSTRAINT butir_bukti_dokumen_id_fkey FOREIGN KEY (dokumen_id) REFERENCES public.dokumen(id) ON DELETE CASCADE;

ALTER TABLE ONLY public.cpl_berkas
    ADD CONSTRAINT cpl_berkas_kelas_id_fkey FOREIGN KEY (kelas_id) REFERENCES public.cpl_kelas(id) ON DELETE CASCADE;

ALTER TABLE ONLY public.dosen_ampu_ts
    ADD CONSTRAINT dosen_ampu_ts_dosen_id_fkey FOREIGN KEY (dosen_id) REFERENCES public.dosen(id) ON DELETE CASCADE;

ALTER TABLE ONLY public.dosen_berhalangan
    ADD CONSTRAINT dosen_berhalangan_diisi_oleh_fkey FOREIGN KEY (diisi_oleh) REFERENCES public.dosen(id) ON DELETE SET NULL;

ALTER TABLE ONLY public.dosen_berhalangan
    ADD CONSTRAINT dosen_berhalangan_dosen_id_fkey FOREIGN KEY (dosen_id) REFERENCES public.dosen(id) ON DELETE CASCADE;

ALTER TABLE ONLY public.dosen_berhalangan_rentang
    ADD CONSTRAINT dosen_berhalangan_rentang_diisi_oleh_fkey FOREIGN KEY (diisi_oleh) REFERENCES public.dosen(id) ON DELETE SET NULL;

ALTER TABLE ONLY public.dosen_berhalangan_rentang
    ADD CONSTRAINT dosen_berhalangan_rentang_dosen_id_fkey FOREIGN KEY (dosen_id) REFERENCES public.dosen(id) ON DELETE CASCADE;

ALTER TABLE ONLY public.dosen_berhalangan
    ADD CONSTRAINT dosen_berhalangan_slot_id_fkey FOREIGN KEY (slot_id) REFERENCES public.jadwal_slot(id) ON DELETE CASCADE;

ALTER TABLE ONLY public.dosen_berhalangan_tgl
    ADD CONSTRAINT dosen_berhalangan_tgl_diisi_oleh_fkey FOREIGN KEY (diisi_oleh) REFERENCES public.dosen(id) ON DELETE SET NULL;

ALTER TABLE ONLY public.dosen_berhalangan_tgl
    ADD CONSTRAINT dosen_berhalangan_tgl_dosen_id_fkey FOREIGN KEY (dosen_id) REFERENCES public.dosen(id) ON DELETE CASCADE;

ALTER TABLE ONLY public.dosen_berhalangan_tgl
    ADD CONSTRAINT dosen_berhalangan_tgl_slot_id_fkey FOREIGN KEY (slot_id) REFERENCES public.jadwal_slot(id) ON DELETE CASCADE;

ALTER TABLE ONLY public.evaluasi_mk
    ADD CONSTRAINT evaluasi_mk_dosen_id_fkey FOREIGN KEY (dosen_id) REFERENCES public.dosen(id) ON DELETE CASCADE;

ALTER TABLE ONLY public.evaluasi_tindak
    ADD CONSTRAINT evaluasi_tindak_evaluasi_id_fkey FOREIGN KEY (evaluasi_id) REFERENCES public.evaluasi_mk(id) ON DELETE CASCADE;

ALTER TABLE ONLY public.evaluasi_tindak
    ADD CONSTRAINT evaluasi_tindak_pj_id_fkey FOREIGN KEY (pj_id) REFERENCES public.dosen(id) ON DELETE SET NULL;

ALTER TABLE ONLY public.evaluasi_tindak
    ADD CONSTRAINT evaluasi_tindak_standar_id_fkey FOREIGN KEY (standar_id) REFERENCES public.spmi_standar(id) ON DELETE SET NULL;

ALTER TABLE ONLY public.hibah_ajuan
    ADD CONSTRAINT hibah_ajuan_dibuat_oleh_fkey FOREIGN KEY (dibuat_oleh) REFERENCES public.dosen(id);

ALTER TABLE ONLY public.hibah_ajuan
    ADD CONSTRAINT hibah_ajuan_karya_id_fkey FOREIGN KEY (karya_id) REFERENCES public.karya(id) ON DELETE SET NULL;

ALTER TABLE ONLY public.hibah_ajuan
    ADD CONSTRAINT hibah_ajuan_panggilan_id_fkey FOREIGN KEY (panggilan_id) REFERENCES public.hibah_panggilan(id) ON DELETE SET NULL;

ALTER TABLE ONLY public.hibah_ajuan
    ADD CONSTRAINT hibah_ajuan_skema_kode_fkey FOREIGN KEY (skema_kode) REFERENCES public.ref_skema_dana(kode);

ALTER TABLE ONLY public.hibah_panggilan
    ADD CONSTRAINT hibah_panggilan_skema_kode_fkey FOREIGN KEY (skema_kode) REFERENCES public.ref_skema_dana(kode) ON DELETE SET NULL;

ALTER TABLE ONLY public.hibah_tim
    ADD CONSTRAINT hibah_tim_ajuan_id_fkey FOREIGN KEY (ajuan_id) REFERENCES public.hibah_ajuan(id) ON DELETE CASCADE;

ALTER TABLE ONLY public.hibah_tim
    ADD CONSTRAINT hibah_tim_dosen_id_fkey FOREIGN KEY (dosen_id) REFERENCES public.dosen(id) ON DELETE CASCADE;

ALTER TABLE ONLY public.insentif_pengajuan
    ADD CONSTRAINT insentif_pengajuan_dibuat_oleh_fkey FOREIGN KEY (dibuat_oleh) REFERENCES public.dosen(id) ON DELETE SET NULL;

ALTER TABLE ONLY public.insentif_publikasi
    ADD CONSTRAINT insentif_publikasi_karya_id_fkey FOREIGN KEY (karya_id) REFERENCES public.karya(id) ON DELETE CASCADE;

ALTER TABLE ONLY public.insentif_publikasi
    ADD CONSTRAINT insentif_publikasi_oleh_fkey FOREIGN KEY (oleh) REFERENCES public.dosen(id) ON DELETE SET NULL;

ALTER TABLE ONLY public.insentif_publikasi
    ADD CONSTRAINT insentif_publikasi_pengajuan_id_fkey FOREIGN KEY (pengajuan_id) REFERENCES public.insentif_pengajuan(id) ON DELETE SET NULL;

ALTER TABLE ONLY public.insentif_publikasi
    ADD CONSTRAINT insentif_publikasi_pengklaim_id_fkey FOREIGN KEY (pengklaim_id) REFERENCES public.dosen(id) ON DELETE CASCADE;

ALTER TABLE ONLY public.jadwal_kuliah
    ADD CONSTRAINT jadwal_kuliah_kelas_id_fkey FOREIGN KEY (kelas_id) REFERENCES public.kelas_kuliah(id) ON DELETE CASCADE;

ALTER TABLE ONLY public.jadwal_ta
    ADD CONSTRAINT jadwal_ta_pengajuan_id_fkey FOREIGN KEY (pengajuan_id) REFERENCES public.pengajuan_mahasiswa(id) ON DELETE SET NULL;

ALTER TABLE ONLY public.jadwal_ta
    ADD CONSTRAINT jadwal_ta_rubrik_id_fkey FOREIGN KEY (rubrik_id) REFERENCES public.ta_rubrik(id);

ALTER TABLE ONLY public.kabar_kegiatan
    ADD CONSTRAINT kabar_kegiatan_dilaporkan_oleh_fkey FOREIGN KEY (dilaporkan_oleh) REFERENCES public.dosen(id) ON DELETE SET NULL;

ALTER TABLE ONLY public.kabar_kegiatan
    ADD CONSTRAINT kabar_kegiatan_kerjasama_id_fkey FOREIGN KEY (kerjasama_id) REFERENCES public.lkps_kerjasama(id) ON DELETE SET NULL;

ALTER TABLE ONLY public.karya_bukti
    ADD CONSTRAINT karya_bukti_karya_id_fkey FOREIGN KEY (karya_id) REFERENCES public.karya(id) ON DELETE CASCADE;

ALTER TABLE ONLY public.karya_bukti
    ADD CONSTRAINT karya_bukti_oleh_fkey FOREIGN KEY (oleh) REFERENCES public.dosen(id);

ALTER TABLE ONLY public.karya
    ADD CONSTRAINT karya_dilaporkan_oleh_fkey FOREIGN KEY (dilaporkan_oleh) REFERENCES public.dosen(id);

ALTER TABLE ONLY public.karya
    ADD CONSTRAINT karya_induk_id_fkey FOREIGN KEY (induk_id) REFERENCES public.karya(id) ON DELETE SET NULL;

ALTER TABLE ONLY public.karya
    ADD CONSTRAINT karya_kategori_pub_kode_fkey FOREIGN KEY (kategori_pub_kode) REFERENCES public.ref_kategori_publikasi(kode);

ALTER TABLE ONLY public.karya
    ADD CONSTRAINT karya_kerjasama_id_fkey FOREIGN KEY (kerjasama_id) REFERENCES public.lkps_kerjasama(id) ON DELETE SET NULL;

ALTER TABLE ONLY public.karya_mahasiswa
    ADD CONSTRAINT karya_mahasiswa_karya_id_fkey FOREIGN KEY (karya_id) REFERENCES public.karya(id) ON DELETE CASCADE;

ALTER TABLE ONLY public.karya_mitra
    ADD CONSTRAINT karya_mitra_karya_id_fkey FOREIGN KEY (karya_id) REFERENCES public.karya(id) ON DELETE CASCADE;

ALTER TABLE ONLY public.karya_penulis
    ADD CONSTRAINT karya_penulis_dosen_id_fkey FOREIGN KEY (dosen_id) REFERENCES public.dosen(id) ON DELETE CASCADE;

ALTER TABLE ONLY public.karya_penulis
    ADD CONSTRAINT karya_penulis_karya_id_fkey FOREIGN KEY (karya_id) REFERENCES public.karya(id) ON DELETE CASCADE;

ALTER TABLE ONLY public.karya_sitasi
    ADD CONSTRAINT karya_sitasi_karya_id_fkey FOREIGN KEY (karya_id) REFERENCES public.karya(id) ON DELETE CASCADE;

ALTER TABLE ONLY public.karya
    ADD CONSTRAINT karya_skema_kode_fkey FOREIGN KEY (skema_kode) REFERENCES public.ref_skema_dana(kode);

ALTER TABLE ONLY public.karya
    ADD CONSTRAINT karya_tema_id_fkey FOREIGN KEY (tema_id) REFERENCES public.ref_tema_peta_jalan(id) ON DELETE SET NULL;

ALTER TABLE ONLY public.kegiatan_dosen
    ADD CONSTRAINT kegiatan_dosen_dosen_id_fkey FOREIGN KEY (dosen_id) REFERENCES public.dosen(id) ON DELETE CASCADE;

ALTER TABLE ONLY public.kegiatan_dosen
    ADD CONSTRAINT kegiatan_dosen_kegiatan_id_fkey FOREIGN KEY (kegiatan_id) REFERENCES public.kegiatan(id) ON DELETE CASCADE;

ALTER TABLE ONLY public.kegiatan
    ADD CONSTRAINT kegiatan_rapat_id_fkey FOREIGN KEY (rapat_id) REFERENCES public.rapat(id) ON DELETE SET NULL;

ALTER TABLE ONLY public.kelas_batal
    ADD CONSTRAINT kelas_batal_kelas_id_fkey FOREIGN KEY (kelas_id) REFERENCES public.kelas_kuliah(id) ON DELETE CASCADE;

ALTER TABLE ONLY public.kelas_dosen
    ADD CONSTRAINT kelas_dosen_dosen_id_fkey FOREIGN KEY (dosen_id) REFERENCES public.dosen(id) ON DELETE CASCADE;

ALTER TABLE ONLY public.kelas_dosen
    ADD CONSTRAINT kelas_dosen_kelas_id_fkey FOREIGN KEY (kelas_id) REFERENCES public.kelas_kuliah(id) ON DELETE CASCADE;

ALTER TABLE ONLY public.kelas_kuliah
    ADD CONSTRAINT kelas_kuliah_kurikulum_kode_mk_fkey FOREIGN KEY (kurikulum, kode_mk) REFERENCES public.ref_mata_kuliah(kurikulum, kode) ON UPDATE CASCADE ON DELETE CASCADE;

ALTER TABLE ONLY public.kelas_pertemuan
    ADD CONSTRAINT kelas_pertemuan_dosen_id_fkey FOREIGN KEY (dosen_id) REFERENCES public.dosen(id) ON DELETE SET NULL;

ALTER TABLE ONLY public.kelas_pertemuan
    ADD CONSTRAINT kelas_pertemuan_kelas_id_fkey FOREIGN KEY (kelas_id) REFERENCES public.kelas_kuliah(id) ON DELETE CASCADE;

ALTER TABLE ONLY public.koordinator
    ADD CONSTRAINT koordinator_dokumen_id_fkey FOREIGN KEY (dokumen_id) REFERENCES public.dokumen(id) ON DELETE SET NULL;

ALTER TABLE ONLY public.koordinator
    ADD CONSTRAINT koordinator_dosen_id_fkey FOREIGN KEY (dosen_id) REFERENCES public.dosen(id) ON DELETE CASCADE;

ALTER TABLE ONLY public.koordinator
    ADD CONSTRAINT koordinator_laboratorium_id_fkey FOREIGN KEY (laboratorium_id) REFERENCES public.laboratorium(id) ON DELETE SET NULL;

ALTER TABLE ONLY public.kp_bimbingan
    ADD CONSTRAINT kp_bimbingan_pembimbing_id_fkey FOREIGN KEY (pembimbing_id) REFERENCES public.dosen(id) ON DELETE SET NULL;

ALTER TABLE ONLY public.kp_bimbingan
    ADD CONSTRAINT kp_bimbingan_pengajuan_id_fkey FOREIGN KEY (pengajuan_id) REFERENCES public.pengajuan_mahasiswa(id) ON DELETE CASCADE;

ALTER TABLE ONLY public.kp_dispensasi
    ADD CONSTRAINT kp_dispensasi_pengajuan_id_fkey FOREIGN KEY (pengajuan_id) REFERENCES public.pengajuan_mahasiswa(id) ON DELETE CASCADE;

ALTER TABLE ONLY public.kp_kuota
    ADD CONSTRAINT kp_kuota_dosen_id_fkey FOREIGN KEY (dosen_id) REFERENCES public.dosen(id) ON DELETE CASCADE;

ALTER TABLE ONLY public.kp_seminar
    ADD CONSTRAINT kp_seminar_pengajuan_id_fkey FOREIGN KEY (pengajuan_id) REFERENCES public.pengajuan_mahasiswa(id) ON DELETE CASCADE;

ALTER TABLE ONLY public.kp_tolak_instansi
    ADD CONSTRAINT kp_tolak_instansi_pengajuan_id_fkey FOREIGN KEY (pengajuan_id) REFERENCES public.pengajuan_mahasiswa(id) ON DELETE CASCADE;

ALTER TABLE ONLY public.lab_alat
    ADD CONSTRAINT lab_alat_laboratorium_id_fkey FOREIGN KEY (laboratorium_id) REFERENCES public.laboratorium(id) ON DELETE CASCADE;

ALTER TABLE ONLY public.lab_induksi_k3
    ADD CONSTRAINT lab_induksi_k3_laboratorium_id_fkey FOREIGN KEY (laboratorium_id) REFERENCES public.laboratorium(id) ON DELETE CASCADE;

ALTER TABLE ONLY public.lab_klien
    ADD CONSTRAINT lab_klien_laboratorium_id_fkey FOREIGN KEY (laboratorium_id) REFERENCES public.laboratorium(id) ON DELETE CASCADE;

ALTER TABLE ONLY public.lab_layanan
    ADD CONSTRAINT lab_layanan_laboratorium_id_fkey FOREIGN KEY (laboratorium_id) REFERENCES public.laboratorium(id) ON DELETE CASCADE;

ALTER TABLE ONLY public.lab_perawatan
    ADD CONSTRAINT lab_perawatan_alat_id_fkey FOREIGN KEY (alat_id) REFERENCES public.lab_alat(id) ON DELETE CASCADE;

ALTER TABLE ONLY public.lab_permintaan
    ADD CONSTRAINT lab_permintaan_laboratorium_id_fkey FOREIGN KEY (laboratorium_id) REFERENCES public.laboratorium(id) ON DELETE CASCADE;

ALTER TABLE ONLY public.lab_permintaan
    ADD CONSTRAINT lab_permintaan_layanan_id_fkey FOREIGN KEY (layanan_id) REFERENCES public.lab_layanan(id) ON DELETE SET NULL;

ALTER TABLE ONLY public.lab_pinjam
    ADD CONSTRAINT lab_pinjam_alat_id_fkey FOREIGN KEY (alat_id) REFERENCES public.lab_alat(id) ON DELETE CASCADE;

ALTER TABLE ONLY public.lab_sertifikat
    ADD CONSTRAINT lab_sertifikat_laboratorium_id_fkey FOREIGN KEY (laboratorium_id) REFERENCES public.laboratorium(id) ON DELETE CASCADE;

ALTER TABLE ONLY public.laporan_semester
    ADD CONSTRAINT laporan_semester_sah_oleh_fkey FOREIGN KEY (sah_oleh) REFERENCES public.dosen(id) ON DELETE SET NULL;

ALTER TABLE ONLY public.layanan_nilai
    ADD CONSTRAINT layanan_nilai_pengajuan_id_fkey FOREIGN KEY (pengajuan_id) REFERENCES public.pengajuan_mahasiswa(id) ON DELETE CASCADE;

ALTER TABLE ONLY public.led_tim
    ADD CONSTRAINT led_tim_dosen_id_fkey FOREIGN KEY (dosen_id) REFERENCES public.dosen(id) ON DELETE CASCADE;

ALTER TABLE ONLY public.lkps_bkd
    ADD CONSTRAINT lkps_bkd_dilaporkan_oleh_fkey FOREIGN KEY (dilaporkan_oleh) REFERENCES public.dosen(id) ON DELETE SET NULL;

ALTER TABLE ONLY public.lkps_bukti
    ADD CONSTRAINT lkps_bukti_dokumen_id_fkey FOREIGN KEY (dokumen_id) REFERENCES public.dokumen(id) ON DELETE CASCADE;

ALTER TABLE ONLY public.lkps_prestasi_mahasiswa
    ADD CONSTRAINT lkps_prestasi_mahasiswa_dilaporkan_oleh_fkey FOREIGN KEY (dilaporkan_oleh) REFERENCES public.dosen(id) ON DELETE SET NULL;

ALTER TABLE ONLY public.lkps_spmi_ppepp
    ADD CONSTRAINT lkps_spmi_ppepp_audit_dokumen_id_fkey FOREIGN KEY (audit_dokumen_id) REFERENCES public.dokumen(id) ON DELETE SET NULL;

ALTER TABLE ONLY public.lkps_spmi_ppepp
    ADD CONSTRAINT lkps_spmi_ppepp_dokumen_id_fkey FOREIGN KEY (dokumen_id) REFERENCES public.dokumen(id) ON DELETE SET NULL;

ALTER TABLE ONLY public.lkps_spmi_ppepp
    ADD CONSTRAINT lkps_spmi_ppepp_peningkatan_dokumen_id_fkey FOREIGN KEY (peningkatan_dokumen_id) REFERENCES public.dokumen(id) ON DELETE SET NULL;

ALTER TABLE ONLY public.lkps_spmi_ppepp
    ADD CONSTRAINT lkps_spmi_ppepp_rtm_dokumen_id_fkey FOREIGN KEY (rtm_dokumen_id) REFERENCES public.dokumen(id) ON DELETE SET NULL;

ALTER TABLE ONLY public.lkps_target_kinerja
    ADD CONSTRAINT lkps_target_kinerja_standar_id_fkey FOREIGN KEY (standar_id) REFERENCES public.spmi_standar(id) ON DELETE SET NULL;

ALTER TABLE ONLY public.lkps_tendik
    ADD CONSTRAINT lkps_tendik_laboratorium_id_fkey FOREIGN KEY (laboratorium_id) REFERENCES public.laboratorium(id) ON DELETE SET NULL;

ALTER TABLE ONLY public.lowongan
    ADD CONSTRAINT lowongan_kerjasama_id_fkey FOREIGN KEY (kerjasama_id) REFERENCES public.lkps_kerjasama(id) ON DELETE SET NULL;

ALTER TABLE ONLY public.lowongan
    ADD CONSTRAINT lowongan_pemangku_id_fkey FOREIGN KEY (pemangku_id) REFERENCES public.pemangku(id) ON DELETE SET NULL;

ALTER TABLE ONLY public.mahasiswa_semester
    ADD CONSTRAINT mahasiswa_semester_nim_fkey FOREIGN KEY (nim) REFERENCES public.mahasiswa(nim) ON UPDATE CASCADE ON DELETE CASCADE;

ALTER TABLE ONLY public.mahasiswa_semester
    ADD CONSTRAINT mahasiswa_semester_wali_id_fkey FOREIGN KEY (wali_id) REFERENCES public.dosen(id) ON DELETE SET NULL;

ALTER TABLE ONLY public.mhs_ajakan_terkirim
    ADD CONSTRAINT mhs_ajakan_terkirim_pengajuan_id_fkey FOREIGN KEY (pengajuan_id) REFERENCES public.pengajuan_mahasiswa(id) ON DELETE CASCADE;

ALTER TABLE ONLY public.mhs_kabar_antre
    ADD CONSTRAINT mhs_kabar_antre_pengajuan_id_fkey FOREIGN KEY (pengajuan_id) REFERENCES public.pengajuan_mahasiswa(id) ON DELETE CASCADE;

ALTER TABLE ONLY public.mk_koordinator_semester
    ADD CONSTRAINT mk_koordinator_semester_kurikulum_kode_mk_fkey FOREIGN KEY (kurikulum, kode_mk) REFERENCES public.ref_mata_kuliah(kurikulum, kode) ON UPDATE CASCADE ON DELETE CASCADE;

ALTER TABLE ONLY public.mk_padanan_sah_log
    ADD CONSTRAINT mk_padanan_sah_log_oleh_id_fkey FOREIGN KEY (oleh_id) REFERENCES public.dosen(id) ON DELETE SET NULL;

ALTER TABLE ONLY public.mk_padanan_sah
    ADD CONSTRAINT mk_padanan_sah_sah_oleh_fkey FOREIGN KEY (sah_oleh) REFERENCES public.dosen(id) ON DELETE SET NULL;

ALTER TABLE ONLY public.mk_padanan_sah
    ADD CONSTRAINT mk_padanan_sah_tetap_oleh_fkey FOREIGN KEY (tetap_oleh) REFERENCES public.dosen(id) ON DELETE SET NULL;

ALTER TABLE ONLY public.mk_rps
    ADD CONSTRAINT mk_rps_kurikulum_kode_mk_fkey FOREIGN KEY (kurikulum, kode_mk) REFERENCES public.ref_mata_kuliah(kurikulum, kode) ON UPDATE CASCADE ON DELETE CASCADE;

ALTER TABLE ONLY public.mk_rps_pengesahan
    ADD CONSTRAINT mk_rps_pengesahan_atas_nama_id_fkey FOREIGN KEY (atas_nama_id) REFERENCES public.dosen(id) ON DELETE SET NULL;

ALTER TABLE ONLY public.mk_rps_pengesahan
    ADD CONSTRAINT mk_rps_pengesahan_oleh_id_fkey FOREIGN KEY (oleh_id) REFERENCES public.dosen(id) ON DELETE SET NULL;

ALTER TABLE ONLY public.mk_rps_review
    ADD CONSTRAINT mk_rps_review_ditunjuk_oleh_fkey FOREIGN KEY (ditunjuk_oleh) REFERENCES public.dosen(id) ON DELETE SET NULL;

ALTER TABLE ONLY public.mk_rps_review
    ADD CONSTRAINT mk_rps_review_kurikulum_kode_mk_fkey FOREIGN KEY (kurikulum, kode_mk) REFERENCES public.ref_mata_kuliah(kurikulum, kode) ON UPDATE CASCADE ON DELETE CASCADE;

ALTER TABLE ONLY public.mk_rps_review
    ADD CONSTRAINT mk_rps_review_reviewer_id_fkey FOREIGN KEY (reviewer_id) REFERENCES public.dosen(id) ON DELETE CASCADE;

ALTER TABLE ONLY public.mk_rps_review
    ADD CONSTRAINT mk_rps_review_tanggapan_oleh_fkey FOREIGN KEY (tanggapan_oleh) REFERENCES public.dosen(id) ON DELETE SET NULL;

ALTER TABLE ONLY public.mk_rps
    ADD CONSTRAINT mk_rps_sah_atas_nama_fkey FOREIGN KEY (sah_atas_nama) REFERENCES public.dosen(id) ON DELETE SET NULL;

ALTER TABLE ONLY public.mk_rps
    ADD CONSTRAINT mk_rps_sah_oleh_fkey FOREIGN KEY (sah_oleh) REFERENCES public.dosen(id) ON DELETE SET NULL;

ALTER TABLE ONLY public.mk_rps
    ADD CONSTRAINT mk_rps_tetap_atas_nama_fkey FOREIGN KEY (tetap_atas_nama) REFERENCES public.dosen(id) ON DELETE SET NULL;

ALTER TABLE ONLY public.mk_rps
    ADD CONSTRAINT mk_rps_tetap_oleh_fkey FOREIGN KEY (tetap_oleh) REFERENCES public.dosen(id) ON DELETE SET NULL;

ALTER TABLE ONLY public.mk_rps_tinjauan
    ADD CONSTRAINT mk_rps_tinjauan_disetujui_oleh_fkey FOREIGN KEY (disetujui_oleh) REFERENCES public.dosen(id) ON DELETE SET NULL;

ALTER TABLE ONLY public.mk_rps_tinjauan
    ADD CONSTRAINT mk_rps_tinjauan_kurikulum_kode_mk_fkey FOREIGN KEY (kurikulum, kode_mk) REFERENCES public.ref_mata_kuliah(kurikulum, kode) ON UPDATE CASCADE ON DELETE CASCADE;

ALTER TABLE ONLY public.mk_rps_tinjauan_log
    ADD CONSTRAINT mk_rps_tinjauan_log_oleh_id_fkey FOREIGN KEY (oleh_id) REFERENCES public.dosen(id) ON DELETE SET NULL;

ALTER TABLE ONLY public.mk_rps_tinjauan_log
    ADD CONSTRAINT mk_rps_tinjauan_log_tinjauan_id_fkey FOREIGN KEY (tinjauan_id) REFERENCES public.mk_rps_tinjauan(id) ON DELETE CASCADE;

ALTER TABLE ONLY public.mk_rps_ttd
    ADD CONSTRAINT mk_rps_ttd_kurikulum_kode_mk_fkey FOREIGN KEY (kurikulum, kode_mk) REFERENCES public.ref_mata_kuliah(kurikulum, kode) ON UPDATE CASCADE ON DELETE CASCADE;

ALTER TABLE ONLY public.mk_silabus
    ADD CONSTRAINT mk_silabus_kurikulum_kode_mk_fkey FOREIGN KEY (kurikulum, kode_mk) REFERENCES public.ref_mata_kuliah(kurikulum, kode) ON UPDATE CASCADE ON DELETE CASCADE;

ALTER TABLE ONLY public.mk_silabus_log
    ADD CONSTRAINT mk_silabus_log_oleh_id_fkey FOREIGN KEY (oleh_id) REFERENCES public.dosen(id) ON DELETE SET NULL;

ALTER TABLE ONLY public.mk_silabus
    ADD CONSTRAINT mk_silabus_sah_oleh_fkey FOREIGN KEY (sah_oleh) REFERENCES public.dosen(id) ON DELETE SET NULL;

ALTER TABLE ONLY public.mk_struktur
    ADD CONSTRAINT mk_struktur_kurikulum_kode_mk_fkey FOREIGN KEY (kurikulum, kode_mk) REFERENCES public.ref_mata_kuliah(kurikulum, kode) ON UPDATE CASCADE ON DELETE CASCADE;

ALTER TABLE ONLY public.pemakaian_halaman
    ADD CONSTRAINT pemakaian_halaman_dosen_id_fkey FOREIGN KEY (dosen_id) REFERENCES public.dosen(id) ON DELETE CASCADE;

ALTER TABLE ONLY public.pemangku_masukan
    ADD CONSTRAINT pemangku_masukan_pemangku_id_fkey FOREIGN KEY (pemangku_id) REFERENCES public.pemangku(id) ON DELETE SET NULL;

ALTER TABLE ONLY public.pemangku_masukan
    ADD CONSTRAINT pemangku_masukan_pj_dosen_id_fkey FOREIGN KEY (pj_dosen_id) REFERENCES public.dosen(id) ON DELETE SET NULL;

ALTER TABLE ONLY public.pemangku_masukan
    ADD CONSTRAINT pemangku_masukan_rapat_id_fkey FOREIGN KEY (rapat_id) REFERENCES public.rapat(id) ON DELETE SET NULL;

ALTER TABLE ONLY public.pengajuan_berkas
    ADD CONSTRAINT pengajuan_berkas_diperiksa_oleh_fkey FOREIGN KEY (diperiksa_oleh) REFERENCES public.dosen(id) ON DELETE SET NULL;

ALTER TABLE ONLY public.pengajuan_berkas
    ADD CONSTRAINT pengajuan_berkas_pengajuan_id_fkey FOREIGN KEY (pengajuan_id) REFERENCES public.pengajuan_mahasiswa(id) ON DELETE CASCADE;

ALTER TABLE ONLY public.pengajuan_mahasiswa
    ADD CONSTRAINT pengajuan_mahasiswa_kabar_id_fkey FOREIGN KEY (kabar_id) REFERENCES public.kabar_kegiatan(id) ON DELETE SET NULL;

ALTER TABLE ONLY public.pengajuan_mahasiswa
    ADD CONSTRAINT pengajuan_mahasiswa_pembimbing_id_fkey FOREIGN KEY (pembimbing_id) REFERENCES public.dosen(id) ON DELETE SET NULL;

ALTER TABLE ONLY public.pengajuan_mahasiswa
    ADD CONSTRAINT pengajuan_mahasiswa_prestasi_id_fkey FOREIGN KEY (prestasi_id) REFERENCES public.lkps_prestasi_mahasiswa(id) ON DELETE SET NULL;

ALTER TABLE ONLY public.pengajuan_riwayat
    ADD CONSTRAINT pengajuan_riwayat_pengajuan_id_fkey FOREIGN KEY (pengajuan_id) REFERENCES public.pengajuan_mahasiswa(id) ON DELETE CASCADE;

ALTER TABLE ONLY public.pengajuan_token_lain
    ADD CONSTRAINT pengajuan_token_lain_asal_id_fkey FOREIGN KEY (asal_id) REFERENCES public.pengajuan_mahasiswa(id) ON DELETE CASCADE;

ALTER TABLE ONLY public.pengajuan_token_lain
    ADD CONSTRAINT pengajuan_token_lain_pengajuan_id_fkey FOREIGN KEY (pengajuan_id) REFERENCES public.pengajuan_mahasiswa(id) ON DELETE CASCADE;

ALTER TABLE ONLY public.perwalian_catatan
    ADD CONSTRAINT perwalian_catatan_dosen_id_fkey FOREIGN KEY (dosen_id) REFERENCES public.dosen(id);

ALTER TABLE ONLY public.perwalian_catatan
    ADD CONSTRAINT perwalian_catatan_nim_ts_semester_fkey FOREIGN KEY (nim, ts, semester) REFERENCES public.mahasiswa_semester(nim, ts, semester) ON UPDATE CASCADE ON DELETE CASCADE;

ALTER TABLE ONLY public.pintasan_saya
    ADD CONSTRAINT pintasan_saya_dosen_id_fkey FOREIGN KEY (dosen_id) REFERENCES public.dosen(id) ON DELETE CASCADE;

ALTER TABLE ONLY public.portofolio_berkas
    ADD CONSTRAINT portofolio_berkas_kurikulum_kode_mk_fkey FOREIGN KEY (kurikulum, kode_mk) REFERENCES public.ref_mata_kuliah(kurikulum, kode) ON UPDATE CASCADE ON DELETE CASCADE;

ALTER TABLE ONLY public.rapat
    ADD CONSTRAINT rapat_dibuat_oleh_fkey FOREIGN KEY (dibuat_oleh) REFERENCES public.dosen(id);

ALTER TABLE ONLY public.rapat
    ADD CONSTRAINT rapat_dokumen_id_fkey FOREIGN KEY (dokumen_id) REFERENCES public.dokumen(id) ON DELETE SET NULL;

ALTER TABLE ONLY public.rapat_peserta
    ADD CONSTRAINT rapat_peserta_dosen_id_fkey FOREIGN KEY (dosen_id) REFERENCES public.dosen(id) ON DELETE SET NULL;

ALTER TABLE ONLY public.rapat_peserta
    ADD CONSTRAINT rapat_peserta_rapat_id_fkey FOREIGN KEY (rapat_id) REFERENCES public.rapat(id) ON DELETE CASCADE;

ALTER TABLE ONLY public.rapat_tindak
    ADD CONSTRAINT rapat_tindak_pj_dosen_id_fkey FOREIGN KEY (pj_dosen_id) REFERENCES public.dosen(id) ON DELETE SET NULL;

ALTER TABLE ONLY public.rapat_tindak
    ADD CONSTRAINT rapat_tindak_rapat_id_fkey FOREIGN KEY (rapat_id) REFERENCES public.rapat(id) ON DELETE CASCADE;

ALTER TABLE ONLY public.ref_cpl_korelasi
    ADD CONSTRAINT ref_cpl_korelasi_kurikulum_asal_cpl_asal_fkey FOREIGN KEY (kurikulum_asal, cpl_asal) REFERENCES public.ref_cpl(kurikulum, kode) ON UPDATE CASCADE ON DELETE CASCADE;

ALTER TABLE ONLY public.ref_cpl_korelasi
    ADD CONSTRAINT ref_cpl_korelasi_kurikulum_tujuan_cpl_tujuan_fkey FOREIGN KEY (kurikulum_tujuan, cpl_tujuan) REFERENCES public.ref_cpl(kurikulum, kode) ON UPDATE CASCADE ON DELETE CASCADE;

ALTER TABLE ONLY public.ref_mata_kuliah
    ADD CONSTRAINT ref_mata_kuliah_koordinator_fk FOREIGN KEY (koordinator_nidn) REFERENCES public.dosen(nidn) ON UPDATE CASCADE ON DELETE SET NULL;

ALTER TABLE ONLY public.ref_mk_cpl
    ADD CONSTRAINT ref_mk_cpl_kurikulum_cpl_fkey FOREIGN KEY (kurikulum, cpl) REFERENCES public.ref_cpl(kurikulum, kode) ON UPDATE CASCADE ON DELETE CASCADE;

ALTER TABLE ONLY public.ref_mk_cpl
    ADD CONSTRAINT ref_mk_cpl_kurikulum_kode_mk_fkey FOREIGN KEY (kurikulum, kode_mk) REFERENCES public.ref_mata_kuliah(kurikulum, kode) ON UPDATE CASCADE ON DELETE CASCADE;

ALTER TABLE ONLY public.ref_mk_padanan
    ADD CONSTRAINT ref_mk_padanan_kurikulum_baru_kode_baru_fkey FOREIGN KEY (kurikulum_baru, kode_baru) REFERENCES public.ref_mata_kuliah(kurikulum, kode) ON UPDATE CASCADE ON DELETE CASCADE;

ALTER TABLE ONLY public.ref_mk_padanan
    ADD CONSTRAINT ref_mk_padanan_kurikulum_lama_kode_lama_fkey FOREIGN KEY (kurikulum_lama, kode_lama) REFERENCES public.ref_mata_kuliah(kurikulum, kode) ON UPDATE CASCADE ON DELETE CASCADE;

ALTER TABLE ONLY public.ref_skema_dana
    ADD CONSTRAINT ref_skema_dana_kelompok_fkey FOREIGN KEY (kelompok) REFERENCES public.ref_kelompok_dana(kode);

ALTER TABLE ONLY public.ref_topik_keahlian
    ADD CONSTRAINT ref_topik_keahlian_bidang_fkey FOREIGN KEY (bidang) REFERENCES public.ref_bidang_keahlian(kode) ON UPDATE CASCADE;

ALTER TABLE ONLY public.sdm_rencana
    ADD CONSTRAINT sdm_rencana_dosen_id_fkey FOREIGN KEY (dosen_id) REFERENCES public.dosen(id) ON DELETE CASCADE;

ALTER TABLE ONLY public.sdm_rencana
    ADD CONSTRAINT sdm_rencana_tendik_id_fkey FOREIGN KEY (tendik_id) REFERENCES public.lkps_tendik(id) ON DELETE CASCADE;

ALTER TABLE ONLY public.sidik_pdf
    ADD CONSTRAINT sidik_pdf_oleh_fkey FOREIGN KEY (oleh) REFERENCES public.dosen(id) ON DELETE SET NULL;

ALTER TABLE ONLY public.soal_validasi
    ADD CONSTRAINT soal_validasi_kurikulum_kode_mk_fkey FOREIGN KEY (kurikulum, kode_mk) REFERENCES public.ref_mata_kuliah(kurikulum, kode) ON UPDATE CASCADE ON DELETE CASCADE;

ALTER TABLE ONLY public.soal_validasi
    ADD CONSTRAINT soal_validasi_validator_id_fkey FOREIGN KEY (validator_id) REFERENCES public.dosen(id) ON DELETE SET NULL;

ALTER TABLE ONLY public.spmi_capaian
    ADD CONSTRAINT spmi_capaian_dokumen_id_fkey FOREIGN KEY (dokumen_id) REFERENCES public.dokumen(id) ON DELETE SET NULL;

ALTER TABLE ONLY public.spmi_capaian
    ADD CONSTRAINT spmi_capaian_standar_id_fkey FOREIGN KEY (standar_id) REFERENCES public.spmi_standar(id) ON DELETE CASCADE;

ALTER TABLE ONLY public.spmi_standar
    ADD CONSTRAINT spmi_standar_dokumen_id_fkey FOREIGN KEY (dokumen_id) REFERENCES public.dokumen(id) ON DELETE SET NULL;

ALTER TABLE ONLY public.spmi_standar_revisi
    ADD CONSTRAINT spmi_standar_revisi_dokumen_id_fkey FOREIGN KEY (dokumen_id) REFERENCES public.dokumen(id) ON DELETE SET NULL;

ALTER TABLE ONLY public.spmi_standar_revisi
    ADD CONSTRAINT spmi_standar_revisi_rapat_id_fkey FOREIGN KEY (rapat_id) REFERENCES public.rapat(id) ON DELETE SET NULL;

ALTER TABLE ONLY public.spmi_standar_revisi
    ADD CONSTRAINT spmi_standar_revisi_standar_id_fkey FOREIGN KEY (standar_id) REFERENCES public.spmi_standar(id) ON DELETE CASCADE;

ALTER TABLE ONLY public.spmi_standar_revisi
    ADD CONSTRAINT spmi_standar_revisi_temuan_id_fkey FOREIGN KEY (temuan_id) REFERENCES public.ami_temuan(id) ON DELETE SET NULL;

ALTER TABLE ONLY public.surat
    ADD CONSTRAINT surat_dibuat_oleh_fkey FOREIGN KEY (dibuat_oleh) REFERENCES public.dosen(id) ON DELETE SET NULL;

ALTER TABLE ONLY public.surat_jejak
    ADD CONSTRAINT surat_jejak_oleh_id_fkey FOREIGN KEY (oleh_id) REFERENCES public.dosen(id) ON DELETE SET NULL;

ALTER TABLE ONLY public.surat_jejak
    ADD CONSTRAINT surat_jejak_surat_id_fkey FOREIGN KEY (surat_id) REFERENCES public.surat(id) ON DELETE CASCADE;

ALTER TABLE ONLY public.surat
    ADD CONSTRAINT surat_jenis_fkey FOREIGN KEY (jenis) REFERENCES public.surat_jenis(kode);

ALTER TABLE ONLY public.surat_kabar
    ADD CONSTRAINT surat_kabar_dosen_id_fkey FOREIGN KEY (dosen_id) REFERENCES public.dosen(id) ON DELETE CASCADE;

ALTER TABLE ONLY public.surat_kabar
    ADD CONSTRAINT surat_kabar_surat_id_fkey FOREIGN KEY (surat_id) REFERENCES public.surat(id) ON DELETE CASCADE;

ALTER TABLE ONLY public.surat
    ADD CONSTRAINT surat_pengajuan_id_fkey FOREIGN KEY (pengajuan_id) REFERENCES public.pengajuan_mahasiswa(id) ON DELETE SET NULL;

ALTER TABLE ONLY public.surat
    ADD CONSTRAINT surat_sah_oleh_fkey FOREIGN KEY (sah_oleh) REFERENCES public.dosen(id) ON DELETE SET NULL;

ALTER TABLE ONLY public.survei_jawaban
    ADD CONSTRAINT survei_jawaban_survei_id_fkey FOREIGN KEY (survei_id) REFERENCES public.survei(id) ON DELETE CASCADE;

ALTER TABLE ONLY public.ta_bimbingan
    ADD CONSTRAINT ta_bimbingan_pembimbing_id_fkey FOREIGN KEY (pembimbing_id) REFERENCES public.dosen(id) ON DELETE SET NULL;

ALTER TABLE ONLY public.ta_kuota
    ADD CONSTRAINT ta_kuota_dosen_id_fkey FOREIGN KEY (dosen_id) REFERENCES public.dosen(id) ON DELETE CASCADE;

ALTER TABLE ONLY public.ta_nilai
    ADD CONSTRAINT ta_nilai_jadwal_id_fkey FOREIGN KEY (jadwal_id) REFERENCES public.jadwal_ta(id) ON DELETE CASCADE;

ALTER TABLE ONLY public.ta_nilai
    ADD CONSTRAINT ta_nilai_rubrik_id_fkey FOREIGN KEY (rubrik_id) REFERENCES public.ta_rubrik(id);

ALTER TABLE ONLY public.ta_pengingat_terkirim
    ADD CONSTRAINT ta_pengingat_terkirim_jadwal_id_fkey FOREIGN KEY (jadwal_id) REFERENCES public.jadwal_ta(id) ON DELETE CASCADE;

ALTER TABLE ONLY public.ta_ubah
    ADD CONSTRAINT ta_ubah_baru1_fkey FOREIGN KEY (baru1) REFERENCES public.dosen(id) ON DELETE SET NULL;

ALTER TABLE ONLY public.ta_ubah
    ADD CONSTRAINT ta_ubah_baru2_fkey FOREIGN KEY (baru2) REFERENCES public.dosen(id) ON DELETE SET NULL;

ALTER TABLE ONLY public.ta_ubah
    ADD CONSTRAINT ta_ubah_lama1_fkey FOREIGN KEY (lama1) REFERENCES public.dosen(id) ON DELETE SET NULL;

ALTER TABLE ONLY public.ta_ubah
    ADD CONSTRAINT ta_ubah_lama2_fkey FOREIGN KEY (lama2) REFERENCES public.dosen(id) ON DELETE SET NULL;

ALTER TABLE ONLY public.ta_ubah
    ADD CONSTRAINT ta_ubah_pengajuan_id_fkey FOREIGN KEY (pengajuan_id) REFERENCES public.pengajuan_mahasiswa(id) ON DELETE CASCADE;

ALTER TABLE ONLY public.ta_ubah_ttd
    ADD CONSTRAINT ta_ubah_ttd_dosen_id_fkey FOREIGN KEY (dosen_id) REFERENCES public.dosen(id) ON DELETE SET NULL;

ALTER TABLE ONLY public.ta_ubah_ttd
    ADD CONSTRAINT ta_ubah_ttd_ubah_id_fkey FOREIGN KEY (ubah_id) REFERENCES public.ta_ubah(id) ON DELETE CASCADE;

ALTER TABLE ONLY public.tanya_jawab
    ADD CONSTRAINT tanya_jawab_sumber_id_fkey FOREIGN KEY (sumber_id) REFERENCES public.masukan_mahasiswa(id) ON DELETE SET NULL;

ALTER TABLE ONLY public.target_dosen
    ADD CONSTRAINT target_dosen_dosen_id_fkey FOREIGN KEY (dosen_id) REFERENCES public.dosen(id) ON DELETE CASCADE;

ALTER TABLE ONLY public.ttd_dokumen
    ADD CONSTRAINT ttd_dokumen_diajukan_oleh_fkey FOREIGN KEY (diajukan_oleh) REFERENCES public.dosen(id) ON DELETE SET NULL;

ALTER TABLE ONLY public.ttd_dokumen
    ADD CONSTRAINT ttd_dokumen_dihapus_oleh_fkey FOREIGN KEY (dihapus_oleh) REFERENCES public.dosen(id) ON DELETE SET NULL;

ALTER TABLE ONLY public.ttd_dokumen
    ADD CONSTRAINT ttd_dokumen_diputuskan_oleh_fkey FOREIGN KEY (diputuskan_oleh) REFERENCES public.dosen(id) ON DELETE SET NULL;

ALTER TABLE ONLY public.ttd_dokumen
    ADD CONSTRAINT ttd_dokumen_diunduh_oleh_fkey FOREIGN KEY (diunduh_oleh) REFERENCES public.dosen(id) ON DELETE SET NULL;

ALTER TABLE ONLY public.ttd_qr
    ADD CONSTRAINT ttd_qr_penanda_id_fkey FOREIGN KEY (penanda_id) REFERENCES public.dosen(id) ON DELETE SET NULL;

ALTER TABLE ONLY public.ttd_spesimen
    ADD CONSTRAINT ttd_spesimen_dosen_id_fkey FOREIGN KEY (dosen_id) REFERENCES public.dosen(id) ON DELETE CASCADE;

ALTER TABLE ONLY public.ujian_jadwal
    ADD CONSTRAINT ujian_jadwal_kelas_id_fkey FOREIGN KEY (kelas_id) REFERENCES public.kelas_kuliah(id) ON DELETE CASCADE;

ALTER TABLE ONLY public.ujian_pengawas
    ADD CONSTRAINT ujian_pengawas_dosen_id_fkey FOREIGN KEY (dosen_id) REFERENCES public.dosen(id) ON DELETE CASCADE;

ALTER TABLE ONLY public.ujian_pengawas
    ADD CONSTRAINT ujian_pengawas_ujian_id_fkey FOREIGN KEY (ujian_id) REFERENCES public.ujian_jadwal(id) ON DELETE CASCADE;

ALTER TABLE ONLY public.yudisium_kabar
    ADD CONSTRAINT yudisium_kabar_pengajuan_id_fkey FOREIGN KEY (pengajuan_id) REFERENCES public.pengajuan_mahasiswa(id) ON DELETE CASCADE;

ALTER TABLE ONLY public.yudisium_salinan
    ADD CONSTRAINT yudisium_salinan_berkas_id_fkey FOREIGN KEY (berkas_id) REFERENCES public.pengajuan_berkas(id) ON DELETE SET NULL;

ALTER TABLE ONLY public.yudisium_salinan
    ADD CONSTRAINT yudisium_salinan_oleh_fkey FOREIGN KEY (oleh) REFERENCES public.dosen(id) ON DELETE SET NULL;

ALTER TABLE ONLY public.yudisium_salinan
    ADD CONSTRAINT yudisium_salinan_pengajuan_id_fkey FOREIGN KEY (pengajuan_id) REFERENCES public.pengajuan_mahasiswa(id) ON DELETE CASCADE;

ALTER TABLE ONLY public.yudisium_salinan
    ADD CONSTRAINT yudisium_salinan_periode_id_fkey FOREIGN KEY (periode_id) REFERENCES public.yudisium_periode(id) ON DELETE CASCADE;

ALTER TABLE public.agenda_tugas ENABLE ROW LEVEL SECURITY;

CREATE POLICY agenda_tugas_baca ON public.agenda_tugas FOR SELECT TO authenticated USING ((( SELECT public.me() AS me) IS NOT NULL));

CREATE POLICY agenda_tugas_kelola ON public.agenda_tugas TO authenticated USING ((( SELECT public.is_admin() AS is_admin) OR ( SELECT public.koordinator_aktif('kaprodi'::text) AS koordinator_aktif) OR ( SELECT public.koordinator_aktif('gkm'::text) AS koordinator_aktif))) WITH CHECK ((( SELECT public.is_admin() AS is_admin) OR ( SELECT public.koordinator_aktif('kaprodi'::text) AS koordinator_aktif) OR ( SELECT public.koordinator_aktif('gkm'::text) AS koordinator_aktif)));

ALTER TABLE public.ajuan_bkd ENABLE ROW LEVEL SECURITY;

CREATE POLICY ajuan_bkd_admin ON public.ajuan_bkd TO authenticated USING (( SELECT public.is_admin() AS is_admin)) WITH CHECK (( SELECT public.is_admin() AS is_admin));

CREATE POLICY ajuan_bkd_ajukan ON public.ajuan_bkd FOR INSERT TO authenticated WITH CHECK (((oleh = ( SELECT public.me() AS me)) AND (status = 'menunggu'::text) AND public.bkd_milik(bkd_id)));

CREATE POLICY ajuan_bkd_baca ON public.ajuan_bkd FOR SELECT TO authenticated USING ((oleh = ( SELECT public.me() AS me)));

CREATE POLICY ajuan_bkd_batal ON public.ajuan_bkd FOR DELETE TO authenticated USING ((oleh = ( SELECT public.me() AS me)));

ALTER TABLE public.ajuan_hapus ENABLE ROW LEVEL SECURITY;

CREATE POLICY ajuan_hapus_admin ON public.ajuan_hapus TO authenticated USING (( SELECT public.is_admin() AS is_admin)) WITH CHECK (( SELECT public.is_admin() AS is_admin));

CREATE POLICY ajuan_hapus_ajukan ON public.ajuan_hapus FOR INSERT TO authenticated WITH CHECK ((public.penulis_karya(karya_id) AND (oleh = ( SELECT public.me() AS me))));

CREATE POLICY ajuan_hapus_baca ON public.ajuan_hapus FOR SELECT TO authenticated USING ((( SELECT public.me() AS me) IS NOT NULL));

CREATE POLICY ajuan_hapus_batal ON public.ajuan_hapus FOR DELETE TO authenticated USING ((oleh = ( SELECT public.me() AS me)));

ALTER TABLE public.ajuan_prestasi ENABLE ROW LEVEL SECURITY;

CREATE POLICY ajuan_prestasi_admin ON public.ajuan_prestasi TO authenticated USING (( SELECT public.is_admin() AS is_admin)) WITH CHECK (( SELECT public.is_admin() AS is_admin));

CREATE POLICY ajuan_prestasi_ajukan ON public.ajuan_prestasi FOR INSERT TO authenticated WITH CHECK (((oleh = ( SELECT public.me() AS me)) AND (status = 'menunggu'::text) AND public.prestasi_milik(prestasi_id)));

CREATE POLICY ajuan_prestasi_baca ON public.ajuan_prestasi FOR SELECT TO authenticated USING ((oleh = ( SELECT public.me() AS me)));

CREATE POLICY ajuan_prestasi_batal ON public.ajuan_prestasi FOR DELETE TO authenticated USING ((oleh = ( SELECT public.me() AS me)));

ALTER TABLE public.ajuan_ubah ENABLE ROW LEVEL SECURITY;

CREATE POLICY ajuan_ubah_admin ON public.ajuan_ubah TO authenticated USING (( SELECT public.is_admin() AS is_admin)) WITH CHECK (( SELECT public.is_admin() AS is_admin));

CREATE POLICY ajuan_ubah_ajukan ON public.ajuan_ubah FOR INSERT TO authenticated WITH CHECK (((oleh = ( SELECT public.me() AS me)) AND (status = 'menunggu'::text) AND (((jenis = 'karya'::text) AND (public.penulis_karya(karya_id) OR (EXISTS ( SELECT 1
   FROM public.karya k
  WHERE ((k.id = ajuan_ubah.karya_id) AND (k.dilaporkan_oleh = ( SELECT public.me() AS me))))))) OR ((jenis = 'profil'::text) AND (dosen_id = ( SELECT public.me() AS me))))));

CREATE POLICY ajuan_ubah_baca ON public.ajuan_ubah FOR SELECT TO authenticated USING ((( SELECT public.me() AS me) IS NOT NULL));

CREATE POLICY ajuan_ubah_batal ON public.ajuan_ubah FOR DELETE TO authenticated USING ((oleh = ( SELECT public.me() AS me)));

ALTER TABLE public.ami_temuan ENABLE ROW LEVEL SECURITY;

CREATE POLICY ami_temuan_admin ON public.ami_temuan TO authenticated USING (( SELECT public.is_admin() AS is_admin)) WITH CHECK (( SELECT public.is_admin() AS is_admin));

CREATE POLICY ami_temuan_baca ON public.ami_temuan FOR SELECT TO authenticated USING ((( SELECT public.me() AS me) IS NOT NULL));

CREATE POLICY ami_temuan_gkm ON public.ami_temuan TO authenticated USING (public.boleh_mutu()) WITH CHECK (public.boleh_mutu());

ALTER TABLE public.asisten_lamaran ENABLE ROW LEVEL SECURITY;

CREATE POLICY asisten_lamaran_baca ON public.asisten_lamaran FOR SELECT TO authenticated USING (public.asisten_kelola(rekrutmen_id));

CREATE POLICY asisten_lamaran_ubah ON public.asisten_lamaran FOR UPDATE TO authenticated USING (public.asisten_kelola(rekrutmen_id)) WITH CHECK (public.asisten_kelola(rekrutmen_id));

ALTER TABLE public.asisten_rekrutmen ENABLE ROW LEVEL SECURITY;

CREATE POLICY asisten_rekrutmen_baca ON public.asisten_rekrutmen FOR SELECT TO authenticated USING (true);

CREATE POLICY asisten_rekrutmen_hapus ON public.asisten_rekrutmen FOR DELETE TO authenticated USING ((public.asisten_kelola(id) AND (NOT (EXISTS ( SELECT 1
   FROM public.asisten_lamaran l
  WHERE (l.rekrutmen_id = asisten_rekrutmen.id))))));

CREATE POLICY asisten_rekrutmen_tambah ON public.asisten_rekrutmen FOR INSERT TO authenticated WITH CHECK ((( SELECT public.is_admin() AS is_admin) OR ( SELECT public.koordinator_aktif('kaprodi'::text) AS koordinator_aktif) OR ((laboratorium_id IS NOT NULL) AND public.kepala_lab_dari(laboratorium_id))));

CREATE POLICY asisten_rekrutmen_ubah ON public.asisten_rekrutmen FOR UPDATE TO authenticated USING (public.asisten_kelola(id)) WITH CHECK (public.asisten_kelola(id));

ALTER TABLE public.berhalangan_konfirmasi ENABLE ROW LEVEL SECURITY;

CREATE POLICY berhalangan_konfirmasi_baca ON public.berhalangan_konfirmasi FOR SELECT TO authenticated USING (((dosen_id = ( SELECT public.me() AS me)) OR public.pengatur_jadwal()));

CREATE POLICY berhalangan_konfirmasi_tulis ON public.berhalangan_konfirmasi TO authenticated USING (((dosen_id = ( SELECT public.me() AS me)) OR ( SELECT public.is_admin() AS is_admin))) WITH CHECK ((((dosen_id = ( SELECT public.me() AS me)) AND (( SELECT public.me() AS me) IS NOT NULL)) OR ( SELECT public.is_admin() AS is_admin)));

ALTER TABLE public.berkas_buang_antre ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.butir_bukti ENABLE ROW LEVEL SECURITY;

CREATE POLICY butir_bukti_admin ON public.butir_bukti TO authenticated USING (( SELECT public.is_admin() AS is_admin)) WITH CHECK (( SELECT public.is_admin() AS is_admin));

CREATE POLICY butir_bukti_baca ON public.butir_bukti FOR SELECT TO authenticated USING ((( SELECT public.me() AS me) IS NOT NULL));

CREATE POLICY butir_bukti_gkm ON public.butir_bukti TO authenticated USING (public.boleh_mutu()) WITH CHECK (public.boleh_mutu());

ALTER TABLE public.cpl_berkas ENABLE ROW LEVEL SECURITY;

CREATE POLICY cpl_berkas_admin ON public.cpl_berkas TO authenticated USING (( SELECT public.is_admin() AS is_admin)) WITH CHECK (( SELECT public.is_admin() AS is_admin));

CREATE POLICY cpl_berkas_baca_sendiri ON public.cpl_berkas FOR SELECT TO authenticated USING (public.cpl_kelas_milik(kelas_id));

CREATE POLICY cpl_berkas_tambah_sendiri ON public.cpl_berkas FOR INSERT TO authenticated WITH CHECK (public.cpl_kelas_milik(kelas_id));

ALTER TABLE public.cpl_kelas ENABLE ROW LEVEL SECURITY;

CREATE POLICY cpl_kelas_admin ON public.cpl_kelas TO authenticated USING (( SELECT public.is_admin() AS is_admin)) WITH CHECK (( SELECT public.is_admin() AS is_admin));

CREATE POLICY cpl_kelas_baca_sendiri ON public.cpl_kelas FOR SELECT TO authenticated USING (((( SELECT public.me() AS me) IS NOT NULL) AND (lower(dosen_email) = ( SELECT public.email_saya() AS email_saya))));

CREATE POLICY cpl_kelas_gkm ON public.cpl_kelas FOR SELECT TO authenticated USING (public.boleh_mutu());

ALTER TABLE public.cpl_ringkasan ENABLE ROW LEVEL SECURITY;

CREATE POLICY cpl_ringkasan_admin ON public.cpl_ringkasan TO authenticated USING (( SELECT public.is_admin() AS is_admin)) WITH CHECK (( SELECT public.is_admin() AS is_admin));

CREATE POLICY cpl_ringkasan_baca ON public.cpl_ringkasan FOR SELECT TO authenticated USING ((( SELECT public.me() AS me) IS NOT NULL));

ALTER TABLE public.dokumen ENABLE ROW LEVEL SECURITY;

CREATE POLICY dokumen_admin ON public.dokumen TO authenticated USING (( SELECT public.is_admin() AS is_admin)) WITH CHECK (( SELECT public.is_admin() AS is_admin));

CREATE POLICY dokumen_baca ON public.dokumen FOR SELECT TO authenticated USING ((( SELECT public.me() AS me) IS NOT NULL));

CREATE POLICY dokumen_gkm ON public.dokumen TO authenticated USING (public.boleh_mutu()) WITH CHECK (public.boleh_mutu());

CREATE POLICY dokumen_sk_kelola ON public.dokumen TO authenticated USING (((jenis = 'sk'::text) AND ( SELECT public.surat_kelola() AS surat_kelola))) WITH CHECK (((jenis = 'sk'::text) AND ( SELECT public.surat_kelola() AS surat_kelola)));

ALTER TABLE public.dosen ENABLE ROW LEVEL SECURITY;

CREATE POLICY dosen_admin ON public.dosen TO authenticated USING (( SELECT public.is_admin() AS is_admin)) WITH CHECK (( SELECT public.is_admin() AS is_admin));

ALTER TABLE public.dosen_ampu_ts ENABLE ROW LEVEL SECURITY;

CREATE POLICY dosen_ampu_ts_admin ON public.dosen_ampu_ts TO authenticated USING (( SELECT public.is_admin() AS is_admin)) WITH CHECK (( SELECT public.is_admin() AS is_admin));

CREATE POLICY dosen_ampu_ts_baca ON public.dosen_ampu_ts FOR SELECT TO authenticated USING ((( SELECT public.me() AS me) IS NOT NULL));

CREATE POLICY dosen_baca ON public.dosen FOR SELECT TO authenticated USING ((( SELECT public.me() AS me) IS NOT NULL));

ALTER TABLE public.dosen_berhalangan ENABLE ROW LEVEL SECURITY;

CREATE POLICY dosen_berhalangan_baca ON public.dosen_berhalangan FOR SELECT TO authenticated USING (((dosen_id = ( SELECT public.me() AS me)) OR public.pengatur_jadwal()));

ALTER TABLE public.dosen_berhalangan_rentang ENABLE ROW LEVEL SECURITY;

CREATE POLICY dosen_berhalangan_rentang_baca ON public.dosen_berhalangan_rentang FOR SELECT TO authenticated USING (((dosen_id = ( SELECT public.me() AS me)) OR public.pengatur_jadwal()));

CREATE POLICY dosen_berhalangan_rentang_tulis ON public.dosen_berhalangan_rentang TO authenticated USING (((dosen_id = ( SELECT public.me() AS me)) OR ( SELECT public.is_admin() AS is_admin))) WITH CHECK ((((dosen_id = ( SELECT public.me() AS me)) AND (( SELECT public.me() AS me) IS NOT NULL)) OR ( SELECT public.is_admin() AS is_admin)));

ALTER TABLE public.dosen_berhalangan_tgl ENABLE ROW LEVEL SECURITY;

CREATE POLICY dosen_berhalangan_tgl_baca ON public.dosen_berhalangan_tgl FOR SELECT TO authenticated USING (((dosen_id = ( SELECT public.me() AS me)) OR public.pengatur_jadwal()));

CREATE POLICY dosen_berhalangan_tgl_tulis ON public.dosen_berhalangan_tgl TO authenticated USING (((dosen_id = ( SELECT public.me() AS me)) OR ( SELECT public.is_admin() AS is_admin))) WITH CHECK ((((dosen_id = ( SELECT public.me() AS me)) AND (( SELECT public.me() AS me) IS NOT NULL)) OR ( SELECT public.is_admin() AS is_admin)));

CREATE POLICY dosen_berhalangan_tulis ON public.dosen_berhalangan TO authenticated USING (((dosen_id = ( SELECT public.me() AS me)) OR ( SELECT public.is_admin() AS is_admin))) WITH CHECK ((((dosen_id = ( SELECT public.me() AS me)) AND (( SELECT public.me() AS me) IS NOT NULL)) OR ( SELECT public.is_admin() AS is_admin)));

ALTER TABLE public.evaluasi_mk ENABLE ROW LEVEL SECURITY;

CREATE POLICY evaluasi_mk_admin ON public.evaluasi_mk TO authenticated USING (( SELECT public.is_admin() AS is_admin)) WITH CHECK (( SELECT public.is_admin() AS is_admin));

CREATE POLICY evaluasi_mk_baca ON public.evaluasi_mk FOR SELECT TO authenticated USING (((dosen_id = ( SELECT public.me() AS me)) OR public.lihat_semua_hibah() OR public.boleh_mutu() OR ( SELECT public.koordinator_aktif('kaprodi'::text) AS koordinator_aktif)));

CREATE POLICY evaluasi_mk_gkm ON public.evaluasi_mk TO authenticated USING (public.boleh_mutu()) WITH CHECK (public.boleh_mutu());

CREATE POLICY evaluasi_mk_pengampu ON public.evaluasi_mk FOR UPDATE TO authenticated USING ((dosen_id = ( SELECT public.me() AS me))) WITH CHECK ((dosen_id = ( SELECT public.me() AS me)));

ALTER TABLE public.evaluasi_tindak ENABLE ROW LEVEL SECURITY;

CREATE POLICY evaluasi_tindak_admin ON public.evaluasi_tindak TO authenticated USING (( SELECT public.is_admin() AS is_admin)) WITH CHECK (( SELECT public.is_admin() AS is_admin));

CREATE POLICY evaluasi_tindak_baca ON public.evaluasi_tindak FOR SELECT TO authenticated USING (((pj_id = ( SELECT public.me() AS me)) OR public.pengampu_evaluasi(evaluasi_id) OR public.lihat_semua_hibah() OR ( SELECT public.koordinator_aktif('kaprodi'::text) AS koordinator_aktif)));

CREATE POLICY evaluasi_tindak_gkm ON public.evaluasi_tindak TO authenticated USING (public.boleh_mutu()) WITH CHECK (public.boleh_mutu());

CREATE POLICY evaluasi_tindak_tambah ON public.evaluasi_tindak FOR INSERT TO authenticated WITH CHECK (public.pengampu_evaluasi(evaluasi_id));

CREATE POLICY evaluasi_tindak_ubah ON public.evaluasi_tindak FOR UPDATE TO authenticated USING (((pj_id = ( SELECT public.me() AS me)) OR public.pengampu_evaluasi(evaluasi_id))) WITH CHECK (((pj_id = ( SELECT public.me() AS me)) OR public.pengampu_evaluasi(evaluasi_id)));

ALTER TABLE public.galat_halaman ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.hari_libur ENABLE ROW LEVEL SECURITY;

CREATE POLICY hari_libur_admin ON public.hari_libur TO authenticated USING (( SELECT public.is_admin() AS is_admin)) WITH CHECK (( SELECT public.is_admin() AS is_admin));

CREATE POLICY hari_libur_baca ON public.hari_libur FOR SELECT TO authenticated USING (((( SELECT public.me() AS me) IS NOT NULL) OR ( SELECT public.is_admin() AS is_admin)));

ALTER TABLE public.hibah_ajuan ENABLE ROW LEVEL SECURITY;

CREATE POLICY hibah_ajuan_baca ON public.hibah_ajuan FOR SELECT TO authenticated USING ((public.lihat_semua_hibah() OR (dibuat_oleh = ( SELECT public.me() AS me)) OR public.tim_hibah(id)));

CREATE POLICY hibah_ajuan_hapus ON public.hibah_ajuan FOR DELETE TO authenticated USING ((( SELECT public.is_admin() AS is_admin) OR public.tim_hibah(id)));

CREATE POLICY hibah_ajuan_tambah ON public.hibah_ajuan FOR INSERT TO authenticated WITH CHECK ((public.boleh_hibah() AND (dibuat_oleh = ( SELECT public.me() AS me))));

CREATE POLICY hibah_ajuan_ubah ON public.hibah_ajuan FOR UPDATE TO authenticated USING ((( SELECT public.is_admin() AS is_admin) OR public.tim_hibah(id))) WITH CHECK ((( SELECT public.is_admin() AS is_admin) OR public.tim_hibah(id)));

ALTER TABLE public.hibah_panggilan ENABLE ROW LEVEL SECURITY;

CREATE POLICY hibah_panggilan_admin ON public.hibah_panggilan TO authenticated USING (( SELECT public.is_admin() AS is_admin)) WITH CHECK (( SELECT public.is_admin() AS is_admin));

CREATE POLICY hibah_panggilan_baca ON public.hibah_panggilan FOR SELECT TO authenticated USING ((( SELECT public.me() AS me) IS NOT NULL));

ALTER TABLE public.hibah_tim ENABLE ROW LEVEL SECURITY;

CREATE POLICY hibah_tim_baca ON public.hibah_tim FOR SELECT TO authenticated USING ((public.lihat_semua_hibah() OR public.tim_hibah(ajuan_id)));

CREATE POLICY hibah_tim_ubah ON public.hibah_tim TO authenticated USING ((( SELECT public.is_admin() AS is_admin) OR public.tim_hibah(ajuan_id))) WITH CHECK ((( SELECT public.is_admin() AS is_admin) OR public.tim_hibah(ajuan_id)));

ALTER TABLE public.insentif_pengajuan ENABLE ROW LEVEL SECURITY;

CREATE POLICY insentif_pengajuan_baca ON public.insentif_pengajuan FOR SELECT TO authenticated USING ((public.pengelola_insentif() OR (EXISTS ( SELECT 1
   FROM public.insentif_publikasi i
  WHERE ((i.pengajuan_id = insentif_pengajuan.id) AND ((i.pengklaim_id = ( SELECT public.me() AS me)) OR public.penulis_karya(i.karya_id)))))));

ALTER TABLE public.insentif_publikasi ENABLE ROW LEVEL SECURITY;

CREATE POLICY insentif_publikasi_baca ON public.insentif_publikasi FOR SELECT TO authenticated USING (((pengklaim_id = ( SELECT public.me() AS me)) OR public.penulis_karya(karya_id) OR public.pengelola_insentif()));

ALTER TABLE public.jadwal_hari ENABLE ROW LEVEL SECURITY;

CREATE POLICY jadwal_hari_admin ON public.jadwal_hari TO authenticated USING (( SELECT public.is_admin() AS is_admin)) WITH CHECK (( SELECT public.is_admin() AS is_admin));

CREATE POLICY jadwal_hari_baca ON public.jadwal_hari FOR SELECT TO authenticated USING ((( SELECT public.me() AS me) IS NOT NULL));

ALTER TABLE public.jadwal_kuliah ENABLE ROW LEVEL SECURITY;

CREATE POLICY jadwal_kuliah_baca ON public.jadwal_kuliah FOR SELECT TO authenticated USING (((( SELECT public.me() AS me) IS NOT NULL) AND (public.pengatur_kelas() OR (EXISTS ( SELECT 1
   FROM public.kelas_kuliah k
  WHERE ((k.id = jadwal_kuliah.kelas_id) AND public.jadwal_periode_sah(k.tahun_akademik, k.semester)))))));

ALTER TABLE public.jadwal_kuliah_sah ENABLE ROW LEVEL SECURITY;

CREATE POLICY jadwal_kuliah_sah_baca ON public.jadwal_kuliah_sah FOR SELECT TO authenticated USING ((( SELECT public.me() AS me) IS NOT NULL));

ALTER TABLE public.jadwal_slot ENABLE ROW LEVEL SECURITY;

CREATE POLICY jadwal_slot_admin ON public.jadwal_slot TO authenticated USING (( SELECT public.is_admin() AS is_admin)) WITH CHECK (( SELECT public.is_admin() AS is_admin));

CREATE POLICY jadwal_slot_baca ON public.jadwal_slot FOR SELECT TO authenticated USING ((( SELECT public.me() AS me) IS NOT NULL));

ALTER TABLE public.jadwal_ta ENABLE ROW LEVEL SECURITY;

CREATE POLICY jadwal_ta_admin ON public.jadwal_ta TO authenticated USING (( SELECT public.is_admin() AS is_admin)) WITH CHECK (( SELECT public.is_admin() AS is_admin));

CREATE POLICY jadwal_ta_baca ON public.jadwal_ta FOR SELECT TO authenticated USING ((( SELECT public.me() AS me) IS NOT NULL));

CREATE POLICY jadwal_ta_koordinator ON public.jadwal_ta TO authenticated USING (( SELECT public.boleh_tabel('jadwal_ta'::text) AS boleh_tabel)) WITH CHECK (( SELECT public.boleh_tabel('jadwal_ta'::text) AS boleh_tabel));

ALTER TABLE public.jejak ENABLE ROW LEVEL SECURITY;

CREATE POLICY jejak_admin_baca ON public.jejak FOR SELECT TO authenticated USING (( SELECT public.is_admin() AS is_admin));

CREATE POLICY kabar_admin ON public.kabar_kegiatan TO authenticated USING (( SELECT public.is_admin() AS is_admin)) WITH CHECK (( SELECT public.is_admin() AS is_admin));

CREATE POLICY kabar_ajukan ON public.kabar_kegiatan FOR INSERT TO authenticated WITH CHECK (((( SELECT public.me() AS me) IS NOT NULL) AND (dilaporkan_oleh = ( SELECT public.me() AS me)) AND (status = 'diajukan'::text) AND (catatan IS NULL)));

CREATE POLICY kabar_baca ON public.kabar_kegiatan FOR SELECT TO authenticated USING ((( SELECT public.me() AS me) IS NOT NULL));

CREATE POLICY kabar_hapus ON public.kabar_kegiatan FOR DELETE TO authenticated USING (((dilaporkan_oleh = ( SELECT public.me() AS me)) AND (status <> 'terbit'::text)));

ALTER TABLE public.kabar_kegiatan ENABLE ROW LEVEL SECURITY;

CREATE POLICY kabar_ubah ON public.kabar_kegiatan FOR UPDATE TO authenticated USING (((dilaporkan_oleh = ( SELECT public.me() AS me)) AND (status <> 'terbit'::text))) WITH CHECK (((dilaporkan_oleh = ( SELECT public.me() AS me)) AND (status = 'diajukan'::text) AND (catatan IS NULL)));

ALTER TABLE public.kalender_akademik ENABLE ROW LEVEL SECURITY;

CREATE POLICY kalender_akademik_admin ON public.kalender_akademik TO authenticated USING (( SELECT public.is_admin() AS is_admin)) WITH CHECK (( SELECT public.is_admin() AS is_admin));

CREATE POLICY kalender_akademik_baca ON public.kalender_akademik FOR SELECT TO authenticated USING ((( SELECT public.me() AS me) IS NOT NULL));

ALTER TABLE public.karya ENABLE ROW LEVEL SECURITY;

CREATE POLICY karya_admin ON public.karya TO authenticated USING ((( SELECT public.is_admin() AS is_admin) AND ((status <> 'draf'::text) OR (dilaporkan_oleh = ( SELECT public.me() AS me))))) WITH CHECK (( SELECT public.is_admin() AS is_admin));

CREATE POLICY karya_baca ON public.karya FOR SELECT TO authenticated USING (((( SELECT public.me() AS me) IS NOT NULL) AND ((status <> 'draf'::text) OR (dilaporkan_oleh = ( SELECT public.me() AS me)) OR public.penulis_karya(id))));

ALTER TABLE public.karya_bukti ENABLE ROW LEVEL SECURITY;

CREATE POLICY karya_bukti_admin ON public.karya_bukti TO authenticated USING (( SELECT public.is_admin() AS is_admin)) WITH CHECK (( SELECT public.is_admin() AS is_admin));

CREATE POLICY karya_bukti_baca ON public.karya_bukti FOR SELECT TO authenticated USING ((( SELECT public.me() AS me) IS NOT NULL));

CREATE POLICY karya_bukti_hapus ON public.karya_bukti FOR DELETE TO authenticated USING (((oleh = ( SELECT public.me() AS me)) OR public.penulis_karya(karya_id)));

CREATE POLICY karya_bukti_tambah ON public.karya_bukti FOR INSERT TO authenticated WITH CHECK ((public.penulis_karya(karya_id) AND (oleh = ( SELECT public.me() AS me))));

CREATE POLICY karya_hapus ON public.karya FOR DELETE TO authenticated USING (((status <> 'terverifikasi'::text) AND (dilaporkan_oleh = ( SELECT public.me() AS me))));

ALTER TABLE public.karya_mahasiswa ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.karya_mitra ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.karya_penulis ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.karya_sitasi ENABLE ROW LEVEL SECURITY;

CREATE POLICY karya_sitasi_baca ON public.karya_sitasi FOR SELECT TO authenticated USING ((EXISTS ( SELECT 1
   FROM public.karya k
  WHERE (k.id = karya_sitasi.karya_id))));

CREATE POLICY karya_sitasi_tulis ON public.karya_sitasi TO authenticated USING ((public.penulis_karya(karya_id) OR (( SELECT public.is_admin() AS is_admin) AND (EXISTS ( SELECT 1
   FROM public.karya k
  WHERE (k.id = karya_sitasi.karya_id)))))) WITH CHECK ((public.penulis_karya(karya_id) OR (( SELECT public.is_admin() AS is_admin) AND (EXISTS ( SELECT 1
   FROM public.karya k
  WHERE (k.id = karya_sitasi.karya_id))))));

CREATE POLICY karya_tambah ON public.karya FOR INSERT TO authenticated WITH CHECK (((dilaporkan_oleh = ( SELECT public.me() AS me)) AND (status = ANY (ARRAY['diajukan'::text, 'draf'::text]))));

CREATE POLICY karya_ubah ON public.karya FOR UPDATE TO authenticated USING (((status <> 'terverifikasi'::text) AND public.penulis_karya(id))) WITH CHECK (((status = ANY (ARRAY['diajukan'::text, 'draf'::text])) AND public.penulis_karya(id)));

CREATE POLICY kata_visi_admin ON public.ref_kata_visi TO authenticated USING (( SELECT public.is_admin() AS is_admin)) WITH CHECK (( SELECT public.is_admin() AS is_admin));

CREATE POLICY kata_visi_baca ON public.ref_kata_visi FOR SELECT TO authenticated USING ((( SELECT public.me() AS me) IS NOT NULL));

ALTER TABLE public.kegiatan ENABLE ROW LEVEL SECURITY;

CREATE POLICY kegiatan_admin ON public.kegiatan TO authenticated USING (( SELECT public.is_admin() AS is_admin)) WITH CHECK (( SELECT public.is_admin() AS is_admin));

CREATE POLICY kegiatan_baca ON public.kegiatan FOR SELECT TO authenticated USING ((( SELECT public.me() AS me) IS NOT NULL));

ALTER TABLE public.kegiatan_dosen ENABLE ROW LEVEL SECURITY;

CREATE POLICY kegiatan_dosen_admin ON public.kegiatan_dosen TO authenticated USING (( SELECT public.is_admin() AS is_admin)) WITH CHECK (( SELECT public.is_admin() AS is_admin));

CREATE POLICY kegiatan_dosen_baca ON public.kegiatan_dosen FOR SELECT TO authenticated USING ((( SELECT public.me() AS me) IS NOT NULL));

ALTER TABLE public.kelas_batal ENABLE ROW LEVEL SECURITY;

CREATE POLICY kelas_batal_baca ON public.kelas_batal FOR SELECT TO authenticated USING ((( SELECT public.me() AS me) IS NOT NULL));

CREATE POLICY kelas_batal_tulis ON public.kelas_batal TO authenticated USING (public.jurnal_tulis(kelas_id)) WITH CHECK (public.jurnal_tulis(kelas_id));

ALTER TABLE public.kelas_dosen ENABLE ROW LEVEL SECURITY;

CREATE POLICY kelas_dosen_atur ON public.kelas_dosen TO authenticated USING (public.pengatur_kelas()) WITH CHECK (public.pengatur_kelas());

CREATE POLICY kelas_dosen_baca ON public.kelas_dosen FOR SELECT TO authenticated USING ((( SELECT public.me() AS me) IS NOT NULL));

ALTER TABLE public.kelas_kuliah ENABLE ROW LEVEL SECURITY;

CREATE POLICY kelas_kuliah_atur ON public.kelas_kuliah TO authenticated USING (public.pengatur_kelas()) WITH CHECK (public.pengatur_kelas());

CREATE POLICY kelas_kuliah_baca ON public.kelas_kuliah FOR SELECT TO authenticated USING ((( SELECT public.me() AS me) IS NOT NULL));

ALTER TABLE public.kelas_pertemuan ENABLE ROW LEVEL SECURITY;

CREATE POLICY kelas_pertemuan_baca ON public.kelas_pertemuan FOR SELECT TO authenticated USING ((( SELECT public.me() AS me) IS NOT NULL));

CREATE POLICY kelas_pertemuan_tulis ON public.kelas_pertemuan TO authenticated USING (public.jurnal_tulis(kelas_id)) WITH CHECK (public.jurnal_tulis(kelas_id));

CREATE POLICY km_admin ON public.karya_mahasiswa TO authenticated USING (( SELECT public.is_admin() AS is_admin)) WITH CHECK (( SELECT public.is_admin() AS is_admin));

CREATE POLICY km_baca ON public.karya_mahasiswa FOR SELECT TO authenticated USING ((( SELECT public.me() AS me) IS NOT NULL));

CREATE POLICY km_hapus ON public.karya_mahasiswa FOR DELETE TO authenticated USING ((EXISTS ( SELECT 1
   FROM public.karya k
  WHERE ((k.id = karya_mahasiswa.karya_id) AND (k.status <> 'terverifikasi'::text) AND ((k.dilaporkan_oleh = ( SELECT public.me() AS me)) OR public.penulis_karya(k.id))))));

CREATE POLICY km_tambah ON public.karya_mahasiswa FOR INSERT TO authenticated WITH CHECK ((EXISTS ( SELECT 1
   FROM public.karya k
  WHERE ((k.id = karya_mahasiswa.karya_id) AND (k.status <> 'terverifikasi'::text) AND ((k.dilaporkan_oleh = ( SELECT public.me() AS me)) OR public.penulis_karya(k.id))))));

CREATE POLICY kmi_admin ON public.karya_mitra TO authenticated USING (( SELECT public.is_admin() AS is_admin)) WITH CHECK (( SELECT public.is_admin() AS is_admin));

CREATE POLICY kmi_baca ON public.karya_mitra FOR SELECT TO authenticated USING ((( SELECT public.me() AS me) IS NOT NULL));

CREATE POLICY kmi_hapus ON public.karya_mitra FOR DELETE TO authenticated USING ((EXISTS ( SELECT 1
   FROM public.karya k
  WHERE ((k.id = karya_mitra.karya_id) AND (k.status <> 'terverifikasi'::text) AND ((k.dilaporkan_oleh = ( SELECT public.me() AS me)) OR public.penulis_karya(k.id))))));

CREATE POLICY kmi_tambah ON public.karya_mitra FOR INSERT TO authenticated WITH CHECK ((EXISTS ( SELECT 1
   FROM public.karya k
  WHERE ((k.id = karya_mitra.karya_id) AND (k.status <> 'terverifikasi'::text) AND ((k.dilaporkan_oleh = ( SELECT public.me() AS me)) OR public.penulis_karya(k.id))))));

ALTER TABLE public.koordinator ENABLE ROW LEVEL SECURITY;

CREATE POLICY koordinator_admin ON public.koordinator TO authenticated USING (( SELECT public.is_admin() AS is_admin)) WITH CHECK (( SELECT public.is_admin() AS is_admin));

CREATE POLICY koordinator_baca ON public.koordinator FOR SELECT TO authenticated USING ((( SELECT public.me() AS me) IS NOT NULL));

CREATE POLICY kp_admin ON public.karya_penulis TO authenticated USING (( SELECT public.is_admin() AS is_admin)) WITH CHECK (( SELECT public.is_admin() AS is_admin));

CREATE POLICY kp_baca ON public.karya_penulis FOR SELECT TO authenticated USING ((( SELECT public.me() AS me) IS NOT NULL));

ALTER TABLE public.kp_bimbingan ENABLE ROW LEVEL SECURITY;

CREATE POLICY kp_bimbingan_baca ON public.kp_bimbingan FOR SELECT TO authenticated USING ((( SELECT public.boleh_pengajuan('kp'::text) AS boleh_pengajuan) OR public.kp_bimbingan_boleh(pengajuan_id)));

ALTER TABLE public.kp_dispensasi ENABLE ROW LEVEL SECURITY;

CREATE POLICY kp_dispensasi_baca ON public.kp_dispensasi FOR SELECT TO authenticated USING ((( SELECT public.boleh_pengajuan('kp'::text) AS boleh_pengajuan) OR public.kp_bimbingan_boleh(pengajuan_id)));

CREATE POLICY kp_hapus ON public.karya_penulis FOR DELETE TO authenticated USING (((dosen_id = ( SELECT public.me() AS me)) OR (EXISTS ( SELECT 1
   FROM public.karya k
  WHERE ((k.id = karya_penulis.karya_id) AND (k.status <> 'terverifikasi'::text) AND (k.dilaporkan_oleh = ( SELECT public.me() AS me)))))));

ALTER TABLE public.kp_instansi_keputusan ENABLE ROW LEVEL SECURITY;

CREATE POLICY kp_instansi_keputusan_baca ON public.kp_instansi_keputusan FOR SELECT TO authenticated USING ((( SELECT public.me() AS me) IS NOT NULL));

CREATE POLICY kp_instansi_keputusan_tulis ON public.kp_instansi_keputusan TO authenticated USING (( SELECT public.boleh_pengajuan('kp'::text) AS boleh_pengajuan)) WITH CHECK (( SELECT public.boleh_pengajuan('kp'::text) AS boleh_pengajuan));

ALTER TABLE public.kp_kuota ENABLE ROW LEVEL SECURITY;

CREATE POLICY kp_kuota_baca ON public.kp_kuota FOR SELECT TO authenticated USING ((( SELECT public.me() AS me) IS NOT NULL));

ALTER TABLE public.kp_seminar ENABLE ROW LEVEL SECURITY;

CREATE POLICY kp_seminar_baca ON public.kp_seminar FOR SELECT TO authenticated USING ((( SELECT public.boleh_pengajuan('kp'::text) AS boleh_pengajuan) OR public.kp_bimbingan_boleh(pengajuan_id)));

CREATE POLICY kp_tambah ON public.karya_penulis FOR INSERT TO authenticated WITH CHECK ((((dosen_id = ( SELECT public.me() AS me)) AND (ditambahkan_sendiri = true) AND (( SELECT public.me() AS me) IS NOT NULL)) OR ((ditambahkan_sendiri = false) AND (EXISTS ( SELECT 1
   FROM public.karya k
  WHERE ((k.id = karya_penulis.karya_id) AND (k.status <> 'terverifikasi'::text) AND (k.dilaporkan_oleh = ( SELECT public.me() AS me))))))));

ALTER TABLE public.kp_tolak_instansi ENABLE ROW LEVEL SECURITY;

CREATE POLICY kp_tolak_instansi_baca ON public.kp_tolak_instansi FOR SELECT TO authenticated USING (public.kp_tolak_boleh(pengajuan_id));

ALTER TABLE public.kunjungan_publik ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.lab_alat ENABLE ROW LEVEL SECURITY;

CREATE POLICY lab_alat_baca ON public.lab_alat FOR SELECT TO authenticated USING ((( SELECT public.me() AS me) IS NOT NULL));

CREATE POLICY lab_alat_kelola ON public.lab_alat TO authenticated USING (public.lab_kelola(laboratorium_id)) WITH CHECK (public.lab_kelola(laboratorium_id));

CREATE POLICY lab_induksi_baca ON public.lab_induksi_k3 FOR SELECT TO authenticated USING (public.lab_baca_pribadi(laboratorium_id));

ALTER TABLE public.lab_induksi_k3 ENABLE ROW LEVEL SECURITY;

CREATE POLICY lab_induksi_kelola ON public.lab_induksi_k3 TO authenticated USING (public.lab_kelola(laboratorium_id)) WITH CHECK (public.lab_kelola(laboratorium_id));

ALTER TABLE public.lab_klien ENABLE ROW LEVEL SECURITY;

CREATE POLICY lab_klien_baca ON public.lab_klien FOR SELECT TO authenticated USING ((( SELECT public.me() AS me) IS NOT NULL));

CREATE POLICY lab_klien_kelola ON public.lab_klien TO authenticated USING ((( SELECT public.is_admin() AS is_admin) OR public.kepala_lab_dari(laboratorium_id))) WITH CHECK ((( SELECT public.is_admin() AS is_admin) OR public.kepala_lab_dari(laboratorium_id)));

ALTER TABLE public.lab_layanan ENABLE ROW LEVEL SECURITY;

CREATE POLICY lab_layanan_baca ON public.lab_layanan FOR SELECT TO authenticated USING ((( SELECT public.me() AS me) IS NOT NULL));

CREATE POLICY lab_layanan_kelola ON public.lab_layanan TO authenticated USING ((( SELECT public.is_admin() AS is_admin) OR public.kepala_lab_dari(laboratorium_id))) WITH CHECK ((( SELECT public.is_admin() AS is_admin) OR public.kepala_lab_dari(laboratorium_id)));

ALTER TABLE public.lab_perawatan ENABLE ROW LEVEL SECURITY;

CREATE POLICY lab_perawatan_baca ON public.lab_perawatan FOR SELECT TO authenticated USING ((( SELECT public.me() AS me) IS NOT NULL));

CREATE POLICY lab_perawatan_kelola ON public.lab_perawatan TO authenticated USING (public.lab_kelola(public.lab_dari_alat(alat_id))) WITH CHECK (public.lab_kelola(public.lab_dari_alat(alat_id)));

ALTER TABLE public.lab_permintaan ENABLE ROW LEVEL SECURITY;

CREATE POLICY lab_permintaan_baca ON public.lab_permintaan FOR SELECT TO authenticated USING ((( SELECT public.is_admin() AS is_admin) OR ( SELECT public.koordinator_aktif('kaprodi'::text) AS koordinator_aktif) OR public.kepala_lab_dari(laboratorium_id)));

CREATE POLICY lab_permintaan_ubah ON public.lab_permintaan FOR UPDATE TO authenticated USING ((( SELECT public.admin_dosen() AS admin_dosen) OR public.kepala_lab_dari(laboratorium_id))) WITH CHECK ((( SELECT public.admin_dosen() AS admin_dosen) OR public.kepala_lab_dari(laboratorium_id)));

ALTER TABLE public.lab_pinjam ENABLE ROW LEVEL SECURITY;

CREATE POLICY lab_pinjam_baca ON public.lab_pinjam FOR SELECT TO authenticated USING (public.lab_baca_pribadi(public.lab_dari_alat(alat_id)));

CREATE POLICY lab_pinjam_kelola ON public.lab_pinjam TO authenticated USING (public.lab_kelola(public.lab_dari_alat(alat_id))) WITH CHECK (public.lab_kelola(public.lab_dari_alat(alat_id)));

ALTER TABLE public.lab_sertifikat ENABLE ROW LEVEL SECURITY;

CREATE POLICY lab_sertifikat_baca ON public.lab_sertifikat FOR SELECT TO authenticated USING ((( SELECT public.me() AS me) IS NOT NULL));

CREATE POLICY lab_sertifikat_kelola ON public.lab_sertifikat TO authenticated USING ((( SELECT public.is_admin() AS is_admin) OR public.kepala_lab_dari(laboratorium_id))) WITH CHECK ((( SELECT public.is_admin() AS is_admin) OR public.kepala_lab_dari(laboratorium_id)));

ALTER TABLE public.laboratorium ENABLE ROW LEVEL SECURITY;

CREATE POLICY laboratorium_admin ON public.laboratorium TO authenticated USING (( SELECT public.is_admin() AS is_admin)) WITH CHECK (( SELECT public.is_admin() AS is_admin));

CREATE POLICY laboratorium_baca ON public.laboratorium FOR SELECT TO authenticated USING ((( SELECT public.me() AS me) IS NOT NULL));

CREATE POLICY laboratorium_kepala ON public.laboratorium FOR UPDATE TO authenticated USING (public.kepala_lab_dari(id)) WITH CHECK (public.kepala_lab_dari(id));

ALTER TABLE public.laporan_semester ENABLE ROW LEVEL SECURITY;

CREATE POLICY laporan_semester_baca ON public.laporan_semester FOR SELECT TO authenticated USING ((public.lihat_semua_hibah() OR public.boleh_mutu() OR ( SELECT public.koordinator_aktif('kaprodi'::text) AS koordinator_aktif)));

ALTER TABLE public.layanan_kunci ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.layanan_nilai ENABLE ROW LEVEL SECURITY;

CREATE POLICY layanan_nilai_baca ON public.layanan_nilai FOR SELECT TO authenticated USING ((( SELECT public.is_admin() AS is_admin) OR ( SELECT public.koordinator_aktif('kaprodi'::text) AS koordinator_aktif) OR ( SELECT public.koordinator_aktif('gkm'::text) AS koordinator_aktif)));

ALTER TABLE public.led_narasi ENABLE ROW LEVEL SECURITY;

CREATE POLICY led_narasi_baca ON public.led_narasi FOR SELECT TO authenticated USING ((( SELECT public.me() AS me) IS NOT NULL));

CREATE POLICY led_narasi_gkm ON public.led_narasi TO authenticated USING (public.boleh_mutu()) WITH CHECK (public.boleh_mutu());

CREATE POLICY led_narasi_tulis ON public.led_narasi TO authenticated USING (public.boleh_narasi()) WITH CHECK (public.boleh_narasi());

ALTER TABLE public.led_penugasan ENABLE ROW LEVEL SECURITY;

CREATE POLICY led_penugasan_admin ON public.led_penugasan TO authenticated USING (( SELECT public.is_admin() AS is_admin)) WITH CHECK (( SELECT public.is_admin() AS is_admin));

CREATE POLICY led_penugasan_baca ON public.led_penugasan FOR SELECT TO authenticated USING ((( SELECT public.me() AS me) IS NOT NULL));

CREATE POLICY led_penugasan_gkm ON public.led_penugasan TO authenticated USING (public.boleh_mutu()) WITH CHECK (public.boleh_mutu());

ALTER TABLE public.led_tim ENABLE ROW LEVEL SECURITY;

CREATE POLICY led_tim_admin ON public.led_tim TO authenticated USING (( SELECT public.is_admin() AS is_admin)) WITH CHECK (( SELECT public.is_admin() AS is_admin));

CREATE POLICY led_tim_baca ON public.led_tim FOR SELECT TO authenticated USING ((( SELECT public.me() AS me) IS NOT NULL));

CREATE POLICY led_tim_gkm ON public.led_tim TO authenticated USING (public.boleh_mutu()) WITH CHECK (public.boleh_mutu());

ALTER TABLE public.lkps_bimbingan_utama ENABLE ROW LEVEL SECURITY;

CREATE POLICY lkps_bimbingan_utama_admin ON public.lkps_bimbingan_utama TO authenticated USING (( SELECT public.is_admin() AS is_admin)) WITH CHECK (( SELECT public.is_admin() AS is_admin));

ALTER TABLE public.lkps_bkd ENABLE ROW LEVEL SECURITY;

CREATE POLICY lkps_bkd_admin ON public.lkps_bkd TO authenticated USING (( SELECT public.is_admin() AS is_admin)) WITH CHECK (( SELECT public.is_admin() AS is_admin));

CREATE POLICY lkps_bkd_ajukan ON public.lkps_bkd FOR INSERT TO authenticated WITH CHECK (((nidn = public.nidn_saya()) AND public.saya_dtps() AND (status = 'dtps'::text) AND (verifikasi = 'diajukan'::text) AND (catatan IS NULL) AND (dilaporkan_oleh = ( SELECT public.me() AS me))));

CREATE POLICY lkps_bkd_baca ON public.lkps_bkd FOR SELECT TO authenticated USING ((nidn = public.nidn_saya()));

CREATE POLICY lkps_bkd_hapus ON public.lkps_bkd FOR DELETE TO authenticated USING (((verifikasi <> 'terverifikasi'::text) AND (nidn = public.nidn_saya())));

CREATE POLICY lkps_bkd_ubah ON public.lkps_bkd FOR UPDATE TO authenticated USING (((verifikasi <> 'terverifikasi'::text) AND (nidn = public.nidn_saya()))) WITH CHECK (((nidn = public.nidn_saya()) AND (status = 'dtps'::text) AND (verifikasi = 'diajukan'::text) AND (catatan IS NULL)));

ALTER TABLE public.lkps_bukti ENABLE ROW LEVEL SECURITY;

CREATE POLICY lkps_bukti_admin ON public.lkps_bukti TO authenticated USING (( SELECT public.is_admin() AS is_admin)) WITH CHECK (( SELECT public.is_admin() AS is_admin));

CREATE POLICY lkps_bukti_ami_baca ON public.lkps_bukti FOR SELECT TO authenticated USING (((tabel = 'ami_temuan'::text) AND (( SELECT public.me() AS me) IS NOT NULL)));

CREATE POLICY lkps_bukti_koordinator ON public.lkps_bukti TO authenticated USING (public.boleh_tabel(tabel)) WITH CHECK (public.boleh_tabel(tabel));

CREATE POLICY lkps_bukti_prestasi_baca ON public.lkps_bukti FOR SELECT TO authenticated USING (((tabel = 'lkps_prestasi_mahasiswa'::text) AND public.prestasi_milik(baris_id)));

CREATE POLICY lkps_bukti_prestasi_hapus ON public.lkps_bukti FOR DELETE TO authenticated USING (((tabel = 'lkps_prestasi_mahasiswa'::text) AND public.prestasi_milik(baris_id) AND public.prestasi_belum_verifikasi(baris_id) AND (lower(oleh) = ( SELECT public.email_saya() AS email_saya))));

CREATE POLICY lkps_bukti_prestasi_tambah ON public.lkps_bukti FOR INSERT TO authenticated WITH CHECK (((tabel = 'lkps_prestasi_mahasiswa'::text) AND (dokumen_id IS NULL) AND public.prestasi_milik(baris_id) AND (lower(oleh) = ( SELECT public.email_saya() AS email_saya))));

ALTER TABLE public.lkps_dokumen_k3l ENABLE ROW LEVEL SECURITY;

CREATE POLICY lkps_dokumen_k3l_admin ON public.lkps_dokumen_k3l TO authenticated USING (( SELECT public.is_admin() AS is_admin)) WITH CHECK (( SELECT public.is_admin() AS is_admin));

ALTER TABLE public.lkps_fasilitas_k3l ENABLE ROW LEVEL SECURITY;

CREATE POLICY lkps_fasilitas_k3l_admin ON public.lkps_fasilitas_k3l TO authenticated USING (( SELECT public.is_admin() AS is_admin)) WITH CHECK (( SELECT public.is_admin() AS is_admin));

ALTER TABLE public.lkps_kepuasan_pengguna ENABLE ROW LEVEL SECURITY;

CREATE POLICY lkps_kepuasan_pengguna_admin ON public.lkps_kepuasan_pengguna TO authenticated USING (( SELECT public.is_admin() AS is_admin)) WITH CHECK (( SELECT public.is_admin() AS is_admin));

CREATE POLICY lkps_kepuasan_pengguna_gkm ON public.lkps_kepuasan_pengguna TO authenticated USING (public.boleh_mutu()) WITH CHECK (public.boleh_mutu());

ALTER TABLE public.lkps_kerjasama ENABLE ROW LEVEL SECURITY;

CREATE POLICY lkps_kerjasama_admin ON public.lkps_kerjasama TO authenticated USING (( SELECT public.is_admin() AS is_admin)) WITH CHECK (( SELECT public.is_admin() AS is_admin));

CREATE POLICY lkps_kerjasama_baca ON public.lkps_kerjasama FOR SELECT TO authenticated USING ((( SELECT public.me() AS me) IS NOT NULL));

ALTER TABLE public.lkps_keuangan ENABLE ROW LEVEL SECURITY;

CREATE POLICY lkps_keuangan_admin ON public.lkps_keuangan TO authenticated USING (( SELECT public.is_admin() AS is_admin)) WITH CHECK (( SELECT public.is_admin() AS is_admin));

ALTER TABLE public.lkps_kohort_lulusan ENABLE ROW LEVEL SECURITY;

CREATE POLICY lkps_kohort_lulusan_admin ON public.lkps_kohort_lulusan TO authenticated USING (( SELECT public.is_admin() AS is_admin)) WITH CHECK (( SELECT public.is_admin() AS is_admin));

ALTER TABLE public.lkps_luaran_mahasiswa ENABLE ROW LEVEL SECURITY;

CREATE POLICY lkps_luaran_mahasiswa_admin ON public.lkps_luaran_mahasiswa TO authenticated USING (( SELECT public.is_admin() AS is_admin)) WITH CHECK (( SELECT public.is_admin() AS is_admin));

CREATE POLICY lkps_luaran_mahasiswa_koordinator ON public.lkps_luaran_mahasiswa TO authenticated USING (( SELECT public.boleh_tabel('lkps_luaran_mahasiswa'::text) AS boleh_tabel)) WITH CHECK (( SELECT public.boleh_tabel('lkps_luaran_mahasiswa'::text) AS boleh_tabel));

ALTER TABLE public.lkps_mahasiswa_angkatan ENABLE ROW LEVEL SECURITY;

CREATE POLICY lkps_mahasiswa_angkatan_admin ON public.lkps_mahasiswa_angkatan TO authenticated USING (( SELECT public.is_admin() AS is_admin)) WITH CHECK (( SELECT public.is_admin() AS is_admin));

ALTER TABLE public.lkps_mahasiswa_ta ENABLE ROW LEVEL SECURITY;

CREATE POLICY lkps_mahasiswa_ta_admin ON public.lkps_mahasiswa_ta TO authenticated USING (( SELECT public.is_admin() AS is_admin)) WITH CHECK (( SELECT public.is_admin() AS is_admin));

ALTER TABLE public.lkps_penggunaan_dana ENABLE ROW LEVEL SECURITY;

CREATE POLICY lkps_penggunaan_dana_admin ON public.lkps_penggunaan_dana TO authenticated USING (( SELECT public.is_admin() AS is_admin)) WITH CHECK (( SELECT public.is_admin() AS is_admin));

ALTER TABLE public.lkps_peta_jalan ENABLE ROW LEVEL SECURITY;

CREATE POLICY lkps_peta_jalan_admin ON public.lkps_peta_jalan TO authenticated USING (( SELECT public.is_admin() AS is_admin)) WITH CHECK (( SELECT public.is_admin() AS is_admin));

CREATE POLICY lkps_peta_jalan_baca ON public.lkps_peta_jalan FOR SELECT TO authenticated USING ((( SELECT public.me() AS me) IS NOT NULL));

ALTER TABLE public.lkps_prasarana ENABLE ROW LEVEL SECURITY;

CREATE POLICY lkps_prasarana_admin ON public.lkps_prasarana TO authenticated USING (( SELECT public.is_admin() AS is_admin)) WITH CHECK (( SELECT public.is_admin() AS is_admin));

CREATE POLICY lkps_prestasi_ajukan ON public.lkps_prestasi_mahasiswa FOR INSERT TO authenticated WITH CHECK (((dilaporkan_oleh = ( SELECT public.me() AS me)) AND (status = 'diajukan'::text) AND (catatan IS NULL) AND (public.nidn_saya() = ANY (pembimbing))));

CREATE POLICY lkps_prestasi_baca ON public.lkps_prestasi_mahasiswa FOR SELECT TO authenticated USING (((dilaporkan_oleh = ( SELECT public.me() AS me)) OR (public.nidn_saya() = ANY (pembimbing))));

CREATE POLICY lkps_prestasi_hapus ON public.lkps_prestasi_mahasiswa FOR DELETE TO authenticated USING (((status <> 'terverifikasi'::text) AND (dilaporkan_oleh = ( SELECT public.me() AS me))));

ALTER TABLE public.lkps_prestasi_mahasiswa ENABLE ROW LEVEL SECURITY;

CREATE POLICY lkps_prestasi_mahasiswa_admin ON public.lkps_prestasi_mahasiswa TO authenticated USING (( SELECT public.is_admin() AS is_admin)) WITH CHECK (( SELECT public.is_admin() AS is_admin));

CREATE POLICY lkps_prestasi_mahasiswa_koordinator ON public.lkps_prestasi_mahasiswa TO authenticated USING (( SELECT public.boleh_tabel('lkps_prestasi_mahasiswa'::text) AS boleh_tabel)) WITH CHECK (( SELECT public.boleh_tabel('lkps_prestasi_mahasiswa'::text) AS boleh_tabel));

CREATE POLICY lkps_prestasi_ubah ON public.lkps_prestasi_mahasiswa FOR UPDATE TO authenticated USING (((status <> 'terverifikasi'::text) AND (dilaporkan_oleh = ( SELECT public.me() AS me)))) WITH CHECK (((status = 'diajukan'::text) AND (catatan IS NULL) AND (dilaporkan_oleh = ( SELECT public.me() AS me)) AND (public.nidn_saya() = ANY (pembimbing))));

ALTER TABLE public.lkps_prodi_upps ENABLE ROW LEVEL SECURITY;

CREATE POLICY lkps_prodi_upps_admin ON public.lkps_prodi_upps TO authenticated USING (( SELECT public.is_admin() AS is_admin)) WITH CHECK (( SELECT public.is_admin() AS is_admin));

ALTER TABLE public.lkps_publikasi_mahasiswa ENABLE ROW LEVEL SECURITY;

CREATE POLICY lkps_publikasi_mahasiswa_admin ON public.lkps_publikasi_mahasiswa TO authenticated USING (( SELECT public.is_admin() AS is_admin)) WITH CHECK (( SELECT public.is_admin() AS is_admin));

CREATE POLICY lkps_publikasi_mahasiswa_koordinator ON public.lkps_publikasi_mahasiswa TO authenticated USING (( SELECT public.boleh_tabel('lkps_publikasi_mahasiswa'::text) AS boleh_tabel)) WITH CHECK (( SELECT public.boleh_tabel('lkps_publikasi_mahasiswa'::text) AS boleh_tabel));

ALTER TABLE public.lkps_sarana_standar ENABLE ROW LEVEL SECURITY;

CREATE POLICY lkps_sarana_standar_admin ON public.lkps_sarana_standar TO authenticated USING (( SELECT public.is_admin() AS is_admin)) WITH CHECK (( SELECT public.is_admin() AS is_admin));

ALTER TABLE public.lkps_spmi_ppepp ENABLE ROW LEVEL SECURITY;

CREATE POLICY lkps_spmi_ppepp_admin ON public.lkps_spmi_ppepp TO authenticated USING (( SELECT public.is_admin() AS is_admin)) WITH CHECK (( SELECT public.is_admin() AS is_admin));

CREATE POLICY lkps_spmi_ppepp_gkm ON public.lkps_spmi_ppepp TO authenticated USING (public.boleh_mutu()) WITH CHECK (public.boleh_mutu());

ALTER TABLE public.lkps_target_kinerja ENABLE ROW LEVEL SECURITY;

CREATE POLICY lkps_target_kinerja_admin ON public.lkps_target_kinerja TO authenticated USING (( SELECT public.is_admin() AS is_admin)) WITH CHECK (( SELECT public.is_admin() AS is_admin));

CREATE POLICY lkps_target_kinerja_baca ON public.lkps_target_kinerja FOR SELECT TO authenticated USING ((( SELECT public.me() AS me) IS NOT NULL));

CREATE POLICY lkps_target_kinerja_gkm ON public.lkps_target_kinerja TO authenticated USING (public.boleh_mutu()) WITH CHECK (public.boleh_mutu());

ALTER TABLE public.lkps_tendik ENABLE ROW LEVEL SECURITY;

CREATE POLICY lkps_tendik_admin ON public.lkps_tendik TO authenticated USING (( SELECT public.is_admin() AS is_admin)) WITH CHECK (( SELECT public.is_admin() AS is_admin));

ALTER TABLE public.lkps_tracer_lulusan ENABLE ROW LEVEL SECURITY;

CREATE POLICY lkps_tracer_lulusan_admin ON public.lkps_tracer_lulusan TO authenticated USING (( SELECT public.is_admin() AS is_admin)) WITH CHECK (( SELECT public.is_admin() AS is_admin));

ALTER TABLE public.lkps_vmts ENABLE ROW LEVEL SECURITY;

CREATE POLICY lkps_vmts_admin ON public.lkps_vmts TO authenticated USING (( SELECT public.is_admin() AS is_admin)) WITH CHECK (( SELECT public.is_admin() AS is_admin));

ALTER TABLE public.lowongan ENABLE ROW LEVEL SECURITY;

CREATE POLICY lowongan_baca ON public.lowongan FOR SELECT TO authenticated USING ((public.lowongan_kelola() OR (status = 'tayang'::text)));

CREATE POLICY lowongan_kelola ON public.lowongan TO authenticated USING (public.lowongan_kelola()) WITH CHECK (public.lowongan_kelola());

ALTER TABLE public.mahasiswa ENABLE ROW LEVEL SECURITY;

CREATE POLICY mahasiswa_baca ON public.mahasiswa FOR SELECT TO authenticated USING ((public.boleh_perwalian_semua() OR public.wali_nim(nim)));

ALTER TABLE public.mahasiswa_semester ENABLE ROW LEVEL SECURITY;

CREATE POLICY mahasiswa_semester_baca ON public.mahasiswa_semester FOR SELECT TO authenticated USING ((public.boleh_perwalian_semua() OR public.wali_nim(nim)));

ALTER TABLE public.masukan_mahasiswa ENABLE ROW LEVEL SECURITY;

CREATE POLICY masukan_mahasiswa_kelola ON public.masukan_mahasiswa TO authenticated USING (
CASE
    WHEN (jenis = 'pengaduan'::text) THEN (( SELECT public.koordinator_aktif('kaprodi'::text) AS koordinator_aktif) OR ( SELECT public.koordinator_aktif('gkm'::text) AS koordinator_aktif))
    ELSE (( SELECT public.is_admin() AS is_admin) OR ( SELECT public.koordinator_aktif('kaprodi'::text) AS koordinator_aktif) OR ( SELECT public.koordinator_aktif('gkm'::text) AS koordinator_aktif))
END) WITH CHECK (
CASE
    WHEN (jenis = 'pengaduan'::text) THEN (( SELECT public.koordinator_aktif('kaprodi'::text) AS koordinator_aktif) OR ( SELECT public.koordinator_aktif('gkm'::text) AS koordinator_aktif))
    ELSE (( SELECT public.is_admin() AS is_admin) OR ( SELECT public.koordinator_aktif('kaprodi'::text) AS koordinator_aktif) OR ( SELECT public.koordinator_aktif('gkm'::text) AS koordinator_aktif))
END);

CREATE POLICY mhs_ajakan_baca ON public.mhs_ajakan_terkirim FOR SELECT TO authenticated USING (( SELECT public.is_admin() AS is_admin));

ALTER TABLE public.mhs_ajakan_terkirim ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.mhs_email_alt ENABLE ROW LEVEL SECURITY;

CREATE POLICY mhs_email_alt_kelola ON public.mhs_email_alt TO authenticated USING (public.boleh_email_alt()) WITH CHECK (public.boleh_email_alt());

ALTER TABLE public.mhs_email_alt_riwayat ENABLE ROW LEVEL SECURITY;

CREATE POLICY mhs_email_alt_riwayat_baca ON public.mhs_email_alt_riwayat FOR SELECT TO authenticated USING (public.boleh_email_alt());

ALTER TABLE public.mhs_kabar_antre ENABLE ROW LEVEL SECURITY;

CREATE POLICY mk_admin ON public.ref_mata_kuliah TO authenticated USING (( SELECT public.is_admin() AS is_admin)) WITH CHECK (( SELECT public.is_admin() AS is_admin));

CREATE POLICY mk_baca ON public.ref_mata_kuliah FOR SELECT TO authenticated USING ((( SELECT public.me() AS me) IS NOT NULL));

ALTER TABLE public.mk_koordinator_semester ENABLE ROW LEVEL SECURITY;

CREATE POLICY mk_koordinator_semester_baca ON public.mk_koordinator_semester FOR SELECT TO authenticated USING ((( SELECT public.me() AS me) IS NOT NULL));

ALTER TABLE public.mk_padanan_sah ENABLE ROW LEVEL SECURITY;

CREATE POLICY mk_padanan_sah_baca ON public.mk_padanan_sah FOR SELECT TO authenticated USING ((( SELECT public.me() AS me) IS NOT NULL));

ALTER TABLE public.mk_padanan_sah_log ENABLE ROW LEVEL SECURITY;

CREATE POLICY mk_padanan_sah_log_baca ON public.mk_padanan_sah_log FOR SELECT TO authenticated USING ((( SELECT public.me() AS me) IS NOT NULL));

ALTER TABLE public.mk_rps ENABLE ROW LEVEL SECURITY;

CREATE POLICY mk_rps_baca ON public.mk_rps FOR SELECT TO authenticated USING ((( SELECT public.me() AS me) IS NOT NULL));

ALTER TABLE public.mk_rps_pengesahan ENABLE ROW LEVEL SECURITY;

CREATE POLICY mk_rps_pengesahan_baca ON public.mk_rps_pengesahan FOR SELECT TO authenticated USING ((( SELECT public.me() AS me) IS NOT NULL));

ALTER TABLE public.mk_rps_review ENABLE ROW LEVEL SECURITY;

CREATE POLICY mk_rps_review_baca ON public.mk_rps_review FOR SELECT TO authenticated USING (((reviewer_id = ( SELECT public.me() AS me)) OR ( SELECT public.is_admin() AS is_admin) OR ( SELECT public.koordinator_aktif('kaprodi'::text) AS koordinator_aktif)));

ALTER TABLE public.mk_rps_riwayat ENABLE ROW LEVEL SECURITY;

CREATE POLICY mk_rps_riwayat_baca ON public.mk_rps_riwayat FOR SELECT TO authenticated USING (public.boleh_mk(kurikulum, kode_mk));

ALTER TABLE public.mk_rps_tinjauan ENABLE ROW LEVEL SECURITY;

CREATE POLICY mk_rps_tinjauan_baca ON public.mk_rps_tinjauan FOR SELECT TO authenticated USING ((( SELECT public.me() AS me) IS NOT NULL));

ALTER TABLE public.mk_rps_tinjauan_log ENABLE ROW LEVEL SECURITY;

CREATE POLICY mk_rps_tinjauan_log_baca ON public.mk_rps_tinjauan_log FOR SELECT TO authenticated USING ((( SELECT public.me() AS me) IS NOT NULL));

CREATE POLICY mk_rps_tinjauan_tambah ON public.mk_rps_tinjauan FOR INSERT TO authenticated WITH CHECK ((public.tinjauan_boleh(kurikulum, kode_mk, tahun_akademik, semester) AND (status = 'draf'::text)));

CREATE POLICY mk_rps_tinjauan_ubah ON public.mk_rps_tinjauan FOR UPDATE TO authenticated USING ((public.tinjauan_boleh(kurikulum, kode_mk, tahun_akademik, semester) AND (status = ANY (ARRAY['draf'::text, 'dikembalikan'::text])))) WITH CHECK ((public.tinjauan_boleh(kurikulum, kode_mk, tahun_akademik, semester) AND (status = 'draf'::text)));

ALTER TABLE public.mk_rps_ttd ENABLE ROW LEVEL SECURITY;

CREATE POLICY mk_rps_ttd_baca ON public.mk_rps_ttd FOR SELECT TO authenticated USING ((( SELECT public.me() AS me) IS NOT NULL));

CREATE POLICY mk_rps_tulis ON public.mk_rps TO authenticated USING ((public.boleh_susun_mk(kurikulum, kode_mk) AND (status <> 'diajukan'::text))) WITH CHECK ((public.boleh_susun_mk(kurikulum, kode_mk) AND (status = 'draf'::text)));

ALTER TABLE public.mk_silabus ENABLE ROW LEVEL SECURITY;

CREATE POLICY mk_silabus_baca ON public.mk_silabus FOR SELECT TO authenticated USING ((( SELECT public.me() AS me) IS NOT NULL));

ALTER TABLE public.mk_silabus_log ENABLE ROW LEVEL SECURITY;

CREATE POLICY mk_silabus_log_baca ON public.mk_silabus_log FOR SELECT TO authenticated USING ((( SELECT public.me() AS me) IS NOT NULL));

ALTER TABLE public.mk_struktur ENABLE ROW LEVEL SECURITY;

CREATE POLICY mk_struktur_baca ON public.mk_struktur FOR SELECT TO authenticated USING ((( SELECT public.me() AS me) IS NOT NULL));

ALTER TABLE public.mk_struktur_riwayat ENABLE ROW LEVEL SECURITY;

CREATE POLICY mk_struktur_riwayat_baca ON public.mk_struktur_riwayat FOR SELECT TO authenticated USING (public.boleh_mk(kurikulum, kode_mk));

CREATE POLICY mk_struktur_tulis ON public.mk_struktur TO authenticated USING (public.boleh_susun_mk(kurikulum, kode_mk)) WITH CHECK (public.boleh_susun_mk(kurikulum, kode_mk));

ALTER TABLE public.pemakaian_halaman ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.pemakaian_harian ENABLE ROW LEVEL SECURITY;

CREATE POLICY pemakaian_harian_baca ON public.pemakaian_harian FOR SELECT TO authenticated USING (( SELECT public.is_admin() AS is_admin));

ALTER TABLE public.pemangku ENABLE ROW LEVEL SECURITY;

CREATE POLICY pemangku_baca ON public.pemangku FOR SELECT TO authenticated USING (public.pemangku_baca());

CREATE POLICY pemangku_kelola ON public.pemangku TO authenticated USING (public.pemangku_kelola()) WITH CHECK (public.pemangku_kelola());

ALTER TABLE public.pemangku_masukan ENABLE ROW LEVEL SECURITY;

CREATE POLICY pemangku_masukan_baca ON public.pemangku_masukan FOR SELECT TO authenticated USING ((public.pemangku_baca() OR ((( SELECT public.me() AS me) IS NOT NULL) AND (pj_dosen_id = ( SELECT public.me() AS me)))));

CREATE POLICY pemangku_masukan_kelola ON public.pemangku_masukan TO authenticated USING (public.pemangku_kelola()) WITH CHECK (public.pemangku_kelola());

CREATE POLICY pengajuan_baca ON public.pengajuan_mahasiswa FOR SELECT TO authenticated USING ((( SELECT public.is_admin() AS is_admin) OR (jenis = ANY (( SELECT public.jenis_pengajuan_saya() AS jenis_pengajuan_saya)::text[])) OR ((pembimbing_id = ( SELECT public.me() AS me)) AND (status <> 'draf'::text)) OR ((jenis = 'kp'::text) AND (tahap = 'selesai'::text) AND (status = 'disetujui'::text) AND ( SELECT public.asesor_aktif() AS asesor_aktif))));

ALTER TABLE public.pengajuan_berkas ENABLE ROW LEVEL SECURITY;

CREATE POLICY pengajuan_berkas_baca ON public.pengajuan_berkas FOR SELECT TO authenticated USING (((EXISTS ( SELECT 1
   FROM public.pengajuan_mahasiswa p
  WHERE (p.id = pengajuan_berkas.pengajuan_id))) AND ((NOT ( SELECT public.asesor_aktif() AS asesor_aktif)) OR (jenis = ANY (ARRAY['laporan_kp'::text, 'surat_selesai'::text])))));

CREATE POLICY pengajuan_berkas_fpi_baca ON public.pengajuan_berkas FOR SELECT TO authenticated USING (((jenis = 'yud_artikel'::text) AND ( SELECT public.yud_fpi_boleh_baca(pengajuan_berkas.pengajuan_id) AS yud_fpi_boleh_baca)));

ALTER TABLE public.pengajuan_mahasiswa ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.pengajuan_riwayat ENABLE ROW LEVEL SECURITY;

CREATE POLICY pengajuan_riwayat_baca ON public.pengajuan_riwayat FOR SELECT TO authenticated USING (((EXISTS ( SELECT 1
   FROM public.pengajuan_mahasiswa p
  WHERE (p.id = pengajuan_riwayat.pengajuan_id))) AND (NOT ( SELECT public.asesor_aktif() AS asesor_aktif))));

ALTER TABLE public.pengajuan_token_lain ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.pengaturan ENABLE ROW LEVEL SECURITY;

CREATE POLICY pengaturan_admin ON public.pengaturan TO authenticated USING (( SELECT public.is_admin() AS is_admin)) WITH CHECK (( SELECT public.is_admin() AS is_admin));

CREATE POLICY pengaturan_baca ON public.pengaturan FOR SELECT TO authenticated USING ((( SELECT public.me() AS me) IS NOT NULL));

CREATE POLICY pengaturan_gkm ON public.pengaturan TO authenticated USING (public.boleh_mutu()) WITH CHECK (public.boleh_mutu());

ALTER TABLE public.pengelola_prodi ENABLE ROW LEVEL SECURITY;

CREATE POLICY pengelola_prodi_admin ON public.pengelola_prodi TO authenticated USING (( SELECT public.is_admin() AS is_admin)) WITH CHECK (( SELECT public.is_admin() AS is_admin));

CREATE POLICY pengelola_prodi_baca ON public.pengelola_prodi FOR SELECT TO authenticated USING ((( SELECT public.me() AS me) IS NOT NULL));

ALTER TABLE public.pengumuman_mahasiswa ENABLE ROW LEVEL SECURITY;

CREATE POLICY pengumuman_mahasiswa_admin ON public.pengumuman_mahasiswa TO authenticated USING (( SELECT public.is_admin() AS is_admin)) WITH CHECK (( SELECT public.is_admin() AS is_admin));

CREATE POLICY pengumuman_mahasiswa_baca ON public.pengumuman_mahasiswa FOR SELECT TO authenticated USING ((( SELECT public.me() AS me) IS NOT NULL));

ALTER TABLE public.peringatan_keamanan ENABLE ROW LEVEL SECURITY;

CREATE POLICY peringatan_keamanan_admin ON public.peringatan_keamanan FOR SELECT TO authenticated USING (( SELECT public.is_admin() AS is_admin));

ALTER TABLE public.perwalian_catatan ENABLE ROW LEVEL SECURITY;

CREATE POLICY perwalian_catatan_baca ON public.perwalian_catatan FOR SELECT TO authenticated USING ((public.boleh_perwalian_semua() OR public.wali_nim(nim) OR (dosen_id = ( SELECT public.me() AS me))));

CREATE POLICY perwalian_catatan_hapus ON public.perwalian_catatan FOR DELETE TO authenticated USING ((dosen_id = ( SELECT public.me() AS me)));

CREATE POLICY perwalian_catatan_tambah ON public.perwalian_catatan FOR INSERT TO authenticated WITH CHECK (((dosen_id = ( SELECT public.me() AS me)) AND (EXISTS ( SELECT 1
   FROM public.mahasiswa_semester s
  WHERE ((s.nim = perwalian_catatan.nim) AND (s.ts = perwalian_catatan.ts) AND (s.semester = perwalian_catatan.semester) AND (s.wali_id = ( SELECT public.me() AS me)))))));

CREATE POLICY perwalian_catatan_ubah ON public.perwalian_catatan FOR UPDATE TO authenticated USING ((dosen_id = ( SELECT public.me() AS me))) WITH CHECK ((dosen_id = ( SELECT public.me() AS me)));

ALTER TABLE public.pintasan_saya ENABLE ROW LEVEL SECURITY;

CREATE POLICY pintasan_saya_milik ON public.pintasan_saya TO authenticated USING ((dosen_id = ( SELECT public.me() AS me))) WITH CHECK ((dosen_id = ( SELECT public.me() AS me)));

CREATE POLICY portofolio_baca ON public.portofolio_berkas FOR SELECT TO authenticated USING (public.boleh_portofolio_baca(tahun_akademik, semester, kurikulum, kode_mk));

ALTER TABLE public.portofolio_berkas ENABLE ROW LEVEL SECURITY;

CREATE POLICY portofolio_buang ON public.portofolio_berkas FOR DELETE TO authenticated USING (public.boleh_portofolio_tulis(tahun_akademik, semester, kurikulum, kode_mk, kelas));

CREATE POLICY portofolio_tambah ON public.portofolio_berkas FOR INSERT TO authenticated WITH CHECK (public.boleh_portofolio_tulis(tahun_akademik, semester, kurikulum, kode_mk, kelas));

ALTER TABLE public.potret_skor ENABLE ROW LEVEL SECURITY;

CREATE POLICY potret_skor_admin ON public.potret_skor TO authenticated USING (( SELECT public.is_admin() AS is_admin)) WITH CHECK (( SELECT public.is_admin() AS is_admin));

CREATE POLICY potret_skor_baca ON public.potret_skor FOR SELECT TO authenticated USING ((( SELECT public.me() AS me) IS NOT NULL));

CREATE POLICY potret_skor_gkm ON public.potret_skor TO authenticated USING (public.boleh_mutu()) WITH CHECK (public.boleh_mutu());

ALTER TABLE public.profil_prodi ENABLE ROW LEVEL SECURITY;

CREATE POLICY profil_prodi_admin ON public.profil_prodi TO authenticated USING (( SELECT public.is_admin() AS is_admin)) WITH CHECK (( SELECT public.is_admin() AS is_admin));

CREATE POLICY profil_prodi_baca ON public.profil_prodi FOR SELECT TO authenticated USING ((( SELECT public.me() AS me) IS NOT NULL));

ALTER TABLE public.rapat ENABLE ROW LEVEL SECURITY;

CREATE POLICY rapat_baca ON public.rapat FOR SELECT TO authenticated USING (((dibuat_oleh = ( SELECT public.me() AS me)) OR public.rapat_baca(id)));

CREATE POLICY rapat_hapus ON public.rapat FOR DELETE TO authenticated USING (public.rapat_editor(id));

ALTER TABLE public.rapat_peserta ENABLE ROW LEVEL SECURITY;

CREATE POLICY rapat_peserta_baca ON public.rapat_peserta FOR SELECT TO authenticated USING (((dosen_id = ( SELECT public.me() AS me)) OR public.rapat_isi_boleh(rapat_id)));

CREATE POLICY rapat_peserta_ubah ON public.rapat_peserta TO authenticated USING (public.rapat_editor(rapat_id)) WITH CHECK (public.rapat_editor(rapat_id));

CREATE POLICY rapat_tambah ON public.rapat FOR INSERT TO authenticated WITH CHECK ((public.boleh_hibah() AND (dibuat_oleh = ( SELECT public.me() AS me))));

ALTER TABLE public.rapat_tindak ENABLE ROW LEVEL SECURITY;

CREATE POLICY rapat_tindak_baca ON public.rapat_tindak FOR SELECT TO authenticated USING (((pj_dosen_id = ( SELECT public.me() AS me)) OR public.rapat_isi_boleh(rapat_id)));

CREATE POLICY rapat_tindak_ubah ON public.rapat_tindak TO authenticated USING (public.rapat_editor(rapat_id)) WITH CHECK (public.rapat_editor(rapat_id));

CREATE POLICY rapat_ubah ON public.rapat FOR UPDATE TO authenticated USING (public.rapat_editor(id)) WITH CHECK (public.rapat_editor(id));

CREATE POLICY ref1_baca ON public.ref_kelompok_dana FOR SELECT TO authenticated USING ((( SELECT public.me() AS me) IS NOT NULL));

CREATE POLICY ref2_baca ON public.ref_skema_dana FOR SELECT TO authenticated USING ((( SELECT public.me() AS me) IS NOT NULL));

CREATE POLICY ref3_baca ON public.ref_kategori_publikasi FOR SELECT TO authenticated USING ((( SELECT public.me() AS me) IS NOT NULL));

ALTER TABLE public.ref_bidang_keahlian ENABLE ROW LEVEL SECURITY;

CREATE POLICY ref_bidang_keahlian_admin ON public.ref_bidang_keahlian TO authenticated USING (( SELECT public.is_admin() AS is_admin)) WITH CHECK (( SELECT public.is_admin() AS is_admin));

CREATE POLICY ref_bidang_keahlian_baca ON public.ref_bidang_keahlian FOR SELECT TO authenticated USING ((( SELECT public.me() AS me) IS NOT NULL));

ALTER TABLE public.ref_cpl ENABLE ROW LEVEL SECURITY;

CREATE POLICY ref_cpl_admin ON public.ref_cpl TO authenticated USING (( SELECT public.is_admin() AS is_admin)) WITH CHECK (( SELECT public.is_admin() AS is_admin));

CREATE POLICY ref_cpl_baca ON public.ref_cpl FOR SELECT TO authenticated USING ((( SELECT public.me() AS me) IS NOT NULL));

ALTER TABLE public.ref_cpl_korelasi ENABLE ROW LEVEL SECURITY;

CREATE POLICY ref_cpl_korelasi_admin ON public.ref_cpl_korelasi TO authenticated USING (( SELECT public.is_admin() AS is_admin)) WITH CHECK (( SELECT public.is_admin() AS is_admin));

CREATE POLICY ref_cpl_korelasi_baca ON public.ref_cpl_korelasi FOR SELECT TO authenticated USING ((( SELECT public.me() AS me) IS NOT NULL));

ALTER TABLE public.ref_kata_visi ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.ref_kategori_publikasi ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.ref_kelompok_dana ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.ref_mata_kuliah ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.ref_mk_cpl ENABLE ROW LEVEL SECURITY;

CREATE POLICY ref_mk_cpl_admin ON public.ref_mk_cpl TO authenticated USING (( SELECT public.is_admin() AS is_admin)) WITH CHECK (( SELECT public.is_admin() AS is_admin));

CREATE POLICY ref_mk_cpl_baca ON public.ref_mk_cpl FOR SELECT TO authenticated USING ((( SELECT public.me() AS me) IS NOT NULL));

ALTER TABLE public.ref_mk_padanan ENABLE ROW LEVEL SECURITY;

CREATE POLICY ref_mk_padanan_admin ON public.ref_mk_padanan TO authenticated USING (( SELECT public.is_admin() AS is_admin)) WITH CHECK (( SELECT public.is_admin() AS is_admin));

CREATE POLICY ref_mk_padanan_baca ON public.ref_mk_padanan FOR SELECT TO authenticated USING ((( SELECT public.me() AS me) IS NOT NULL));

ALTER TABLE public.ref_profil_lulusan ENABLE ROW LEVEL SECURITY;

CREATE POLICY ref_profil_lulusan_admin ON public.ref_profil_lulusan TO authenticated USING (( SELECT public.is_admin() AS is_admin)) WITH CHECK (( SELECT public.is_admin() AS is_admin));

CREATE POLICY ref_profil_lulusan_baca ON public.ref_profil_lulusan FOR SELECT TO authenticated USING ((( SELECT public.me() AS me) IS NOT NULL));

ALTER TABLE public.ref_skema_dana ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.ref_tema_peta_jalan ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.ref_topik_keahlian ENABLE ROW LEVEL SECURITY;

CREATE POLICY ref_topik_keahlian_admin ON public.ref_topik_keahlian TO authenticated USING (( SELECT public.is_admin() AS is_admin)) WITH CHECK (( SELECT public.is_admin() AS is_admin));

CREATE POLICY ref_topik_keahlian_baca ON public.ref_topik_keahlian FOR SELECT TO authenticated USING ((( SELECT public.me() AS me) IS NOT NULL));

ALTER TABLE public.sdm_rencana ENABLE ROW LEVEL SECURITY;

CREATE POLICY sdm_rencana_baca ON public.sdm_rencana FOR SELECT TO authenticated USING (((dosen_id = ( SELECT public.me() AS me)) OR public.sdm_kelola() OR ( SELECT public.koordinator_aktif('gkm'::text) AS koordinator_aktif) OR (EXISTS ( SELECT 1
   FROM public.dosen d
  WHERE ((d.id = ( SELECT public.me() AS me)) AND (d.peran = 'pimpinan'::text))))));

CREATE POLICY sdm_rencana_kelola ON public.sdm_rencana TO authenticated USING (public.sdm_kelola()) WITH CHECK (public.sdm_kelola());

CREATE POLICY sdm_rencana_milik ON public.sdm_rencana TO authenticated USING (((( SELECT public.me() AS me) IS NOT NULL) AND (dosen_id = ( SELECT public.me() AS me)))) WITH CHECK (((( SELECT public.me() AS me) IS NOT NULL) AND (dosen_id = ( SELECT public.me() AS me)) AND (tendik_id IS NULL)));

ALTER TABLE public.sidik_pdf ENABLE ROW LEVEL SECURITY;

CREATE POLICY sidik_pdf_baca ON public.sidik_pdf FOR SELECT TO authenticated USING (( SELECT public.is_admin() AS is_admin));

ALTER TABLE public.soal_validasi ENABLE ROW LEVEL SECURITY;

CREATE POLICY soal_validasi_baca ON public.soal_validasi FOR SELECT TO authenticated USING ((( SELECT public.me() AS me) IS NOT NULL));

ALTER TABLE public.spmi_capaian ENABLE ROW LEVEL SECURITY;

CREATE POLICY spmi_capaian_admin ON public.spmi_capaian TO authenticated USING (( SELECT public.is_admin() AS is_admin)) WITH CHECK (( SELECT public.is_admin() AS is_admin));

CREATE POLICY spmi_capaian_baca ON public.spmi_capaian FOR SELECT TO authenticated USING ((( SELECT public.me() AS me) IS NOT NULL));

CREATE POLICY spmi_capaian_gkm ON public.spmi_capaian TO authenticated USING (public.boleh_mutu()) WITH CHECK (public.boleh_mutu());

ALTER TABLE public.spmi_standar ENABLE ROW LEVEL SECURITY;

CREATE POLICY spmi_standar_admin ON public.spmi_standar TO authenticated USING (( SELECT public.is_admin() AS is_admin)) WITH CHECK (( SELECT public.is_admin() AS is_admin));

CREATE POLICY spmi_standar_baca ON public.spmi_standar FOR SELECT TO authenticated USING ((( SELECT public.me() AS me) IS NOT NULL));

CREATE POLICY spmi_standar_gkm ON public.spmi_standar TO authenticated USING (public.boleh_mutu()) WITH CHECK (public.boleh_mutu());

ALTER TABLE public.spmi_standar_revisi ENABLE ROW LEVEL SECURITY;

CREATE POLICY spmi_standar_revisi_admin ON public.spmi_standar_revisi TO authenticated USING (( SELECT public.is_admin() AS is_admin)) WITH CHECK (( SELECT public.is_admin() AS is_admin));

CREATE POLICY spmi_standar_revisi_baca ON public.spmi_standar_revisi FOR SELECT TO authenticated USING ((( SELECT public.me() AS me) IS NOT NULL));

CREATE POLICY spmi_standar_revisi_gkm ON public.spmi_standar_revisi TO authenticated USING (public.boleh_mutu()) WITH CHECK (public.boleh_mutu());

ALTER TABLE public.status_sistem ENABLE ROW LEVEL SECURITY;

CREATE POLICY status_sistem_baca ON public.status_sistem FOR SELECT TO authenticated USING ((( SELECT public.is_admin() AS is_admin) OR (EXISTS ( SELECT 1
   FROM public.dosen d
  WHERE ((d.id = ( SELECT public.me() AS me)) AND (d.peran = 'pimpinan'::text))))));

ALTER TABLE public.surat ENABLE ROW LEVEL SECURITY;

CREATE POLICY surat_baca ON public.surat FOR SELECT TO authenticated USING ((public.surat_baca_semua() OR ((status = ANY (ARRAY['disahkan'::text, 'arsip'::text, 'dibatalkan'::text])) AND (( SELECT public.me() AS me) IS NOT NULL) AND (( SELECT public.me() AS me) = ANY (dosen_ids)))));

CREATE POLICY surat_baca_sk_dosen ON public.surat FOR SELECT TO authenticated USING (((status = ANY (ARRAY['disahkan'::text, 'arsip'::text])) AND (jenis IN ( SELECT j.kode
   FROM public.surat_jenis j
  WHERE (j.urutan = 'sk'::text))) AND (EXISTS ( SELECT 1
   FROM public.dosen d
  WHERE ((d.id = ( SELECT public.me() AS me)) AND d.aktif AND (d.peran <> 'asesor'::text))))));

CREATE POLICY surat_hapus ON public.surat FOR DELETE TO authenticated USING ((public.surat_kelola() AND (status = ANY (ARRAY['draf'::text, 'dikembalikan'::text, 'arsip'::text]))));

ALTER TABLE public.surat_jejak ENABLE ROW LEVEL SECURITY;

CREATE POLICY surat_jejak_baca ON public.surat_jejak FOR SELECT TO authenticated USING (public.surat_baca_semua());

ALTER TABLE public.surat_jenis ENABLE ROW LEVEL SECURITY;

CREATE POLICY surat_jenis_baca ON public.surat_jenis FOR SELECT TO authenticated USING (true);

CREATE POLICY surat_jenis_kelola ON public.surat_jenis TO authenticated USING (( SELECT public.is_admin() AS is_admin)) WITH CHECK (( SELECT public.is_admin() AS is_admin));

ALTER TABLE public.surat_kabar ENABLE ROW LEVEL SECURITY;

CREATE POLICY surat_nomor_baca ON public.surat_nomor_urut FOR SELECT TO authenticated USING (public.surat_baca_semua());

CREATE POLICY surat_nomor_kelola ON public.surat_nomor_urut TO authenticated USING (( SELECT public.is_admin() AS is_admin)) WITH CHECK (( SELECT public.is_admin() AS is_admin));

ALTER TABLE public.surat_nomor_urut ENABLE ROW LEVEL SECURITY;

CREATE POLICY surat_tambah ON public.surat FOR INSERT TO authenticated WITH CHECK (public.surat_kelola());

CREATE POLICY surat_ubah ON public.surat FOR UPDATE TO authenticated USING (public.surat_kelola()) WITH CHECK (public.surat_kelola());

ALTER TABLE public.survei ENABLE ROW LEVEL SECURITY;

CREATE POLICY survei_admin ON public.survei TO authenticated USING (( SELECT public.is_admin() AS is_admin)) WITH CHECK (( SELECT public.is_admin() AS is_admin));

CREATE POLICY survei_gkm ON public.survei TO authenticated USING (public.boleh_mutu()) WITH CHECK (public.boleh_mutu());

ALTER TABLE public.survei_jawaban ENABLE ROW LEVEL SECURITY;

CREATE POLICY survei_jawaban_admin ON public.survei_jawaban TO authenticated USING (( SELECT public.is_admin() AS is_admin)) WITH CHECK (( SELECT public.is_admin() AS is_admin));

CREATE POLICY survei_jawaban_gkm ON public.survei_jawaban TO authenticated USING (public.boleh_mutu()) WITH CHECK (public.boleh_mutu());

ALTER TABLE public.ta_arsip ENABLE ROW LEVEL SECURITY;

CREATE POLICY ta_arsip_baca ON public.ta_arsip FOR SELECT TO authenticated USING (public.ta_arsip_boleh(nim));

ALTER TABLE public.ta_berkas ENABLE ROW LEVEL SECURITY;

CREATE POLICY ta_berkas_baca ON public.ta_berkas FOR SELECT TO authenticated USING ((( SELECT public.me() AS me) IS NOT NULL));

CREATE POLICY ta_berkas_tambah ON public.ta_berkas FOR INSERT TO authenticated WITH CHECK (( SELECT public.boleh_pengajuan('ta'::text) AS boleh_pengajuan));

CREATE POLICY ta_berkas_ubah ON public.ta_berkas FOR UPDATE TO authenticated USING (( SELECT public.boleh_pengajuan('ta'::text) AS boleh_pengajuan)) WITH CHECK (( SELECT public.boleh_pengajuan('ta'::text) AS boleh_pengajuan));

ALTER TABLE public.ta_bimbingan ENABLE ROW LEVEL SECURITY;

CREATE POLICY ta_bimbingan_baca ON public.ta_bimbingan FOR SELECT TO authenticated USING (public.ta_bimbingan_boleh(nim));

ALTER TABLE public.ta_kecuali_urutan ENABLE ROW LEVEL SECURITY;

CREATE POLICY ta_kecuali_urutan_baca ON public.ta_kecuali_urutan FOR SELECT TO authenticated USING (( SELECT public.boleh_pengajuan('ta'::text) AS boleh_pengajuan));

ALTER TABLE public.ta_kk_dekat ENABLE ROW LEVEL SECURITY;

CREATE POLICY ta_kk_dekat_baca ON public.ta_kk_dekat FOR SELECT TO authenticated USING ((( SELECT public.me() AS me) IS NOT NULL));

ALTER TABLE public.ta_kuota ENABLE ROW LEVEL SECURITY;

CREATE POLICY ta_kuota_baca ON public.ta_kuota FOR SELECT TO authenticated USING ((( SELECT public.me() AS me) IS NOT NULL));

ALTER TABLE public.ta_nilai ENABLE ROW LEVEL SECURITY;

CREATE POLICY ta_nilai_baca ON public.ta_nilai FOR SELECT TO authenticated USING ((( SELECT public.boleh_tabel('jadwal_ta'::text) AS boleh_tabel) OR (public.ta_panel_saya(jadwal_id) IS NOT NULL)));

CREATE POLICY ta_pengingat_baca ON public.ta_pengingat_terkirim FOR SELECT TO authenticated USING (( SELECT public.boleh_pengajuan('ta'::text) AS boleh_pengajuan));

ALTER TABLE public.ta_pengingat_terkirim ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.ta_rubrik ENABLE ROW LEVEL SECURITY;

CREATE POLICY ta_rubrik_baca ON public.ta_rubrik FOR SELECT TO authenticated USING ((( SELECT public.me() AS me) IS NOT NULL));

ALTER TABLE public.ta_syarat_bimbingan ENABLE ROW LEVEL SECURITY;

CREATE POLICY ta_syarat_bimbingan_baca ON public.ta_syarat_bimbingan FOR SELECT TO authenticated USING ((( SELECT public.me() AS me) IS NOT NULL));

CREATE POLICY ta_syarat_bimbingan_ubah ON public.ta_syarat_bimbingan FOR UPDATE TO authenticated USING (( SELECT public.boleh_pengajuan('ta'::text) AS boleh_pengajuan)) WITH CHECK (( SELECT public.boleh_pengajuan('ta'::text) AS boleh_pengajuan));

ALTER TABLE public.ta_ubah ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.ta_ubah_ttd ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.tanya_jawab ENABLE ROW LEVEL SECURITY;

CREATE POLICY tanya_jawab_admin ON public.tanya_jawab TO authenticated USING (( SELECT public.is_admin() AS is_admin)) WITH CHECK (( SELECT public.is_admin() AS is_admin));

CREATE POLICY tanya_jawab_baca ON public.tanya_jawab FOR SELECT TO authenticated USING ((( SELECT public.me() AS me) IS NOT NULL));

ALTER TABLE public.target_baku ENABLE ROW LEVEL SECURITY;

CREATE POLICY target_baku_admin ON public.target_baku TO authenticated USING (( SELECT public.is_admin() AS is_admin)) WITH CHECK (( SELECT public.is_admin() AS is_admin));

CREATE POLICY target_baku_baca ON public.target_baku FOR SELECT TO authenticated USING ((( SELECT public.me() AS me) IS NOT NULL));

ALTER TABLE public.target_dosen ENABLE ROW LEVEL SECURITY;

CREATE POLICY target_dosen_admin ON public.target_dosen TO authenticated USING (( SELECT public.is_admin() AS is_admin)) WITH CHECK (( SELECT public.is_admin() AS is_admin));

CREATE POLICY target_dosen_baca ON public.target_dosen FOR SELECT TO authenticated USING (((dosen_id = ( SELECT public.me() AS me)) OR public.lihat_semua_hibah()));

ALTER TABLE public.tautan_ami ENABLE ROW LEVEL SECURITY;

CREATE POLICY tautan_ami_admin ON public.tautan_ami TO authenticated USING (( SELECT public.is_admin() AS is_admin)) WITH CHECK (( SELECT public.is_admin() AS is_admin));

CREATE POLICY tema_admin ON public.ref_tema_peta_jalan TO authenticated USING (( SELECT public.is_admin() AS is_admin)) WITH CHECK (( SELECT public.is_admin() AS is_admin));

CREATE POLICY tema_baca ON public.ref_tema_peta_jalan FOR SELECT TO authenticated USING ((( SELECT public.me() AS me) IS NOT NULL));

ALTER TABLE public.templat_email ENABLE ROW LEVEL SECURITY;

CREATE POLICY templat_email_admin ON public.templat_email TO authenticated USING (( SELECT public.is_admin() AS is_admin)) WITH CHECK (( SELECT public.is_admin() AS is_admin));

ALTER TABLE public.testimoni ENABLE ROW LEVEL SECURITY;

CREATE POLICY testimoni_admin ON public.testimoni TO authenticated USING (( SELECT public.is_admin() AS is_admin)) WITH CHECK (( SELECT public.is_admin() AS is_admin));

CREATE POLICY testimoni_baca ON public.testimoni FOR SELECT TO authenticated USING ((( SELECT public.me() AS me) IS NOT NULL));

ALTER TABLE public.ttd_dokumen ENABLE ROW LEVEL SECURITY;

CREATE POLICY ttd_dokumen_baca ON public.ttd_dokumen FOR SELECT TO authenticated USING ((( SELECT public.is_admin() AS is_admin) OR (public.pejabat_aktif(jabatan) = ( SELECT public.me() AS me)) OR (diputuskan_oleh = ( SELECT public.me() AS me)) OR (diajukan_oleh = ( SELECT public.me() AS me))));

ALTER TABLE public.ttd_qr ENABLE ROW LEVEL SECURITY;

CREATE POLICY ttd_qr_baca ON public.ttd_qr FOR SELECT TO authenticated USING (((penanda_id = ( SELECT public.me() AS me)) OR ((jenis = 'insentif'::text) AND ( SELECT public.pengelola_insentif() AS pengelola_insentif)) OR ((jenis = 'dokumen'::text) AND ( SELECT public.is_admin() AS is_admin))));

ALTER TABLE public.ttd_spesimen ENABLE ROW LEVEL SECURITY;

CREATE POLICY ttd_spesimen_baca ON public.ttd_spesimen FOR SELECT TO authenticated USING ((dosen_id = ( SELECT public.me() AS me)));

ALTER TABLE public.ujian_jadwal ENABLE ROW LEVEL SECURITY;

CREATE POLICY ujian_jadwal_baca ON public.ujian_jadwal FOR SELECT TO authenticated USING ((( SELECT public.me() AS me) IS NOT NULL));

CREATE POLICY ujian_jadwal_kelola ON public.ujian_jadwal TO authenticated USING (public.ujian_kelola()) WITH CHECK (public.ujian_kelola());

ALTER TABLE public.ujian_pengawas ENABLE ROW LEVEL SECURITY;

CREATE POLICY ujian_pengawas_baca ON public.ujian_pengawas FOR SELECT TO authenticated USING ((( SELECT public.me() AS me) IS NOT NULL));

CREATE POLICY ujian_pengawas_kelola ON public.ujian_pengawas TO authenticated USING (public.ujian_kelola()) WITH CHECK (public.ujian_kelola());

ALTER TABLE public.yudisium_berkas ENABLE ROW LEVEL SECURITY;

CREATE POLICY yudisium_berkas_admin ON public.yudisium_berkas TO authenticated USING (( SELECT public.is_admin() AS is_admin)) WITH CHECK (( SELECT public.is_admin() AS is_admin));

CREATE POLICY yudisium_berkas_baca ON public.yudisium_berkas FOR SELECT TO authenticated USING ((( SELECT public.me() AS me) IS NOT NULL));

ALTER TABLE public.yudisium_kabar ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.yudisium_periode ENABLE ROW LEVEL SECURITY;

CREATE POLICY yudisium_periode_admin ON public.yudisium_periode TO authenticated USING (( SELECT public.is_admin() AS is_admin)) WITH CHECK (( SELECT public.is_admin() AS is_admin));

CREATE POLICY yudisium_periode_baca ON public.yudisium_periode FOR SELECT TO authenticated USING ((( SELECT public.me() AS me) IS NOT NULL));

ALTER TABLE public.yudisium_salinan ENABLE ROW LEVEL SECURITY;

CREATE POLICY yudisium_salinan_baca ON public.yudisium_salinan FOR SELECT TO authenticated USING (( SELECT public.is_admin() AS is_admin));

-- Hak akses: tabel dan sequence ditulis lengkap (tidak bergantung pada kotak
-- "Grant API access to new tables automatically"), lalu yang dibatasi dari bawaan Supabase
revoke all on function public._terapkan_karya(uuid,jsonb) from public, anon, authenticated;
grant execute on function public._terapkan_karya(uuid,jsonb) to service_role;
revoke all on function public.admin_dosen() from public, anon;
grant execute on function public.admin_dosen() to authenticated, service_role;
revoke all on function public.agenda_ulang() from public, anon, authenticated;
grant execute on function public.agenda_ulang() to service_role;
revoke all on function public.ajukan_karya(uuid) from public, anon;
grant execute on function public.ajukan_karya(uuid) to authenticated, service_role;
revoke all on function public.ajukan_permintaan_uji(bigint,bigint,text,text,text,text,integer,text,date,text) from public;
grant execute on function public.ajukan_permintaan_uji(bigint,bigint,text,text,text,text,integer,text,date,text) to anon, authenticated, service_role;
revoke all on function public.ajukan_pinjam_alat(bigint,text,text,text,integer,text,date,date,text) from public;
grant execute on function public.ajukan_pinjam_alat(bigint,text,text,text,integer,text,date,date,text) to anon, authenticated, service_role;
revoke all on function public.akses_masuk_ditutup() from public, anon;
grant execute on function public.akses_masuk_ditutup() to authenticated, service_role;
revoke all on function public.ami_buka(text) from public;
grant execute on function public.ami_buka(text) to anon, authenticated, service_role;
revoke all on function public.ami_laporan_semester(text) from public;
grant execute on function public.ami_laporan_semester(text) to anon, authenticated, service_role;
revoke all on function public.ami_portofolio_cakup(text,text) from public, anon, authenticated;
grant execute on function public.ami_portofolio_cakup(text,text) to service_role;
revoke all on function public.asesor_aktif() from public, anon;
grant execute on function public.asesor_aktif() to authenticated, service_role;
revoke all on function public.asisten_ipk_sistem(bigint) from public, anon;
grant execute on function public.asisten_ipk_sistem(bigint) to authenticated, service_role;
revoke all on function public.asisten_kelola(bigint) from public, anon;
grant execute on function public.asisten_kelola(bigint) to authenticated, service_role;
revoke all on function public.asisten_rekrutmen_publik() from public;
grant execute on function public.asisten_rekrutmen_publik() to anon, authenticated, service_role;
revoke all on function public.atur_foto_profil(text) from public, anon;
grant execute on function public.atur_foto_profil(text) to authenticated, service_role;
revoke all on function public.atur_nama_gelar(text) from public, anon;
grant execute on function public.atur_nama_gelar(text) to authenticated, service_role;
revoke all on function public.atur_nip_nuptk(text,text) from public, anon;
grant execute on function public.atur_nip_nuptk(text,text) to authenticated, service_role;
revoke all on function public.beban_bimbingan(integer) from public, anon;
grant execute on function public.beban_bimbingan(integer) to authenticated, service_role;
revoke all on function public.berhalangan_diisi_oleh() from public, anon, authenticated;
grant execute on function public.berhalangan_diisi_oleh() to service_role;
revoke all on function public.berkas_buang_ambil(text) from public;
grant execute on function public.berkas_buang_ambil(text) to anon, authenticated, service_role;
revoke all on function public.berkas_buang_selesai(text,bigint) from public;
grant execute on function public.berkas_buang_selesai(text,bigint) to anon, authenticated, service_role;
revoke all on function public.berkas_kedaluwarsa(public.pengajuan_berkas) from public, anon, authenticated;
grant execute on function public.berkas_kedaluwarsa(public.pengajuan_berkas) to service_role;
revoke all on function public.bersihkan_jejak() from public, anon, authenticated;
grant execute on function public.bersihkan_jejak() to service_role;
revoke all on function public.bimbingan_saya() from public, anon;
grant execute on function public.bimbingan_saya() to authenticated, service_role;
revoke all on function public.bkd_milik(bigint) from public, anon;
grant execute on function public.bkd_milik(bigint) to authenticated, service_role;
revoke all on function public.boleh_email_alt() from public;
grant execute on function public.boleh_email_alt() to anon, authenticated, service_role;
revoke all on function public.boleh_hibah() from public, anon;
grant execute on function public.boleh_hibah() to authenticated, service_role;
revoke all on function public.boleh_mk(text,text) from public, anon;
grant execute on function public.boleh_mk(text,text) to authenticated, service_role;
revoke all on function public.boleh_mutu() from public, anon;
grant execute on function public.boleh_mutu() to authenticated, service_role;
revoke all on function public.boleh_narasi() from public, anon;
grant execute on function public.boleh_narasi() to authenticated, service_role;
revoke all on function public.boleh_pengajuan(text) from public, anon;
grant execute on function public.boleh_pengajuan(text) to authenticated, service_role;
revoke all on function public.boleh_perwalian_semua() from public, anon;
grant execute on function public.boleh_perwalian_semua() to authenticated, service_role;
revoke all on function public.boleh_portofolio_baca(text,text,text,text) from public, anon;
grant execute on function public.boleh_portofolio_baca(text,text,text,text) to authenticated, service_role;
revoke all on function public.boleh_portofolio_tulis(text,text,text,text,text) from public, anon;
grant execute on function public.boleh_portofolio_tulis(text,text,text,text,text) to authenticated, service_role;
revoke all on function public.boleh_rps(text,text) from public, anon;
grant execute on function public.boleh_rps(text,text) to authenticated, service_role;
revoke all on function public.boleh_silabus() from public, anon;
grant execute on function public.boleh_silabus() to authenticated, service_role;
revoke all on function public.boleh_susun_mk(text,text) from public, anon;
grant execute on function public.boleh_susun_mk(text,text) to authenticated, service_role;
revoke all on function public.boleh_tabel(text) from public, anon;
grant execute on function public.boleh_tabel(text) to authenticated, service_role;
revoke all on function public.cari_sha256(text) from public, anon;
grant execute on function public.cari_sha256(text) to authenticated, service_role;
revoke all on function public.cari_waktu_rapat(uuid[],date,date,bigint) from public, anon;
grant execute on function public.cari_waktu_rapat(uuid[],date,date,bigint) to authenticated, service_role;
revoke all on function public.catat_aktif() from public, anon;
grant execute on function public.catat_aktif() to authenticated, service_role;
revoke all on function public.catat_jejak() from public, anon, authenticated;
grant execute on function public.catat_jejak() to service_role;
revoke all on function public.catat_kunjungan(text) from public, anon;
grant execute on function public.catat_kunjungan(text) to authenticated, service_role;
revoke all on function public.catat_kunjungan_publik(text,text,text) from public;
grant execute on function public.catat_kunjungan_publik(text,text,text) to anon, authenticated, service_role;
revoke all on function public.catat_openalex(jsonb) from public, anon;
grant execute on function public.catat_openalex(jsonb) to authenticated, service_role;
revoke all on function public.catat_terbitan(jsonb) from public, anon;
grant execute on function public.catat_terbitan(jsonb) to authenticated, service_role;
revoke all on function public.catat_topik(jsonb) from public, anon;
grant execute on function public.catat_topik(jsonb) to authenticated, service_role;
revoke all on function public.cek_nim_sipil(text[]) from public, anon;
grant execute on function public.cek_nim_sipil(text[]) to authenticated, service_role;
revoke all on function public.cpl_belum_semester() from public, anon;
grant execute on function public.cpl_belum_semester() to authenticated, service_role;
revoke all on function public.cpl_belum_tanpa_evaluasi() from public, anon;
grant execute on function public.cpl_belum_tanpa_evaluasi() to authenticated, service_role;
revoke all on function public.cpl_kelas_milik(bigint) from public, anon;
grant execute on function public.cpl_kelas_milik(bigint) to authenticated, service_role;
revoke all on function public.dispensasi_kp_verifikasi(uuid) from public;
grant execute on function public.dispensasi_kp_verifikasi(uuid) to anon, authenticated, service_role;
revoke all on function public.dokumen_mahasiswa() from public;
grant execute on function public.dokumen_mahasiswa() to anon, authenticated, service_role;
revoke all on function public.dosen_belum_masuk() from public, anon;
grant execute on function public.dosen_belum_masuk() to authenticated, service_role;
revoke all on function public.dosen_luar_tambah(jsonb) from public, anon;
grant execute on function public.dosen_luar_tambah(jsonb) to authenticated, service_role;
revoke all on function public.dosen_mengampu(text) from public, anon;
grant execute on function public.dosen_mengampu(text) to authenticated, service_role;
revoke all on function public.dosen_sedang_tb(public.dosen) from public, anon;
grant execute on function public.dosen_sedang_tb(public.dosen) to authenticated, service_role;
revoke all on function public.email_saya() from public, anon;
grant execute on function public.email_saya() to authenticated, service_role;
revoke all on function public.evaluasi_perlu_tl() from public, anon;
grant execute on function public.evaluasi_perlu_tl() to authenticated, service_role;
revoke all on function public.formulir_mhs_verifikasi(text) from public;
grant execute on function public.formulir_mhs_verifikasi(text) to anon, authenticated, service_role;
revoke all on function public.formulir_peran(public.pengajuan_mahasiswa) from public, anon, authenticated;
grant execute on function public.formulir_peran(public.pengajuan_mahasiswa) to service_role;
revoke all on function public.formulir_stempel_catat(bigint,text,text) from public, anon;
grant execute on function public.formulir_stempel_catat(bigint,text,text) to authenticated, service_role;
revoke all on function public.formulir_stempel_siap(bigint) from public, anon;
grant execute on function public.formulir_stempel_siap(bigint) to authenticated, service_role;
revoke all on function public.formulir_ttd_berkas_jaga() from public, anon, authenticated;
grant execute on function public.formulir_ttd_berkas_jaga() to service_role;
revoke all on function public.galat_catat(text,text,text,text,text) from public;
grant execute on function public.galat_catat(text,text,text,text,text) to anon, authenticated, service_role;
revoke all on function public.galat_daftar() from public;
grant execute on function public.galat_daftar() to anon, authenticated, service_role;
revoke all on function public.galat_tandai(bigint[],boolean) from public;
grant execute on function public.galat_tandai(bigint[],boolean) to anon, authenticated, service_role;
revoke all on function public.hanya_baca() from public, anon;
grant execute on function public.hanya_baca() to authenticated, service_role;
revoke all on function public.hapus_bukti_awal(uuid) from public, anon;
grant execute on function public.hapus_bukti_awal(uuid) to authenticated, service_role;
revoke all on function public.hari_libur_antara(date,date) from public;
grant execute on function public.hari_libur_antara(date,date) to anon, authenticated, service_role;
revoke all on function public.hibah_rekap() from public, anon;
grant execute on function public.hibah_rekap() to authenticated, service_role;
revoke all on function public.id_dosen_login() from public, anon;
grant execute on function public.id_dosen_login() to authenticated, service_role;
revoke all on function public.insentif_ajukan(text,bigint[],text) from public, anon;
grant execute on function public.insentif_ajukan(text,bigint[],text) to authenticated, service_role;
revoke all on function public.insentif_batal(uuid) from public, anon;
grant execute on function public.insentif_batal(uuid) to authenticated, service_role;
revoke all on function public.insentif_berkas_kurang(uuid) from public, anon;
grant execute on function public.insentif_berkas_kurang(uuid) to authenticated, service_role;
revoke all on function public.insentif_formulir_simpan(bigint,jsonb) from public, anon;
grant execute on function public.insentif_formulir_simpan(bigint,jsonb) to authenticated, service_role;
revoke all on function public.insentif_hasil(bigint[],text,text) from public, anon;
grant execute on function public.insentif_hasil(bigint[],text,text) to authenticated, service_role;
revoke all on function public.insentif_klaim(uuid) from public, anon;
grant execute on function public.insentif_klaim(uuid) to authenticated, service_role;
revoke all on function public.insentif_lampiran_url(bigint) from public, anon;
grant execute on function public.insentif_lampiran_url(bigint) to authenticated, service_role;
revoke all on function public.insentif_periksa(bigint,text,text) from public, anon;
grant execute on function public.insentif_periksa(bigint,text,text) to authenticated, service_role;
revoke all on function public.is_admin() from public, anon;
grant execute on function public.is_admin() to authenticated, service_role;
revoke all on function public.isi_sha256(jsonb) from public, anon;
grant execute on function public.isi_sha256(jsonb) to authenticated, service_role;
revoke all on function public.jadwal_berhalangan_rekap(text,text,date,date) from public, anon;
grant execute on function public.jadwal_berhalangan_rekap(text,text,date,date) to authenticated, service_role;
revoke all on function public.jadwal_impor(text,text,jsonb,boolean) from public, anon;
grant execute on function public.jadwal_impor(text,text,jsonb,boolean) to authenticated, service_role;
revoke all on function public.jadwal_periode_sah(text,text) from public, anon;
grant execute on function public.jadwal_periode_sah(text,text) to authenticated, service_role;
revoke all on function public.jadwal_sahkan(text,text,boolean) from public, anon;
grant execute on function public.jadwal_sahkan(text,text,boolean) to authenticated, service_role;
revoke all on function public.jadwal_simpan(jsonb) from public, anon;
grant execute on function public.jadwal_simpan(jsonb) to authenticated, service_role;
revoke all on function public.jadwal_ta_jaga_penguji() from public, anon, authenticated;
grant execute on function public.jadwal_ta_jaga_penguji() to service_role;
revoke all on function public.jaga_email_alternatif() from public, anon;
grant execute on function public.jaga_email_alternatif() to authenticated, service_role;
revoke all on function public.jaga_mk_rps_tinjauan() from public, anon, authenticated;
grant execute on function public.jaga_mk_rps_tinjauan() to service_role;
revoke all on function public.jenis_pengajuan_saya() from public, anon;
grant execute on function public.jenis_pengajuan_saya() to authenticated, service_role;
revoke all on function public.jumlah_rujukan(text) from public, anon;
grant execute on function public.jumlah_rujukan(text) to authenticated, service_role;
revoke all on function public.jurnal_tulis(bigint) from public, anon;
grant execute on function public.jurnal_tulis(bigint) to authenticated, service_role;
revoke all on function public.keamanan_antrean(text) from public;
grant execute on function public.keamanan_antrean(text) to anon, authenticated, service_role;
revoke all on function public.keamanan_tandai(text,bigint[]) from public;
grant execute on function public.keamanan_tandai(text,bigint[]) to anon, authenticated, service_role;
revoke all on function public.kegiatan_rapat_sinkron(bigint,text) from public, anon;
grant execute on function public.kegiatan_rapat_sinkron(bigint,text) to authenticated, service_role;
revoke all on function public.kelas_impor(text,text,jsonb,boolean) from public, anon;
grant execute on function public.kelas_impor(text,text,jsonb,boolean) to authenticated, service_role;
revoke all on function public.kelas_ke_cpl(text,text) from public, anon;
grant execute on function public.kelas_ke_cpl(text,text) to authenticated, service_role;
revoke all on function public.kelas_simpan(jsonb) from public, anon;
grant execute on function public.kelas_simpan(jsonb) to authenticated, service_role;
revoke all on function public.kepala_lab_dari(bigint) from public, anon;
grant execute on function public.kepala_lab_dari(bigint) to authenticated, service_role;
revoke all on function public.kirim_masukan_mahasiswa(text,text,text,text,text,text) from public;
grant execute on function public.kirim_masukan_mahasiswa(text,text,text,text,text,text) to anon, authenticated, service_role;
revoke all on function public.km_tandai_sipil() from public, anon, authenticated;
grant execute on function public.km_tandai_sipil() to service_role;
revoke all on function public.kohort_dari_data(integer) from public, anon;
grant execute on function public.kohort_dari_data(integer) to authenticated, service_role;
revoke all on function public.koordinator_aktif(text) from public, anon;
grant execute on function public.koordinator_aktif(text) to authenticated, service_role;
revoke all on function public.koordinator_mk_saya(text,text) from public, anon;
grant execute on function public.koordinator_mk_saya(text,text) to authenticated, service_role;
revoke all on function public.kp_acuan_semester(jsonb) from public, anon;
grant execute on function public.kp_acuan_semester(jsonb) to authenticated, service_role;
revoke all on function public.kp_atur_bimbingan_minimal(integer) from public, anon;
grant execute on function public.kp_atur_bimbingan_minimal(integer) to authenticated, service_role;
revoke all on function public.kp_atur_kuota(integer,uuid,integer) from public, anon;
grant execute on function public.kp_atur_kuota(integer,uuid,integer) to authenticated, service_role;
revoke all on function public.kp_atur_semester_sks(bigint,text,text,text) from public, anon;
grant execute on function public.kp_atur_semester_sks(bigint,text,text,text) to authenticated, service_role;
revoke all on function public.kp_bakukan_instansi(bigint,text,boolean) from public, anon;
grant execute on function public.kp_bakukan_instansi(bigint,text,boolean) to authenticated, service_role;
revoke all on function public.kp_beban(integer) from public, anon;
grant execute on function public.kp_beban(integer) to authenticated, service_role;
revoke all on function public.kp_bimbingan_boleh(bigint) from public, anon;
grant execute on function public.kp_bimbingan_boleh(bigint) to authenticated, service_role;
revoke all on function public.kp_bimbingan_konfirmasi(bigint[],boolean,text) from public, anon;
grant execute on function public.kp_bimbingan_konfirmasi(bigint[],boolean,text) to authenticated, service_role;
revoke all on function public.kp_bimbingan_menunggu() from public, anon;
grant execute on function public.kp_bimbingan_menunggu() to authenticated, service_role;
revoke all on function public.kp_dispensasi_putuskan(bigint,boolean,text) from public, anon;
grant execute on function public.kp_dispensasi_putuskan(bigint,boolean,text) to authenticated, service_role;
revoke all on function public.kp_dispensasi_tembusan() from public, anon;
grant execute on function public.kp_dispensasi_tembusan() to authenticated, service_role;
revoke all on function public.kp_final_putuskan(bigint,boolean,text) from public, anon;
grant execute on function public.kp_final_putuskan(bigint,boolean,text) to authenticated, service_role;
revoke all on function public.kp_geser_libur(date) from public, anon;
grant execute on function public.kp_geser_libur(date) to authenticated, service_role;
revoke all on function public.kp_nilai_akhir(bigint) from public, anon;
grant execute on function public.kp_nilai_akhir(bigint) to authenticated, service_role;
revoke all on function public.kp_pelaksanaan_mitra() from public, anon;
grant execute on function public.kp_pelaksanaan_mitra() to authenticated, service_role;
revoke all on function public.kp_periksa_bimbingan() from public, anon, authenticated;
grant execute on function public.kp_periksa_bimbingan() to service_role;
revoke all on function public.kp_periksa_seminar() from public, anon, authenticated;
grant execute on function public.kp_periksa_seminar() to service_role;
revoke all on function public.kp_rekap_baris() from public, anon;
grant execute on function public.kp_rekap_baris() to authenticated, service_role;
revoke all on function public.kp_seminar_cari(bigint) from public, anon, authenticated;
grant execute on function public.kp_seminar_cari(bigint) to service_role;
revoke all on function public.kp_seminar_hasil(bigint,text,jsonb,jsonb) from public, anon;
grant execute on function public.kp_seminar_hasil(bigint,text,jsonb,jsonb) to authenticated, service_role;
revoke all on function public.kp_seminar_jadwal(bigint,date,time without time zone,time without time zone,text,text) from public, anon;
grant execute on function public.kp_seminar_jadwal(bigint,date,time without time zone,time without time zone,text,text) to authenticated, service_role;
revoke all on function public.kp_syarat_bimbingan_hitung(bigint) from public, anon, authenticated;
grant execute on function public.kp_syarat_bimbingan_hitung(bigint) to service_role;
revoke all on function public.kp_tanggal_acuan(public.pengajuan_mahasiswa) from public, anon;
grant execute on function public.kp_tanggal_acuan(public.pengajuan_mahasiswa) to authenticated, service_role;
revoke all on function public.kp_tetapkan_pembimbing(bigint,uuid) from public, anon;
grant execute on function public.kp_tetapkan_pembimbing(bigint,uuid) to authenticated, service_role;
revoke all on function public.kp_tolak_boleh(bigint) from public, anon;
grant execute on function public.kp_tolak_boleh(bigint) to authenticated, service_role;
revoke all on function public.kp_tolak_rekap() from public, anon;
grant execute on function public.kp_tolak_rekap() to authenticated, service_role;
revoke all on function public.kunjungan_publik_rekap(integer) from public;
grant execute on function public.kunjungan_publik_rekap(integer) to anon, authenticated, service_role;
revoke all on function public.lab_alat_pinjam_publik() from public;
grant execute on function public.lab_alat_pinjam_publik() to anon, authenticated, service_role;
revoke all on function public.lab_alat_terpakai(bigint,date,date,bigint) from public, anon;
grant execute on function public.lab_alat_terpakai(bigint,date,date,bigint) to authenticated, service_role;
revoke all on function public.lab_baca_pribadi(bigint) from public, anon;
grant execute on function public.lab_baca_pribadi(bigint) to authenticated, service_role;
revoke all on function public.lab_dari_alat(bigint) from public, anon;
grant execute on function public.lab_dari_alat(bigint) to authenticated, service_role;
revoke all on function public.lab_kelola(bigint) from public, anon;
grant execute on function public.lab_kelola(bigint) to authenticated, service_role;
revoke all on function public.lab_layanan_kelola(bigint) from public, anon;
grant execute on function public.lab_layanan_kelola(bigint) to authenticated, service_role;
revoke all on function public.lab_layanan_publik() from public;
grant execute on function public.lab_layanan_publik() to anon, authenticated, service_role;
revoke all on function public.lab_permintaan_antrean(text,integer) from public;
grant execute on function public.lab_permintaan_antrean(text,integer) to anon, authenticated, service_role;
revoke all on function public.lab_permintaan_tandai(text,bigint) from public;
grant execute on function public.lab_permintaan_tandai(text,bigint) to anon, authenticated, service_role;
revoke all on function public.lacak_lamaran(text) from public;
grant execute on function public.lacak_lamaran(text) to anon, authenticated, service_role;
revoke all on function public.lacak_masukan(text) from public;
grant execute on function public.lacak_masukan(text) to anon, authenticated, service_role;
revoke all on function public.lacak_permintaan_uji(text) from public;
grant execute on function public.lacak_permintaan_uji(text) to anon, authenticated, service_role;
revoke all on function public.lacak_pinjam(text) from public;
grant execute on function public.lacak_pinjam(text) to anon, authenticated, service_role;
revoke all on function public.lamar_asisten(bigint,text,text,text,numeric,text,text,text,text) from public;
grant execute on function public.lamar_asisten(bigint,text,text,text,numeric,text,text,text,text) to anon, authenticated, service_role;
revoke all on function public.laporan_bimbingan_semester(text,text) from public, anon;
grant execute on function public.laporan_bimbingan_semester(text,text) to authenticated, service_role;
revoke all on function public.laporan_sahkan(bigint) from public, anon;
grant execute on function public.laporan_sahkan(bigint) to authenticated, service_role;
revoke all on function public.laporan_simpan(text,text,jsonb) from public, anon;
grant execute on function public.laporan_simpan(text,text,jsonb) to authenticated, service_role;
revoke all on function public.laporan_verifikasi(uuid) from public;
grant execute on function public.laporan_verifikasi(uuid) to anon, authenticated, service_role;
revoke all on function public.layanan_akademik_jaga() from public, anon, authenticated;
grant execute on function public.layanan_akademik_jaga() to service_role;
revoke all on function public.layanan_akademik_stempel() from public, anon, authenticated;
grant execute on function public.layanan_akademik_stempel() to service_role;
revoke all on function public.lihat_semua_hibah() from public, anon;
grant execute on function public.lihat_semua_hibah() to authenticated, service_role;
revoke all on function public.lowongan_kelola() from public, anon;
grant execute on function public.lowongan_kelola() to authenticated, service_role;
revoke all on function public.lowongan_publik() from public;
grant execute on function public.lowongan_publik() to anon, authenticated, service_role;
revoke all on function public.mahasiswa_segarkan_karya() from public, anon, authenticated;
grant execute on function public.mahasiswa_segarkan_karya() to service_role;
revoke all on function public.masa_kuliah_tanggal(date,text,text) from public, anon;
grant execute on function public.masa_kuliah_tanggal(date,text,text) to authenticated, service_role;
revoke all on function public.masukan_kode() from public, anon, authenticated;
grant execute on function public.masukan_kode() to service_role;
revoke all on function public.masukkan_pustaka(text,text,integer,text,text,text) from public, anon;
grant execute on function public.masukkan_pustaka(text,text,integer,text,text,text) to authenticated, service_role;
revoke all on function public.me() from public, anon;
grant execute on function public.me() to authenticated, service_role;
revoke all on function public.mengajar_kelas(text,text,text,text) from public, anon;
grant execute on function public.mengajar_kelas(text,text,text,text) to authenticated, service_role;
revoke all on function public.mengajar_mk(text,text) from public, anon;
grant execute on function public.mengajar_mk(text,text) to authenticated, service_role;
revoke all on function public.mhs_ajakan_antrean(text) from public;
grant execute on function public.mhs_ajakan_antrean(text) to anon, authenticated, service_role;
revoke all on function public.mhs_ajakan_catat(text,bigint,text,timestamp with time zone) from public;
grant execute on function public.mhs_ajakan_catat(text,bigint,text,timestamp with time zone) to anon, authenticated, service_role;
revoke all on function public.mhs_batal(text,text) from public;
grant execute on function public.mhs_batal(text,text) to anon, authenticated, service_role;
revoke all on function public.mhs_berkas(text,text,bigint,boolean) from public;
grant execute on function public.mhs_berkas(text,text,bigint,boolean) to anon, authenticated, service_role;
revoke all on function public.mhs_berkas_dihapus(text,bigint) from public;
grant execute on function public.mhs_berkas_dihapus(text,bigint) to anon, authenticated, service_role;
revoke all on function public.mhs_berkas_kedaluwarsa(text) from public;
grant execute on function public.mhs_berkas_kedaluwarsa(text) to anon, authenticated, service_role;
revoke all on function public.mhs_bimbingan(text) from public;
grant execute on function public.mhs_bimbingan(text) to anon, authenticated, service_role;
revoke all on function public.mhs_bimbingan_hapus(text,bigint) from public;
grant execute on function public.mhs_bimbingan_hapus(text,bigint) to anon, authenticated, service_role;
revoke all on function public.mhs_bimbingan_lampiran(text,text,bigint,text,text) from public;
grant execute on function public.mhs_bimbingan_lampiran(text,text,bigint,text,text) to anon, authenticated, service_role;
revoke all on function public.mhs_bimbingan_lampiran_url(text,text,bigint) from public;
grant execute on function public.mhs_bimbingan_lampiran_url(text,text,bigint) to anon, authenticated, service_role;
revoke all on function public.mhs_bimbingan_simpan(text,bigint,date,text,uuid,text,text) from public;
grant execute on function public.mhs_bimbingan_simpan(text,bigint,date,text,uuid,text,text) to anon, authenticated, service_role;
revoke all on function public.mhs_boleh(public.pengajuan_mahasiswa) from public, anon, authenticated;
grant execute on function public.mhs_boleh(public.pengajuan_mahasiswa) to service_role;
revoke all on function public.mhs_boleh_berkas(public.pengajuan_mahasiswa) from public, anon, authenticated;
grant execute on function public.mhs_boleh_berkas(public.pengajuan_mahasiswa) to service_role;
revoke all on function public.mhs_buat(text,text,text,text,text,uuid,jsonb) from public;
grant execute on function public.mhs_buat(text,text,text,text,text,uuid,jsonb) to anon, authenticated, service_role;
revoke all on function public.mhs_buat_217(text,text,text,text,text,uuid,jsonb) from public, anon, authenticated;
grant execute on function public.mhs_buat_217(text,text,text,text,text,uuid,jsonb) to service_role;
revoke all on function public.mhs_cabut_token_lain() from public, anon, authenticated;
grant execute on function public.mhs_cabut_token_lain() to service_role;
revoke all on function public.mhs_cari(text) from public, anon, authenticated;
grant execute on function public.mhs_cari(text) to service_role;
revoke all on function public.mhs_catat_berkas(text,text,text,text,text) from public;
grant execute on function public.mhs_catat_berkas(text,text,text,text,text) to anon, authenticated, service_role;
revoke all on function public.mhs_catat_berkas_258(text,text,text,text,text) from public, anon, authenticated;
grant execute on function public.mhs_catat_berkas_258(text,text,text,text,text) to service_role;
revoke all on function public.mhs_cek(text,text) from public;
grant execute on function public.mhs_cek(text,text) to anon, authenticated, service_role;
revoke all on function public.mhs_dibuka(text) from public;
grant execute on function public.mhs_dibuka(text) to anon, authenticated, service_role;
revoke all on function public.mhs_dosen_wali(text) from public, anon, authenticated;
grant execute on function public.mhs_dosen_wali(text) to service_role;
revoke all on function public.mhs_email_alt_jejak() from public, anon, authenticated;
grant execute on function public.mhs_email_alt_jejak() to service_role;
revoke all on function public.mhs_email_alt_konfirmasi(text,text) from public;
grant execute on function public.mhs_email_alt_konfirmasi(text,text) to anon, authenticated, service_role;
revoke all on function public.mhs_email_alt_minta(text,text,text) from public;
grant execute on function public.mhs_email_alt_minta(text,text,text) to anon, authenticated, service_role;
revoke all on function public.mhs_email_alt_rapikan() from public, anon, authenticated;
grant execute on function public.mhs_email_alt_rapikan() to service_role;
revoke all on function public.mhs_email_alt_tujuan(text,text) from public;
grant execute on function public.mhs_email_alt_tujuan(text,text) to anon, authenticated, service_role;
revoke all on function public.mhs_formulir_draf(text) from public;
grant execute on function public.mhs_formulir_draf(text) to anon, authenticated, service_role;
revoke all on function public.mhs_jendela_selesai(public.pengajuan_mahasiswa) from public, anon, authenticated;
grant execute on function public.mhs_jendela_selesai(public.pengajuan_mahasiswa) to service_role;
revoke all on function public.mhs_jenis_berkas_sah(public.pengajuan_mahasiswa,text) from public, anon, authenticated;
grant execute on function public.mhs_jenis_berkas_sah(public.pengajuan_mahasiswa,text) to service_role;
revoke all on function public.mhs_judul(text,jsonb) from public, anon, authenticated;
grant execute on function public.mhs_judul(text,jsonb) to service_role;
revoke all on function public.mhs_kabar_antrean(text,integer) from public;
grant execute on function public.mhs_kabar_antrean(text,integer) to anon, authenticated, service_role;
revoke all on function public.mhs_kabar_simpan(text,bigint,text,text,text,text) from public;
grant execute on function public.mhs_kabar_simpan(text,bigint,text,text,text,text) to anon, authenticated, service_role;
revoke all on function public.mhs_kabar_tandai(text,bigint,boolean) from public;
grant execute on function public.mhs_kabar_tandai(text,bigint,boolean) to anon, authenticated, service_role;
revoke all on function public.mhs_kemajuan_ta(text) from public;
grant execute on function public.mhs_kemajuan_ta(text) to anon, authenticated, service_role;
revoke all on function public.mhs_kirim(text) from public;
grant execute on function public.mhs_kirim(text) to anon, authenticated, service_role;
revoke all on function public.mhs_kirim_218(text) from public, anon, authenticated;
grant execute on function public.mhs_kirim_218(text) to service_role;
revoke all on function public.mhs_kirim_231(text) from public, anon, authenticated;
grant execute on function public.mhs_kirim_231(text) to service_role;
revoke all on function public.mhs_kirim_selesai(text) from public;
grant execute on function public.mhs_kirim_selesai(text) to anon, authenticated, service_role;
revoke all on function public.mhs_kp_bimbingan(text) from public;
grant execute on function public.mhs_kp_bimbingan(text) to anon, authenticated, service_role;
revoke all on function public.mhs_kp_bimbingan_hapus(text,bigint) from public;
grant execute on function public.mhs_kp_bimbingan_hapus(text,bigint) to anon, authenticated, service_role;
revoke all on function public.mhs_kp_bimbingan_simpan(text,bigint,date,text,text,text) from public;
grant execute on function public.mhs_kp_bimbingan_simpan(text,bigint,date,text,text,text) to anon, authenticated, service_role;
revoke all on function public.mhs_kp_cari(text) from public, anon, authenticated;
grant execute on function public.mhs_kp_cari(text) to service_role;
revoke all on function public.mhs_kp_dispensasi(text) from public;
grant execute on function public.mhs_kp_dispensasi(text) to anon, authenticated, service_role;
revoke all on function public.mhs_kp_dispensasi_ajukan(text,bigint,date,date,bigint[],jsonb) from public;
grant execute on function public.mhs_kp_dispensasi_ajukan(text,bigint,date,date,bigint[],jsonb) to anon, authenticated, service_role;
revoke all on function public.mhs_kp_dispensasi_batal(text,bigint) from public;
grant execute on function public.mhs_kp_dispensasi_batal(text,bigint) to anon, authenticated, service_role;
revoke all on function public.mhs_kp_dispensasi_cari(text) from public, anon, authenticated;
grant execute on function public.mhs_kp_dispensasi_cari(text) to service_role;
revoke all on function public.mhs_kp_final_kirim(text,text) from public;
grant execute on function public.mhs_kp_final_kirim(text,text) to anon, authenticated, service_role;
revoke all on function public.mhs_kp_kelas(text,date) from public;
grant execute on function public.mhs_kp_kelas(text,date) to anon, authenticated, service_role;
revoke all on function public.mhs_kp_seminar(text) from public;
grant execute on function public.mhs_kp_seminar(text) to anon, authenticated, service_role;
revoke all on function public.mhs_kunci_sah(text) from public, anon, authenticated;
grant execute on function public.mhs_kunci_sah(text) to service_role;
revoke all on function public.mhs_kunci_tahap(public.pengajuan_mahasiswa) from public, anon, authenticated;
grant execute on function public.mhs_kunci_tahap(public.pengajuan_mahasiswa) to service_role;
revoke all on function public.mhs_lihat(text) from public;
grant execute on function public.mhs_lihat(text) to anon, authenticated, service_role;
revoke all on function public.mhs_lihat_249(text) from public, anon, authenticated;
grant execute on function public.mhs_lihat_249(text) to service_role;
revoke all on function public.mhs_nilai(text,integer,text) from public;
grant execute on function public.mhs_nilai(text,integer,text) to anon, authenticated, service_role;
revoke all on function public.mhs_nilai_boleh(public.pengajuan_mahasiswa) from public, anon, authenticated;
grant execute on function public.mhs_nilai_boleh(public.pengajuan_mahasiswa) to service_role;
revoke all on function public.mhs_nilai_lihat(text) from public;
grant execute on function public.mhs_nilai_lihat(text) to anon, authenticated, service_role;
revoke all on function public.mhs_pembimbing_cek(text,uuid,jsonb,uuid,text) from public, anon, authenticated;
grant execute on function public.mhs_pembimbing_cek(text,uuid,jsonb,uuid,text) to service_role;
revoke all on function public.mhs_pemeriksa(text,bigint,integer,integer) from public;
grant execute on function public.mhs_pemeriksa(text,bigint,integer,integer) to anon, authenticated, service_role;
revoke all on function public.mhs_pemeriksa_144(text,bigint,integer,integer) from public, anon, authenticated;
grant execute on function public.mhs_pemeriksa_144(text,bigint,integer,integer) to service_role;
revoke all on function public.mhs_pemeriksa_253(text,bigint,integer,integer) from public, anon, authenticated;
grant execute on function public.mhs_pemeriksa_253(text,bigint,integer,integer) to service_role;
revoke all on function public.mhs_pemeriksa_antrean(text,integer,integer) from public;
grant execute on function public.mhs_pemeriksa_antrean(text,integer,integer) to anon, authenticated, service_role;
revoke all on function public.mhs_pemeriksa_tandai(text,bigint,text,integer) from public;
grant execute on function public.mhs_pemeriksa_tandai(text,bigint,text,integer) to anon, authenticated, service_role;
revoke all on function public.mhs_pengingat_antrean(text) from public;
grant execute on function public.mhs_pengingat_antrean(text) to anon, authenticated, service_role;
revoke all on function public.mhs_pengingat_catat(text,bigint,text,date) from public;
grant execute on function public.mhs_pengingat_catat(text,bigint,text,date) to anon, authenticated, service_role;
revoke all on function public.mhs_pratinjau_admin(bigint) from public, anon;
grant execute on function public.mhs_pratinjau_admin(bigint) to authenticated, service_role;
revoke all on function public.mhs_rapikan_219(text,jsonb) from public, anon, authenticated;
grant execute on function public.mhs_rapikan_219(text,jsonb) to service_role;
revoke all on function public.mhs_rapikan_231(text,jsonb) from public, anon, authenticated;
grant execute on function public.mhs_rapikan_231(text,jsonb) to service_role;
revoke all on function public.mhs_rapikan_257(text,jsonb) from public, anon, authenticated;
grant execute on function public.mhs_rapikan_257(text,jsonb) to service_role;
revoke all on function public.mhs_rapikan_selesai(jsonb) from public, anon, authenticated;
grant execute on function public.mhs_rapikan_selesai(jsonb) to service_role;
revoke all on function public.mhs_ta_lanjut(text,text) from public;
grant execute on function public.mhs_ta_lanjut(text,text) to anon, authenticated, service_role;
revoke all on function public.mhs_tanda_terima(text,text) from public;
grant execute on function public.mhs_tanda_terima(text,text) to anon, authenticated, service_role;
revoke all on function public.mhs_tautan_berkas(text,text,text,text) from public;
grant execute on function public.mhs_tautan_berkas(text,text,text,text) to anon, authenticated, service_role;
revoke all on function public.mhs_tautan_berkas_258(text,text,text,text) from public, anon, authenticated;
grant execute on function public.mhs_tautan_berkas_258(text,text,text,text) to service_role;
revoke all on function public.mhs_tautan_id(text,bigint) from public;
grant execute on function public.mhs_tautan_id(text,bigint) to anon, authenticated, service_role;
revoke all on function public.mhs_tautan_lain(text,bigint) from public;
grant execute on function public.mhs_tautan_lain(text,bigint) to anon, authenticated, service_role;
revoke all on function public.mhs_tautan_ulang(text,text) from public;
grant execute on function public.mhs_tautan_ulang(text,text) to anon, authenticated, service_role;
revoke all on function public.mhs_terima_instansi(text,text) from public;
grant execute on function public.mhs_terima_instansi(text,text) to anon, authenticated, service_role;
revoke all on function public.mhs_tingkat_kabar(public.pengajuan_mahasiswa) from public, anon, authenticated;
grant execute on function public.mhs_tingkat_kabar(public.pengajuan_mahasiswa) to service_role;
revoke all on function public.mhs_tingkat_tempo(public.pengajuan_mahasiswa,integer,integer) from public, anon, authenticated;
grant execute on function public.mhs_tingkat_tempo(public.pengajuan_mahasiswa,integer,integer) to service_role;
revoke all on function public.mhs_token_baru() from public, anon, authenticated;
grant execute on function public.mhs_token_baru() to service_role;
revoke all on function public.mhs_tolak_instansi(text,text) from public;
grant execute on function public.mhs_tolak_instansi(text,text) to anon, authenticated, service_role;
revoke all on function public.mhs_ubah(text,text,uuid,jsonb) from public;
grant execute on function public.mhs_ubah(text,text,uuid,jsonb) to anon, authenticated, service_role;
revoke all on function public.mhs_ubah_258(text,text,uuid,jsonb) from public, anon, authenticated;
grant execute on function public.mhs_ubah_258(text,text,uuid,jsonb) to service_role;
revoke all on function public.mhs_ubah_selesai(text,jsonb) from public;
grant execute on function public.mhs_ubah_selesai(text,jsonb) to anon, authenticated, service_role;
revoke all on function public.mhs_waktu_tahap(public.pengajuan_mahasiswa) from public, anon, authenticated;
grant execute on function public.mhs_waktu_tahap(public.pengajuan_mahasiswa) to service_role;
revoke all on function public.mhs_yud_form_simpan(text,jsonb,text) from public;
grant execute on function public.mhs_yud_form_simpan(text,jsonb,text) to anon, authenticated, service_role;
revoke all on function public.mhs_yud_fpi(text,text) from public;
grant execute on function public.mhs_yud_fpi(text,text) to anon, authenticated, service_role;
revoke all on function public.mhs_yud_hapus_mk(text,jsonb) from public;
grant execute on function public.mhs_yud_hapus_mk(text,jsonb) to anon, authenticated, service_role;
revoke all on function public.mhs_yud_isian_awal(text) from public;
grant execute on function public.mhs_yud_isian_awal(text) to anon, authenticated, service_role;
revoke all on function public.mk_atur_pengampu(text,text,text[]) from public, anon;
grant execute on function public.mk_atur_pengampu(text,text,text[]) to authenticated, service_role;
revoke all on function public.mk_atur_tim(text,text,text,text[]) from public, anon;
grant execute on function public.mk_atur_tim(text,text,text,text[]) to authenticated, service_role;
revoke all on function public.mk_boleh_saya() from public, anon;
grant execute on function public.mk_boleh_saya() to authenticated, service_role;
revoke all on function public.mk_simpan_rps(text,text,text,boolean) from public, anon, authenticated;
grant execute on function public.mk_simpan_rps(text,text,text,boolean) to service_role;
revoke all on function public.nidn_saya() from public, anon;
grant execute on function public.nidn_saya() to authenticated, service_role;
revoke all on function public.padanan_catat(text,text,text,text,integer) from public, anon, authenticated;
grant execute on function public.padanan_catat(text,text,text,text,integer) to service_role;
revoke all on function public.padanan_kembalikan(text,text,text) from public, anon;
grant execute on function public.padanan_kembalikan(text,text,text) to authenticated, service_role;
revoke all on function public.padanan_sahkan(text,text,text) from public, anon;
grant execute on function public.padanan_sahkan(text,text,text) to authenticated, service_role;
revoke all on function public.padanan_salinan(text,text) from public, anon;
grant execute on function public.padanan_salinan(text,text) to authenticated, service_role;
revoke all on function public.padanan_tetapkan(text,text,text) from public, anon;
grant execute on function public.padanan_tetapkan(text,text,text) to authenticated, service_role;
revoke all on function public.pasang_jaga_hanya_baca() from public, anon, authenticated;
grant execute on function public.pasang_jaga_hanya_baca() to service_role;
revoke all on function public.pasang_jejak() from public, anon, authenticated;
grant execute on function public.pasang_jejak() to service_role;
revoke all on function public.pasang_jejak_evaluasi() from public, anon, authenticated;
grant execute on function public.pasang_jejak_evaluasi() to service_role;
revoke all on function public.pasang_jejak_spmi() from public, anon, authenticated;
grant execute on function public.pasang_jejak_spmi() to service_role;
revoke all on function public.pasang_jejak_target() from public, anon, authenticated;
grant execute on function public.pasang_jejak_target() to service_role;
revoke all on function public.pejabat_aktif(text) from public, anon;
grant execute on function public.pejabat_aktif(text) to authenticated, service_role;
revoke all on function public.pejabat_pada(text,date) from public, anon;
grant execute on function public.pejabat_pada(text,date) to authenticated, service_role;
revoke all on function public.pemakaian_dosen() from public, anon;
grant execute on function public.pemakaian_dosen() to authenticated, service_role;
revoke all on function public.pemakaian_rekap(integer) from public, anon;
grant execute on function public.pemakaian_rekap(integer) to authenticated, service_role;
revoke all on function public.pemangku_baca() from public, anon;
grant execute on function public.pemangku_baca() to authenticated, service_role;
revoke all on function public.pemangku_kelola() from public, anon;
grant execute on function public.pemangku_kelola() to authenticated, service_role;
revoke all on function public.pembimbing_pilihan() from public;
grant execute on function public.pembimbing_pilihan() to anon, authenticated, service_role;
revoke all on function public.pembimbing_pilihan_ta() from public;
grant execute on function public.pembimbing_pilihan_ta() to anon, authenticated, service_role;
revoke all on function public.pengajuan_batalkan(bigint,text) from public, anon;
grant execute on function public.pengajuan_batalkan(bigint,text) to authenticated, service_role;
revoke all on function public.pengajuan_bukan_sipil(text,text,jsonb) from public, anon, authenticated;
grant execute on function public.pengajuan_bukan_sipil(text,text,jsonb) to service_role;
revoke all on function public.pengajuan_catat_berkas(bigint,text,text,text) from public, anon;
grant execute on function public.pengajuan_catat_berkas(bigint,text,text,text) to authenticated, service_role;
revoke all on function public.pengajuan_jadwalkan(bigint,date,text,text,text) from public, anon;
grant execute on function public.pengajuan_jadwalkan(bigint,date,text,text,text) to authenticated, service_role;
revoke all on function public.pengajuan_lkps_hanya_sipil(bigint) from public, anon, authenticated;
grant execute on function public.pengajuan_lkps_hanya_sipil(bigint) to service_role;
revoke all on function public.pengajuan_putuskan(bigint,text,text) from public, anon;
grant execute on function public.pengajuan_putuskan(bigint,text,text) to authenticated, service_role;
revoke all on function public.pengajuan_putuskan_218(bigint,text,text) from public, anon, authenticated;
grant execute on function public.pengajuan_putuskan_218(bigint,text,text) to service_role;
revoke all on function public.pengajuan_putuskan_238(bigint,text,text) from public, anon, authenticated;
grant execute on function public.pengajuan_putuskan_238(bigint,text,text) to service_role;
revoke all on function public.pengajuan_putuskan_250(bigint,text,text) from public, anon, authenticated;
grant execute on function public.pengajuan_putuskan_250(bigint,text,text) to service_role;
revoke all on function public.pengajuan_sejak_pembimbing(bigint) from public, anon;
grant execute on function public.pengajuan_sejak_pembimbing(bigint) to authenticated, service_role;
revoke all on function public.pengajuan_tandai_sipil() from public, anon, authenticated;
grant execute on function public.pengajuan_tandai_sipil() to service_role;
revoke all on function public.pengampu_evaluasi(bigint) from public, anon;
grant execute on function public.pengampu_evaluasi(bigint) to authenticated, service_role;
revoke all on function public.pengampu_kelas_mk(text,text,text,text) from public, anon;
grant execute on function public.pengampu_kelas_mk(text,text,text,text) to authenticated, service_role;
revoke all on function public.pengatur_jadwal() from public, anon;
grant execute on function public.pengatur_jadwal() to authenticated, service_role;
revoke all on function public.pengatur_kelas() from public, anon;
grant execute on function public.pengatur_kelas() to authenticated, service_role;
revoke all on function public.pengelola_insentif() from public, anon;
grant execute on function public.pengelola_insentif() to authenticated, service_role;
revoke all on function public.pengganti_pembimbing_boleh(text,timestamp with time zone) from public, anon;
grant execute on function public.pengganti_pembimbing_boleh(text,timestamp with time zone) to authenticated, service_role;
revoke all on function public.pengumuman_mahasiswa_aktif() from public;
grant execute on function public.pengumuman_mahasiswa_aktif() to anon, authenticated, service_role;
revoke all on function public.penulis_karya(uuid) from public, anon;
grant execute on function public.penulis_karya(uuid) to authenticated, service_role;
revoke all on function public.perbarui_tindak_lanjut(bigint,text,text) from public, anon;
grant execute on function public.perbarui_tindak_lanjut(bigint,text,text) to authenticated, service_role;
revoke all on function public.periksa_keamanan() from public, anon, authenticated;
grant execute on function public.periksa_keamanan() to service_role;
revoke all on function public.perwalian_atur_minimal(integer) from public, anon;
grant execute on function public.perwalian_atur_minimal(integer) to authenticated, service_role;
revoke all on function public.perwalian_atur_wali(integer,text,text[],uuid) from public, anon;
grant execute on function public.perwalian_atur_wali(integer,text,text[],uuid) to authenticated, service_role;
revoke all on function public.perwalian_cari_dosen(text) from public, anon, authenticated;
grant execute on function public.perwalian_cari_dosen(text) to service_role;
revoke all on function public.perwalian_daftar(integer,text) from public, anon;
grant execute on function public.perwalian_daftar(integer,text) to authenticated, service_role;
revoke all on function public.perwalian_impor(integer,text,jsonb,boolean) from public, anon;
grant execute on function public.perwalian_impor(integer,text,jsonb,boolean) to authenticated, service_role;
revoke all on function public.perwalian_semester() from public, anon;
grant execute on function public.perwalian_semester() to authenticated, service_role;
revoke all on function public.perwalian_tugas() from public, anon;
grant execute on function public.perwalian_tugas() to authenticated, service_role;
revoke all on function public.portofolio_ringkas() from public, anon;
grant execute on function public.portofolio_ringkas() to authenticated, service_role;
revoke all on function public.portofolio_url(bigint) from public, anon;
grant execute on function public.portofolio_url(bigint) to authenticated, service_role;
revoke all on function public.prestasi_belum_verifikasi(bigint) from public, anon;
grant execute on function public.prestasi_belum_verifikasi(bigint) to authenticated, service_role;
revoke all on function public.prestasi_milik(bigint) from public, anon;
grant execute on function public.prestasi_milik(bigint) to authenticated, service_role;
revoke all on function public.prestasi_mirip(integer) from public, anon;
grant execute on function public.prestasi_mirip(integer) to authenticated, service_role;
revoke all on function public.rapat_baca(bigint) from public, anon;
grant execute on function public.rapat_baca(bigint) to authenticated, service_role;
revoke all on function public.rapat_buka_hadir(text) from public;
grant execute on function public.rapat_buka_hadir(text) to anon, authenticated, service_role;
revoke all on function public.rapat_draf_kosong(bigint) from public, anon, authenticated;
grant execute on function public.rapat_draf_kosong(bigint) to service_role;
revoke all on function public.rapat_editor(bigint) from public, anon;
grant execute on function public.rapat_editor(bigint) to authenticated, service_role;
revoke all on function public.rapat_hadir(text,uuid,text,text,uuid) from public;
grant execute on function public.rapat_hadir(text,uuid,text,text,uuid) to anon, authenticated, service_role;
revoke all on function public.rapat_isi(bigint) from public, anon;
grant execute on function public.rapat_isi(bigint) to authenticated, service_role;
revoke all on function public.rapat_isi_boleh(bigint) from public, anon;
grant execute on function public.rapat_isi_boleh(bigint) to authenticated, service_role;
revoke all on function public.rapikan_kata_kunci(jsonb) from public, anon;
grant execute on function public.rapikan_kata_kunci(jsonb) to authenticated, service_role;
revoke all on function public.rapikan_tautan_lain(jsonb) from public, anon;
grant execute on function public.rapikan_tautan_lain(jsonb) to authenticated, service_role;
revoke all on function public.rapikan_topik_keahlian(jsonb) from public, anon;
grant execute on function public.rapikan_topik_keahlian(jsonb) to authenticated, service_role;
revoke all on function public.rbk_prodi() from public, anon;
grant execute on function public.rbk_prodi() to authenticated, service_role;
revoke all on function public.rekap_evaluasi() from public, anon;
grant execute on function public.rekap_evaluasi() to authenticated, service_role;
revoke all on function public.rekap_masukan_publik() from public;
grant execute on function public.rekap_masukan_publik() to anon, authenticated, service_role;
revoke all on function public.rekap_nilai_layanan_publik() from public;
grant execute on function public.rekap_nilai_layanan_publik() to anon, authenticated, service_role;
revoke all on function public.rps_ajukan(text,text,text) from public, anon;
grant execute on function public.rps_ajukan(text,text,text) to authenticated, service_role;
revoke all on function public.rps_b_berubah() from public, anon, authenticated;
grant execute on function public.rps_b_berubah() to service_role;
revoke all on function public.rps_boleh_saya() from public, anon;
grant execute on function public.rps_boleh_saya() to authenticated, service_role;
revoke all on function public.rps_dokumen(uuid) from public;
grant execute on function public.rps_dokumen(uuid) to anon, authenticated, service_role;
revoke all on function public.rps_pasang_tautan(text,text,text) from public, anon;
grant execute on function public.rps_pasang_tautan(text,text,text) to authenticated, service_role;
revoke all on function public.rps_putuskan(text,text,text,text,text) from public, anon;
grant execute on function public.rps_putuskan(text,text,text,text,text) to authenticated, service_role;
revoke all on function public.rps_review_batal(text,text,uuid) from public, anon;
grant execute on function public.rps_review_batal(text,text,uuid) to authenticated, service_role;
revoke all on function public.rps_review_hari() from public, anon;
grant execute on function public.rps_review_hari() to authenticated, service_role;
revoke all on function public.rps_review_mk(text,text) from public, anon;
grant execute on function public.rps_review_mk(text,text) to authenticated, service_role;
revoke all on function public.rps_review_rekap() from public, anon;
grant execute on function public.rps_review_rekap() to authenticated, service_role;
revoke all on function public.rps_review_simpan(text,text,jsonb,jsonb,text,text,boolean) from public, anon;
grant execute on function public.rps_review_simpan(text,text,jsonb,jsonb,text,text,boolean) to authenticated, service_role;
revoke all on function public.rps_review_tanggapi(text,text,uuid,jsonb,text) from public, anon;
grant execute on function public.rps_review_tanggapi(text,text,uuid,jsonb,text) to authenticated, service_role;
revoke all on function public.rps_review_tunjuk(text,text,uuid) from public, anon;
grant execute on function public.rps_review_tunjuk(text,text,uuid) to authenticated, service_role;
revoke all on function public.rps_review_undangan(text,text,uuid) from public, anon;
grant execute on function public.rps_review_undangan(text,text,uuid) to authenticated, service_role;
revoke all on function public.rps_tanggal_acuan(text,text) from public, anon;
grant execute on function public.rps_tanggal_acuan(text,text) to authenticated, service_role;
revoke all on function public.rps_tetapkan(text,text) from public, anon;
grant execute on function public.rps_tetapkan(text,text) to authenticated, service_role;
revoke all on function public.rps_unggah_ttd(text,text,text,text) from public, anon;
grant execute on function public.rps_unggah_ttd(text,text,text,text) to authenticated, service_role;
revoke all on function public.rps_verifikasi(uuid) from public;
grant execute on function public.rps_verifikasi(uuid) to anon, authenticated, service_role;
revoke all on function public.satukan_berkas(text,text[]) from public, anon;
grant execute on function public.satukan_berkas(text,text[]) to authenticated, service_role;
revoke all on function public.saya_dtps() from public, anon;
grant execute on function public.saya_dtps() to authenticated, service_role;
revoke all on function public.saya_masuk() from public, anon;
grant execute on function public.saya_masuk() to authenticated, service_role;
revoke all on function public.sdm_kelola() from public, anon;
grant execute on function public.sdm_kelola() to authenticated, service_role;
revoke all on function public.sdm_tendik_daftar() from public, anon;
grant execute on function public.sdm_tendik_daftar() to authenticated, service_role;
revoke all on function public.sebutan_pada(uuid,text,timestamp with time zone) from public, anon;
grant execute on function public.sebutan_pada(uuid,text,timestamp with time zone) to authenticated, service_role;
revoke all on function public.semester_akhir(integer,text) from public;
grant execute on function public.semester_akhir(integer,text) to anon, authenticated, service_role;
revoke all on function public.semester_awal(integer,text) from public;
grant execute on function public.semester_awal(integer,text) to anon, authenticated, service_role;
revoke all on function public.setujui_ajuan_bkd(bigint) from public, anon;
grant execute on function public.setujui_ajuan_bkd(bigint) to authenticated, service_role;
revoke all on function public.setujui_ajuan_prestasi(bigint) from public, anon;
grant execute on function public.setujui_ajuan_prestasi(bigint) to authenticated, service_role;
revoke all on function public.setujui_ajuan_ubah(bigint) from public, anon;
grant execute on function public.setujui_ajuan_ubah(bigint) to authenticated, service_role;
revoke all on function public.sidik_catat(text,text,text) from public, anon;
grant execute on function public.sidik_catat(text,text,text) to authenticated, service_role;
revoke all on function public.sidik_cek(text,text) from public;
grant execute on function public.sidik_cek(text,text) to anon, authenticated, service_role;
revoke all on function public.silabus_ajukan(text,text,text) from public, anon;
grant execute on function public.silabus_ajukan(text,text,text) to authenticated, service_role;
revoke all on function public.silabus_impor(text,jsonb) from public, anon;
grant execute on function public.silabus_impor(text,jsonb) to authenticated, service_role;
revoke all on function public.silabus_putuskan(text,text,text,text) from public, anon;
grant execute on function public.silabus_putuskan(text,text,text,text) to authenticated, service_role;
revoke all on function public.silabus_simpan(text,text,jsonb) from public, anon;
grant execute on function public.silabus_simpan(text,text,jsonb) to authenticated, service_role;
revoke all on function public.sistem_kesehatan() from public, anon;
grant execute on function public.sistem_kesehatan() to authenticated, service_role;
revoke all on function public.sistem_kesehatan_kunci(text) from public;
grant execute on function public.sistem_kesehatan_kunci(text) to anon, authenticated, service_role;
revoke all on function public.sistem_lapor(text,text,boolean,jsonb) from public;
grant execute on function public.sistem_lapor(text,text,boolean,jsonb) to anon, authenticated, service_role;
revoke all on function public.sistem_pemakaian() from public, anon;
grant execute on function public.sistem_pemakaian() to authenticated, service_role;
revoke all on function public.sistem_periksa() from public, anon, authenticated;
grant execute on function public.sistem_periksa() to service_role;
revoke all on function public.sistem_periksa_170() from public, anon, authenticated;
grant execute on function public.sistem_periksa_170() to service_role;
revoke all on function public.soal_ajukan(text,text,text,text,text) from public, anon;
grant execute on function public.soal_ajukan(text,text,text,text,text) to authenticated, service_role;
revoke all on function public.soal_putuskan(bigint,text,jsonb,text) from public, anon;
grant execute on function public.soal_putuskan(bigint,text,jsonb,text) to authenticated, service_role;
revoke all on function public.soal_validator(text,text) from public, anon;
grant execute on function public.soal_validator(text,text) to authenticated, service_role;
revoke all on function public.surat_ajukan(bigint,boolean) from public, anon;
grant execute on function public.surat_ajukan(bigint,boolean) to authenticated, service_role;
revoke all on function public.surat_baca_semua() from public, anon;
grant execute on function public.surat_baca_semua() to authenticated, service_role;
revoke all on function public.surat_batalkan(bigint,text) from public, anon;
grant execute on function public.surat_batalkan(bigint,text) to authenticated, service_role;
revoke all on function public.surat_boleh_tanda(text) from public, anon;
grant execute on function public.surat_boleh_tanda(text) to authenticated, service_role;
revoke all on function public.surat_catat(bigint,text,text) from public, anon, authenticated;
grant execute on function public.surat_catat(bigint,text,text) to service_role;
revoke all on function public.surat_kabar_antrean(text,integer) from public;
grant execute on function public.surat_kabar_antrean(text,integer) to anon, authenticated, service_role;
revoke all on function public.surat_kabar_isi() from public, anon, authenticated;
grant execute on function public.surat_kabar_isi() to service_role;
revoke all on function public.surat_kabar_tandai(text,uuid,bigint[]) from public;
grant execute on function public.surat_kabar_tandai(text,uuid,bigint[]) to anon, authenticated, service_role;
revoke all on function public.surat_kelola() from public, anon;
grant execute on function public.surat_kelola() to authenticated, service_role;
revoke all on function public.surat_putuskan(bigint,text,text) from public, anon;
grant execute on function public.surat_putuskan(bigint,text,text) to authenticated, service_role;
revoke all on function public.surat_sk_tercatat(bigint,text,date,text,uuid[]) from public, anon;
grant execute on function public.surat_sk_tercatat(bigint,text,date,text,uuid[]) to authenticated, service_role;
revoke all on function public.surat_verifikasi(uuid) from public;
grant execute on function public.surat_verifikasi(uuid) to anon, authenticated, service_role;
revoke all on function public.survei_buka(text) from public;
grant execute on function public.survei_buka(text) to anon, authenticated, service_role;
revoke all on function public.survei_kirim(text,uuid,jsonb,jsonb) from public;
grant execute on function public.survei_kirim(text,uuid,jsonb,jsonb) to anon, authenticated, service_role;
revoke all on function public.survei_rekap() from public;
grant execute on function public.survei_rekap() to anon, authenticated, service_role;
revoke all on function public.survei_rekap_hitung(bigint) from public, anon, authenticated;
grant execute on function public.survei_rekap_hitung(bigint) to service_role;
revoke all on function public.survei_tarik_terbit(bigint) from public, anon;
grant execute on function public.survei_tarik_terbit(bigint) to authenticated, service_role;
revoke all on function public.survei_terbitkan(bigint) from public, anon;
grant execute on function public.survei_terbitkan(bigint) to authenticated, service_role;
revoke all on function public.ta_arsip_boleh(text) from public, anon;
grant execute on function public.ta_arsip_boleh(text) to authenticated, service_role;
revoke all on function public.ta_arsip_catat(text,text) from public, anon;
grant execute on function public.ta_arsip_catat(text,text) to authenticated, service_role;
revoke all on function public.ta_arsip_siap() from public, anon;
grant execute on function public.ta_arsip_siap() to authenticated, service_role;
revoke all on function public.ta_arsip_url(text) from public, anon;
grant execute on function public.ta_arsip_url(text) to authenticated, service_role;
revoke all on function public.ta_atur_kuota(integer,text,uuid,integer) from public, anon;
grant execute on function public.ta_atur_kuota(integer,text,uuid,integer) to authenticated, service_role;
revoke all on function public.ta_ba_buka(bigint,text) from public, anon;
grant execute on function public.ta_ba_buka(bigint,text) to authenticated, service_role;
revoke all on function public.ta_ba_tetapkan(bigint,text,date,text) from public, anon;
grant execute on function public.ta_ba_tetapkan(bigint,text,date,text) to authenticated, service_role;
revoke all on function public.ta_beban(integer,text) from public, anon;
grant execute on function public.ta_beban(integer,text) to authenticated, service_role;
revoke all on function public.ta_berkas_daftar() from public;
grant execute on function public.ta_berkas_daftar() to anon, authenticated, service_role;
revoke all on function public.ta_bimbingan_boleh(text) from public, anon;
grant execute on function public.ta_bimbingan_boleh(text) to authenticated, service_role;
revoke all on function public.ta_bimbingan_konfirmasi(bigint[],boolean,text) from public, anon;
grant execute on function public.ta_bimbingan_konfirmasi(bigint[],boolean,text) to authenticated, service_role;
revoke all on function public.ta_bimbingan_menunggu() from public, anon;
grant execute on function public.ta_bimbingan_menunggu() to authenticated, service_role;
revoke all on function public.ta_bimbingan_rekap() from public, anon;
grant execute on function public.ta_bimbingan_rekap() to authenticated, service_role;
revoke all on function public.ta_bimbingan_sah(text,timestamp with time zone) from public, anon;
grant execute on function public.ta_bimbingan_sah(text,timestamp with time zone) to authenticated, service_role;
revoke all on function public.ta_ganti_batal_ulang(bigint,text) from public, anon;
grant execute on function public.ta_ganti_batal_ulang(bigint,text) to authenticated, service_role;
revoke all on function public.ta_ganti_pembimbing(bigint,uuid,uuid,text,text,boolean) from public, anon;
grant execute on function public.ta_ganti_pembimbing(bigint,uuid,uuid,text,text,boolean) to authenticated, service_role;
revoke all on function public.ta_ganti_terakhir(text) from public, anon, authenticated;
grant execute on function public.ta_ganti_terakhir(text) to service_role;
revoke all on function public.ta_jaga_ba() from public, anon, authenticated;
grant execute on function public.ta_jaga_ba() to service_role;
revoke all on function public.ta_jaga_kemiripan() from public, anon, authenticated;
grant execute on function public.ta_jaga_kemiripan() to service_role;
revoke all on function public.ta_jaga_urutan() from public, anon, authenticated;
grant execute on function public.ta_jaga_urutan() to service_role;
revoke all on function public.ta_kecualikan_urutan(text,text,text) from public, anon;
grant execute on function public.ta_kecualikan_urutan(text,text,text) to authenticated, service_role;
revoke all on function public.ta_kemiripan_atur(numeric) from public, anon;
grant execute on function public.ta_kemiripan_atur(numeric) to authenticated, service_role;
revoke all on function public.ta_kemiripan_batas() from public;
grant execute on function public.ta_kemiripan_batas() to anon, authenticated, service_role;
revoke all on function public.ta_kemiripan_periksa(bigint,numeric) from public, anon;
grant execute on function public.ta_kemiripan_periksa(bigint,numeric) to authenticated, service_role;
revoke all on function public.ta_kk_cocok(text,text) from public, anon;
grant execute on function public.ta_kk_cocok(text,text) to authenticated, service_role;
revoke all on function public.ta_koordinasi_catat(bigint,integer) from public, anon;
grant execute on function public.ta_koordinasi_catat(bigint,integer) to authenticated, service_role;
revoke all on function public.ta_koordinasi_siapkan(bigint) from public, anon;
grant execute on function public.ta_koordinasi_siapkan(bigint) to authenticated, service_role;
revoke all on function public.ta_lampiran_dihapus(text,bigint) from public;
grant execute on function public.ta_lampiran_dihapus(text,bigint) to anon, authenticated, service_role;
revoke all on function public.ta_lampiran_kedaluwarsa(text) from public;
grant execute on function public.ta_lampiran_kedaluwarsa(text) to anon, authenticated, service_role;
revoke all on function public.ta_lulus_pada(text) from public, anon;
grant execute on function public.ta_lulus_pada(text) to authenticated, service_role;
revoke all on function public.ta_lulus_ta(text) from public, anon;
grant execute on function public.ta_lulus_ta(text) to authenticated, service_role;
revoke all on function public.ta_metopen() from public, anon;
grant execute on function public.ta_metopen() to authenticated, service_role;
revoke all on function public.ta_mk_pilihan_galat(jsonb) from public, anon;
grant execute on function public.ta_mk_pilihan_galat(jsonb) to authenticated, service_role;
revoke all on function public.ta_nilai_hapus(bigint) from public, anon;
grant execute on function public.ta_nilai_hapus(bigint) to authenticated, service_role;
revoke all on function public.ta_nilai_hitung(bigint) from public, anon, authenticated;
grant execute on function public.ta_nilai_hitung(bigint) to service_role;
revoke all on function public.ta_nilai_rekap(bigint) from public, anon;
grant execute on function public.ta_nilai_rekap(bigint) to authenticated, service_role;
revoke all on function public.ta_nilai_simpan(bigint,jsonb,text,text,text,text) from public, anon;
grant execute on function public.ta_nilai_simpan(bigint,jsonb,text,text,text,text) to authenticated, service_role;
revoke all on function public.ta_nilai_tugas() from public, anon;
grant execute on function public.ta_nilai_tugas() to authenticated, service_role;
revoke all on function public.ta_panel_saya(bigint) from public, anon;
grant execute on function public.ta_panel_saya(bigint) to authenticated, service_role;
revoke all on function public.ta_pembimbing_nim(text) from public, anon;
grant execute on function public.ta_pembimbing_nim(text) to authenticated, service_role;
revoke all on function public.ta_penguji_lengkap(public.pengajuan_mahasiswa) from public, anon, authenticated;
grant execute on function public.ta_penguji_lengkap(public.pengajuan_mahasiswa) to service_role;
revoke all on function public.ta_periksa_berkas() from public, anon, authenticated;
grant execute on function public.ta_periksa_berkas() to service_role;
revoke all on function public.ta_periksa_bimbingan() from public, anon, authenticated;
grant execute on function public.ta_periksa_bimbingan() to service_role;
revoke all on function public.ta_periksa_kemiripan() from public, anon, authenticated;
grant execute on function public.ta_periksa_kemiripan() to service_role;
revoke all on function public.ta_peringatan_atur(integer,integer) from public, anon;
grant execute on function public.ta_peringatan_atur(integer,integer) to authenticated, service_role;
revoke all on function public.ta_peringatan_dini() from public, anon;
grant execute on function public.ta_peringatan_dini() to authenticated, service_role;
revoke all on function public.ta_revisi_selesai(bigint,boolean) from public, anon;
grant execute on function public.ta_revisi_selesai(bigint,boolean) to authenticated, service_role;
revoke all on function public.ta_rubrik_bersih(jsonb,text) from public, anon, authenticated;
grant execute on function public.ta_rubrik_bersih(jsonb,text) to service_role;
revoke all on function public.ta_rubrik_jadwal(public.jadwal_ta) from public, anon, authenticated;
grant execute on function public.ta_rubrik_jadwal(public.jadwal_ta) to service_role;
revoke all on function public.ta_rubrik_simpan(text,jsonb,numeric,numeric,numeric[],text,numeric,jsonb) from public, anon;
grant execute on function public.ta_rubrik_simpan(text,jsonb,numeric,numeric,numeric[],text,numeric,jsonb) to authenticated, service_role;
revoke all on function public.ta_siup_tandai(bigint[],boolean) from public, anon;
grant execute on function public.ta_siup_tandai(bigint[],boolean) to authenticated, service_role;
revoke all on function public.ta_syarat_bimbingan_hitung(text,text) from public, anon, authenticated;
grant execute on function public.ta_syarat_bimbingan_hitung(text,text) to service_role;
revoke all on function public.ta_syarat_urutan(text,text) from public, anon, authenticated;
grant execute on function public.ta_syarat_urutan(text,text) to service_role;
revoke all on function public.ta_tetapkan_pembimbing(bigint,uuid,uuid,text,boolean) from public, anon;
grant execute on function public.ta_tetapkan_pembimbing(bigint,uuid,uuid,text,boolean) to authenticated, service_role;
revoke all on function public.ta_tetapkan_penguji(bigint,text,text,text) from public, anon;
grant execute on function public.ta_tetapkan_penguji(bigint,text,text,text) to authenticated, service_role;
revoke all on function public.ta_tolak_nilai_riwayat() from public, anon, authenticated;
grant execute on function public.ta_tolak_nilai_riwayat() to service_role;
revoke all on function public.ta_ubah_ajukan(text,text,text,text,uuid,text,uuid) from public;
grant execute on function public.ta_ubah_ajukan(text,text,text,text,uuid,text,uuid) to anon, authenticated, service_role;
revoke all on function public.ta_ubah_batal(text,bigint) from public;
grant execute on function public.ta_ubah_batal(text,bigint) to anon, authenticated, service_role;
revoke all on function public.ta_ubah_cabut_qr(bigint,text) from public, anon, authenticated;
grant execute on function public.ta_ubah_cabut_qr(bigint,text) to service_role;
revoke all on function public.ta_ubah_daftar() from public, anon;
grant execute on function public.ta_ubah_daftar() to authenticated, service_role;
revoke all on function public.ta_ubah_isi(public.ta_ubah) from public, anon, authenticated;
grant execute on function public.ta_ubah_isi(public.ta_ubah) to service_role;
revoke all on function public.ta_ubah_judul_qr(public.ta_ubah) from public, anon, authenticated;
grant execute on function public.ta_ubah_judul_qr(public.ta_ubah) to service_role;
revoke all on function public.ta_ubah_label(text,smallint,text) from public, anon, authenticated;
grant execute on function public.ta_ubah_label(text,smallint,text) to service_role;
revoke all on function public.ta_ubah_mhs(text) from public;
grant execute on function public.ta_ubah_mhs(text) to anon, authenticated, service_role;
revoke all on function public.ta_ubah_nama(uuid) from public, anon, authenticated;
grant execute on function public.ta_ubah_nama(uuid) to service_role;
revoke all on function public.ta_ubah_pembimbing_luar(bigint,text,text,text) from public, anon;
grant execute on function public.ta_ubah_pembimbing_luar(bigint,text,text,text) to authenticated, service_role;
revoke all on function public.ta_ubah_penetapan(text) from public, anon, authenticated;
grant execute on function public.ta_ubah_penetapan(text) to service_role;
revoke all on function public.ta_ubah_putus(bigint,boolean,text,text) from public, anon;
grant execute on function public.ta_ubah_putus(bigint,boolean,text,text) to authenticated, service_role;
revoke all on function public.ta_ubah_sahkan(bigint,boolean,text) from public, anon;
grant execute on function public.ta_ubah_sahkan(bigint,boolean,text) to authenticated, service_role;
revoke all on function public.ta_ubah_tolak(public.ta_ubah,text,text) from public, anon, authenticated;
grant execute on function public.ta_ubah_tolak(public.ta_ubah,text,text) to service_role;
revoke all on function public.ta_ubah_tugas() from public, anon;
grant execute on function public.ta_ubah_tugas() to authenticated, service_role;
revoke all on function public.ta_verifikasi_mk_pilihan(bigint,boolean,text) from public, anon;
grant execute on function public.ta_verifikasi_mk_pilihan(bigint,boolean,text) to authenticated, service_role;
revoke all on function public.tanya_jawab_publik() from public;
grant execute on function public.tanya_jawab_publik() to anon, authenticated, service_role;
revoke all on function public.tim_hibah(uuid) from public, anon;
grant execute on function public.tim_hibah(uuid) to authenticated, service_role;
revoke all on function public.tinjauan_ajukan(bigint) from public, anon;
grant execute on function public.tinjauan_ajukan(bigint) to authenticated, service_role;
revoke all on function public.tinjauan_boleh(text,text,text,text) from public, anon;
grant execute on function public.tinjauan_boleh(text,text,text,text) to authenticated, service_role;
revoke all on function public.tinjauan_nilai_ada(text,text,text,text) from public, anon;
grant execute on function public.tinjauan_nilai_ada(text,text,text,text) to authenticated, service_role;
revoke all on function public.tinjauan_putuskan(bigint,text,text) from public, anon;
grant execute on function public.tinjauan_putuskan(bigint,text,text) to authenticated, service_role;
revoke all on function public.tinjauan_sasaran(text,text) from public, anon;
grant execute on function public.tinjauan_sasaran(text,text) to authenticated, service_role;
revoke all on function public.ttd_atur_simpan(integer) from public, anon;
grant execute on function public.ttd_atur_simpan(integer) to authenticated, service_role;
revoke all on function public.ttd_boleh_ajukan() from public, anon;
grant execute on function public.ttd_boleh_ajukan() to authenticated, service_role;
revoke all on function public.ttd_dokumen_ajukan(text,text,text,text) from public, anon;
grant execute on function public.ttd_dokumen_ajukan(text,text,text,text) to authenticated, service_role;
revoke all on function public.ttd_dokumen_batalkan(bigint) from public, anon;
grant execute on function public.ttd_dokumen_batalkan(bigint) to authenticated, service_role;
revoke all on function public.ttd_dokumen_dihapus(text,bigint) from public;
grant execute on function public.ttd_dokumen_dihapus(text,bigint) to anon, authenticated, service_role;
revoke all on function public.ttd_dokumen_diunduh(bigint) from public, anon;
grant execute on function public.ttd_dokumen_diunduh(bigint) to authenticated, service_role;
revoke all on function public.ttd_dokumen_hapus(bigint) from public, anon;
grant execute on function public.ttd_dokumen_hapus(bigint) to authenticated, service_role;
revoke all on function public.ttd_dokumen_kedaluwarsa(text) from public;
grant execute on function public.ttd_dokumen_kedaluwarsa(text) to anon, authenticated, service_role;
revoke all on function public.ttd_dokumen_kembalikan(bigint,text) from public, anon;
grant execute on function public.ttd_dokumen_kembalikan(bigint,text) to authenticated, service_role;
revoke all on function public.ttd_dokumen_kode(bigint) from public, anon;
grant execute on function public.ttd_dokumen_kode(bigint) to authenticated, service_role;
revoke all on function public.ttd_dokumen_mendesak(bigint) from public, anon;
grant execute on function public.ttd_dokumen_mendesak(bigint) to authenticated, service_role;
revoke all on function public.ttd_dokumen_tandai(bigint,text,integer,integer) from public, anon;
grant execute on function public.ttd_dokumen_tandai(bigint,text,integer,integer) to authenticated, service_role;
revoke all on function public.ttd_insentif(bigint) from public, anon;
grant execute on function public.ttd_insentif(bigint) to authenticated, service_role;
revoke all on function public.ttd_kabar_antrean(text,integer) from public;
grant execute on function public.ttd_kabar_antrean(text,integer) to anon, authenticated, service_role;
revoke all on function public.ttd_kabar_satu(text,bigint) from public;
grant execute on function public.ttd_kabar_satu(text,bigint) to anon, authenticated, service_role;
revoke all on function public.ttd_kabar_tandai(text,bigint,text) from public;
grant execute on function public.ttd_kabar_tandai(text,bigint,text) to anon, authenticated, service_role;
revoke all on function public.ttd_orang(uuid) from public, anon, authenticated;
grant execute on function public.ttd_orang(uuid) to service_role;
revoke all on function public.ttd_qr_cabut_insentif() from public, anon, authenticated;
grant execute on function public.ttd_qr_cabut_insentif() to service_role;
revoke all on function public.ttd_qr_cek(text) from public;
grant execute on function public.ttd_qr_cek(text) to anon, authenticated, service_role;
revoke all on function public.ttd_qr_insentif_buat(bigint,timestamp with time zone,text) from public, anon, authenticated;
grant execute on function public.ttd_qr_insentif_buat(bigint,timestamp with time zone,text) to service_role;
revoke all on function public.ttd_spesimen_catat(text,text) from public, anon;
grant execute on function public.ttd_spesimen_catat(text,text) to authenticated, service_role;
revoke all on function public.ttd_spesimen_publik(text) from public, anon;
grant execute on function public.ttd_spesimen_publik(text) to authenticated, service_role;
revoke all on function public.ubah_karya(uuid,jsonb) from public, anon;
grant execute on function public.ubah_karya(uuid,jsonb) to authenticated, service_role;
revoke all on function public.ujian_kelola() from public, anon;
grant execute on function public.ujian_kelola() to authenticated, service_role;
revoke all on function public.unsur_bukti() from public, anon;
grant execute on function public.unsur_bukti() to authenticated, service_role;
revoke all on function public.usul_lowongan(text,text,text,text,text,text,text,date,text,text,text,text) from public;
grant execute on function public.usul_lowongan(text,text,text,text,text,text,text,date,text,text,text,text) to anon, authenticated, service_role;
revoke all on function public.wali_nim(text) from public, anon;
grant execute on function public.wali_nim(text) to authenticated, service_role;
revoke all on function public.wali_riwayat_mahasiswa(text) from public, anon;
grant execute on function public.wali_riwayat_mahasiswa(text) to authenticated, service_role;
revoke all on function public.yud_cek_bukan_form(text,text) from public, anon, authenticated;
grant execute on function public.yud_cek_bukan_form(text,text) to service_role;
revoke all on function public.yud_form_boleh_simpan(public.pengajuan_mahasiswa,text) from public, anon, authenticated;
grant execute on function public.yud_form_boleh_simpan(public.pengajuan_mahasiswa,text) to service_role;
revoke all on function public.yud_fpi_boleh_baca(bigint) from public, anon;
grant execute on function public.yud_fpi_boleh_baca(bigint) to authenticated, service_role;
revoke all on function public.yud_nama_dosen(uuid) from public, anon, authenticated;
grant execute on function public.yud_nama_dosen(uuid) to service_role;
revoke all on function public.yud_penanda(uuid) from public, anon, authenticated;
grant execute on function public.yud_penanda(uuid) to service_role;
revoke all on function public.yud_peran_form(public.pengajuan_mahasiswa,text) from public, anon, authenticated;
grant execute on function public.yud_peran_form(public.pengajuan_mahasiswa,text) to service_role;
revoke all on function public.yud_ta_terakhir(text) from public, anon, authenticated;
grant execute on function public.yud_ta_terakhir(text) to service_role;
revoke all on function public.yudisium_berkas_daftar() from public;
grant execute on function public.yudisium_berkas_daftar() to anon, authenticated, service_role;
revoke all on function public.yudisium_cek_ganti(public.pengajuan_mahasiswa,text) from public, anon, authenticated;
grant execute on function public.yudisium_cek_ganti(public.pengajuan_mahasiswa,text) to service_role;
revoke all on function public.yudisium_form_catat(bigint,text,text,text) from public, anon;
grant execute on function public.yudisium_form_catat(bigint,text,text,text) to authenticated, service_role;
revoke all on function public.yudisium_form_menunggu() from public, anon;
grant execute on function public.yudisium_form_menunggu() to authenticated, service_role;
revoke all on function public.yudisium_form_setujui(bigint,text,boolean,text) from public, anon;
grant execute on function public.yudisium_form_setujui(bigint,text,boolean,text) to authenticated, service_role;
revoke all on function public.yudisium_form_siap(bigint,text) from public, anon;
grant execute on function public.yudisium_form_siap(bigint,text) to authenticated, service_role;
revoke all on function public.yudisium_form_verifikasi(text) from public;
grant execute on function public.yudisium_form_verifikasi(text) to anon, authenticated, service_role;
revoke all on function public.yudisium_foto_hardcopy(bigint,boolean) from public, anon;
grant execute on function public.yudisium_foto_hardcopy(bigint,boolean) to authenticated, service_role;
revoke all on function public.yudisium_kabar_antre(text) from public;
grant execute on function public.yudisium_kabar_antre(text) to anon, authenticated, service_role;
revoke all on function public.yudisium_kabar_terkirim(text,bigint) from public;
grant execute on function public.yudisium_kabar_terkirim(text,bigint) to anon, authenticated, service_role;
revoke all on function public.yudisium_lengkap(bigint) from public, anon, authenticated;
grant execute on function public.yudisium_lengkap(bigint) to service_role;
revoke all on function public.yudisium_periksa(bigint,boolean,text) from public, anon;
grant execute on function public.yudisium_periksa(bigint,boolean,text) to authenticated, service_role;
revoke all on function public.yudisium_periode_buka() from public;
grant execute on function public.yudisium_periode_buka() to anon, authenticated, service_role;
revoke all on function public.yudisium_pesan_tutup(public.pengajuan_mahasiswa) from public, anon, authenticated;
grant execute on function public.yudisium_pesan_tutup(public.pengajuan_mahasiswa) to service_role;
revoke all on function public.yudisium_pindah_periode(bigint,bigint) from public, anon;
grant execute on function public.yudisium_pindah_periode(bigint,bigint) to authenticated, service_role;
revoke all on function public.yudisium_salin_buang(bigint) from public, anon;
grant execute on function public.yudisium_salin_buang(bigint) to authenticated, service_role;
revoke all on function public.yudisium_salin_catat(bigint,bigint,text) from public, anon;
grant execute on function public.yudisium_salin_catat(bigint,bigint,text) to authenticated, service_role;
revoke all on function public.yudisium_salin_daftar(bigint) from public, anon;
grant execute on function public.yudisium_salin_daftar(bigint) to authenticated, service_role;
revoke all on function public.yudisium_sesudah_unggah(public.pengajuan_mahasiswa,text,bigint) from public, anon, authenticated;
grant execute on function public.yudisium_sesudah_unggah(public.pengajuan_mahasiswa,text,bigint) to service_role;
grant select, insert, update, delete, truncate, references, trigger on public.agenda_tugas to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.agenda_tugas to service_role;
grant select, insert, update, delete, truncate, references, trigger on public.ajuan_bkd to anon;
grant select, insert, update, delete, truncate, references, trigger on public.ajuan_bkd to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.ajuan_bkd to service_role;
grant select, insert, update, delete, truncate, references, trigger on public.ajuan_hapus to anon;
grant select, insert, update, delete, truncate, references, trigger on public.ajuan_hapus to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.ajuan_hapus to service_role;
grant select, insert, update, delete, truncate, references, trigger on public.ajuan_prestasi to anon;
grant select, insert, update, delete, truncate, references, trigger on public.ajuan_prestasi to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.ajuan_prestasi to service_role;
grant select, insert, update, delete, truncate, references, trigger on public.ajuan_ubah to anon;
grant select, insert, update, delete, truncate, references, trigger on public.ajuan_ubah to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.ajuan_ubah to service_role;
grant select, insert, update, delete, truncate, references, trigger on public.ami_temuan to anon;
grant select, insert, update, delete, truncate, references, trigger on public.ami_temuan to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.ami_temuan to service_role;
grant select, insert, update, delete, truncate, references, trigger on public.asisten_lamaran to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.asisten_lamaran to service_role;
grant select, insert, update, delete, truncate, references, trigger on public.asisten_rekrutmen to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.asisten_rekrutmen to service_role;
grant select, insert, update, delete, truncate, references, trigger on public.berhalangan_konfirmasi to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.berhalangan_konfirmasi to service_role;
grant select, insert, update, delete, truncate, references, trigger on public.berkas_buang_antre to service_role;
grant select, insert, update, delete, truncate, references, trigger on public.butir_bukti to anon;
grant select, insert, update, delete, truncate, references, trigger on public.butir_bukti to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.butir_bukti to service_role;
grant select, insert, update, delete, truncate, references, trigger on public.cpl_berkas to anon;
grant select, insert, update, delete, truncate, references, trigger on public.cpl_berkas to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.cpl_berkas to service_role;
grant select, insert, update, delete, truncate, references, trigger on public.cpl_kelas to anon;
grant select, insert, update, delete, truncate, references, trigger on public.cpl_kelas to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.cpl_kelas to service_role;
grant select, insert, update, delete, truncate, references, trigger on public.cpl_ringkasan to anon;
grant select, insert, update, delete, truncate, references, trigger on public.cpl_ringkasan to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.cpl_ringkasan to service_role;
grant select, insert, update, delete, truncate, references, trigger on public.dokumen to anon;
grant select, insert, update, delete, truncate, references, trigger on public.dokumen to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.dokumen to service_role;
grant select, insert, update, delete, truncate, references, trigger on public.dosen to anon;
grant select, insert, update, delete, truncate, references, trigger on public.dosen to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.dosen to service_role;
grant select, insert, update, delete, truncate, references, trigger on public.dosen_ampu_ts to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.dosen_ampu_ts to service_role;
grant select, insert, update, delete, truncate, references, trigger on public.dosen_berhalangan to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.dosen_berhalangan to service_role;
grant select, insert, update, delete, truncate, references, trigger on public.dosen_berhalangan_rentang to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.dosen_berhalangan_rentang to service_role;
grant select, insert, update, delete, truncate, references, trigger on public.dosen_berhalangan_tgl to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.dosen_berhalangan_tgl to service_role;
grant select, insert, update, delete, truncate, references, trigger on public.evaluasi_mk to anon;
grant select, insert, update, delete, truncate, references, trigger on public.evaluasi_mk to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.evaluasi_mk to service_role;
grant select, insert, update, delete, truncate, references, trigger on public.evaluasi_tindak to anon;
grant select, insert, update, delete, truncate, references, trigger on public.evaluasi_tindak to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.evaluasi_tindak to service_role;
grant select, insert, update, delete, truncate, references, trigger on public.galat_halaman to service_role;
grant select, insert, update, delete, truncate, references, trigger on public.hari_libur to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.hari_libur to service_role;
grant select, insert, update, delete, truncate, references, trigger on public.hibah_ajuan to anon;
grant select, insert, update, delete, truncate, references, trigger on public.hibah_ajuan to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.hibah_ajuan to service_role;
grant select, insert, update, delete, truncate, references, trigger on public.hibah_panggilan to anon;
grant select, insert, update, delete, truncate, references, trigger on public.hibah_panggilan to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.hibah_panggilan to service_role;
grant select, insert, update, delete, truncate, references, trigger on public.hibah_tim to anon;
grant select, insert, update, delete, truncate, references, trigger on public.hibah_tim to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.hibah_tim to service_role;
grant select, truncate, references, trigger on public.insentif_pengajuan to anon;
grant select, truncate, references, trigger on public.insentif_pengajuan to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.insentif_pengajuan to service_role;
grant select, truncate, references, trigger on public.insentif_publikasi to anon;
grant select, truncate, references, trigger on public.insentif_publikasi to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.insentif_publikasi to service_role;
grant select, insert, update, delete, truncate, references, trigger on public.jadwal_hari to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.jadwal_hari to service_role;
grant select, insert, update, delete, truncate, references, trigger on public.jadwal_kuliah to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.jadwal_kuliah to service_role;
grant select, insert, update, delete, truncate, references, trigger on public.jadwal_kuliah_sah to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.jadwal_kuliah_sah to service_role;
grant select, insert, update, delete, truncate, references, trigger on public.jadwal_slot to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.jadwal_slot to service_role;
grant select, insert, update, delete, truncate, references, trigger on public.jadwal_ta to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.jadwal_ta to service_role;
grant select, references, trigger on public.jejak to anon;
grant select, references, trigger on public.jejak to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.jejak to service_role;
grant select, insert, update, delete, truncate, references, trigger on public.kabar_kegiatan to anon;
grant select, insert, update, delete, truncate, references, trigger on public.kabar_kegiatan to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.kabar_kegiatan to service_role;
grant select, insert, update, delete, truncate, references, trigger on public.kalender_akademik to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.kalender_akademik to service_role;
grant select, insert, update, delete, truncate, references, trigger on public.karya to anon;
grant select, insert, update, delete, truncate, references, trigger on public.karya to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.karya to service_role;
grant select, insert, update, delete, truncate, references, trigger on public.karya_bukti to anon;
grant select, insert, update, delete, truncate, references, trigger on public.karya_bukti to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.karya_bukti to service_role;
grant select, insert, update, delete, truncate, references, trigger on public.karya_mahasiswa to anon;
grant select, insert, update, delete, truncate, references, trigger on public.karya_mahasiswa to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.karya_mahasiswa to service_role;
grant select, insert, update, delete, truncate, references, trigger on public.karya_mitra to anon;
grant select, insert, update, delete, truncate, references, trigger on public.karya_mitra to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.karya_mitra to service_role;
grant select, insert, update, delete, truncate, references, trigger on public.karya_penulis to anon;
grant select, insert, update, delete, truncate, references, trigger on public.karya_penulis to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.karya_penulis to service_role;
grant select, insert, update, delete, truncate, references, trigger on public.karya_sitasi to anon;
grant select, insert, update, delete, truncate, references, trigger on public.karya_sitasi to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.karya_sitasi to service_role;
grant select, insert, update, delete, truncate, references, trigger on public.kegiatan to anon;
grant select, insert, update, delete, truncate, references, trigger on public.kegiatan to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.kegiatan to service_role;
grant select, insert, update, delete, truncate, references, trigger on public.kegiatan_dosen to anon;
grant select, insert, update, delete, truncate, references, trigger on public.kegiatan_dosen to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.kegiatan_dosen to service_role;
grant select, insert, update, delete, truncate, references, trigger on public.kelas_batal to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.kelas_batal to service_role;
grant select, insert, update, delete, truncate, references, trigger on public.kelas_dosen to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.kelas_dosen to service_role;
grant select, insert, update, delete, truncate, references, trigger on public.kelas_kuliah to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.kelas_kuliah to service_role;
grant select, insert, update, delete, truncate, references, trigger on public.kelas_pertemuan to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.kelas_pertemuan to service_role;
grant select, insert, update, delete, truncate, references, trigger on public.koordinator to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.koordinator to service_role;
grant select, references, trigger on public.kp_bimbingan to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.kp_bimbingan to service_role;
grant select, references, trigger on public.kp_dispensasi to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.kp_dispensasi to service_role;
grant select, insert, update, delete, truncate, references, trigger on public.kp_instansi_keputusan to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.kp_instansi_keputusan to service_role;
grant select, truncate, references, trigger on public.kp_kuota to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.kp_kuota to service_role;
grant select, references, trigger on public.kp_seminar to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.kp_seminar to service_role;
grant select, truncate, references, trigger on public.kp_tolak_instansi to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.kp_tolak_instansi to service_role;
grant select, insert, update, delete, truncate, references, trigger on public.kunjungan_publik to service_role;
grant select, insert, update, delete, truncate, references, trigger on public.lab_alat to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.lab_alat to service_role;
grant select, insert, update, delete, truncate, references, trigger on public.lab_induksi_k3 to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.lab_induksi_k3 to service_role;
grant select, insert, update, delete, truncate, references, trigger on public.lab_klien to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.lab_klien to service_role;
grant select, insert, update, delete, truncate, references, trigger on public.lab_layanan to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.lab_layanan to service_role;
grant select, insert, update, delete, truncate, references, trigger on public.lab_perawatan to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.lab_perawatan to service_role;
grant select, update, references, trigger on public.lab_permintaan to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.lab_permintaan to service_role;
grant select, insert, update, delete, truncate, references, trigger on public.lab_pinjam to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.lab_pinjam to service_role;
grant select, insert, update, delete, truncate, references, trigger on public.lab_sertifikat to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.lab_sertifikat to service_role;
grant select, insert, update, delete, truncate, references, trigger on public.laboratorium to anon;
grant select, insert, update, delete, truncate, references, trigger on public.laboratorium to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.laboratorium to service_role;
grant select, truncate, references, trigger on public.laporan_semester to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.laporan_semester to service_role;
grant select, insert, update, delete, truncate, references, trigger on public.layanan_kunci to service_role;
grant select, insert, update, delete, truncate, references, trigger on public.layanan_nilai to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.layanan_nilai to service_role;
grant select, insert, update, delete, truncate, references, trigger on public.led_narasi to anon;
grant select, insert, update, delete, truncate, references, trigger on public.led_narasi to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.led_narasi to service_role;
grant select, insert, update, delete, truncate, references, trigger on public.led_penugasan to anon;
grant select, insert, update, delete, truncate, references, trigger on public.led_penugasan to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.led_penugasan to service_role;
grant select, insert, update, delete, truncate, references, trigger on public.led_tim to anon;
grant select, insert, update, delete, truncate, references, trigger on public.led_tim to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.led_tim to service_role;
grant select, insert, update, delete, truncate, references, trigger on public.lkps_bimbingan_utama to anon;
grant select, insert, update, delete, truncate, references, trigger on public.lkps_bimbingan_utama to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.lkps_bimbingan_utama to service_role;
grant select, insert, update, delete, truncate, references, trigger on public.lkps_bkd to anon;
grant select, insert, update, delete, truncate, references, trigger on public.lkps_bkd to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.lkps_bkd to service_role;
grant select, insert, update, delete, truncate, references, trigger on public.lkps_bukti to anon;
grant select, insert, update, delete, truncate, references, trigger on public.lkps_bukti to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.lkps_bukti to service_role;
grant select, insert, update, delete, truncate, references, trigger on public.lkps_dokumen_k3l to anon;
grant select, insert, update, delete, truncate, references, trigger on public.lkps_dokumen_k3l to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.lkps_dokumen_k3l to service_role;
grant select, insert, update, delete, truncate, references, trigger on public.lkps_fasilitas_k3l to anon;
grant select, insert, update, delete, truncate, references, trigger on public.lkps_fasilitas_k3l to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.lkps_fasilitas_k3l to service_role;
grant select, insert, update, delete, truncate, references, trigger on public.lkps_kepuasan_pengguna to anon;
grant select, insert, update, delete, truncate, references, trigger on public.lkps_kepuasan_pengguna to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.lkps_kepuasan_pengguna to service_role;
grant select, insert, update, delete, truncate, references, trigger on public.lkps_kerjasama to anon;
grant select, insert, update, delete, truncate, references, trigger on public.lkps_kerjasama to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.lkps_kerjasama to service_role;
grant select, insert, update, delete, truncate, references, trigger on public.lkps_keuangan to anon;
grant select, insert, update, delete, truncate, references, trigger on public.lkps_keuangan to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.lkps_keuangan to service_role;
grant select, insert, update, delete, truncate, references, trigger on public.lkps_kohort_lulusan to anon;
grant select, insert, update, delete, truncate, references, trigger on public.lkps_kohort_lulusan to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.lkps_kohort_lulusan to service_role;
grant select, insert, update, delete, truncate, references, trigger on public.lkps_luaran_mahasiswa to anon;
grant select, insert, update, delete, truncate, references, trigger on public.lkps_luaran_mahasiswa to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.lkps_luaran_mahasiswa to service_role;
grant select, insert, update, delete, truncate, references, trigger on public.lkps_mahasiswa_angkatan to anon;
grant select, insert, update, delete, truncate, references, trigger on public.lkps_mahasiswa_angkatan to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.lkps_mahasiswa_angkatan to service_role;
grant select, insert, update, delete, truncate, references, trigger on public.lkps_mahasiswa_ta to anon;
grant select, insert, update, delete, truncate, references, trigger on public.lkps_mahasiswa_ta to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.lkps_mahasiswa_ta to service_role;
grant select, insert, update, delete, truncate, references, trigger on public.lkps_penggunaan_dana to anon;
grant select, insert, update, delete, truncate, references, trigger on public.lkps_penggunaan_dana to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.lkps_penggunaan_dana to service_role;
grant select, insert, update, delete, truncate, references, trigger on public.lkps_peta_jalan to anon;
grant select, insert, update, delete, truncate, references, trigger on public.lkps_peta_jalan to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.lkps_peta_jalan to service_role;
grant select, insert, update, delete, truncate, references, trigger on public.lkps_prasarana to anon;
grant select, insert, update, delete, truncate, references, trigger on public.lkps_prasarana to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.lkps_prasarana to service_role;
grant select, insert, update, delete, truncate, references, trigger on public.lkps_prestasi_mahasiswa to anon;
grant select, insert, update, delete, truncate, references, trigger on public.lkps_prestasi_mahasiswa to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.lkps_prestasi_mahasiswa to service_role;
grant select, insert, update, delete, truncate, references, trigger on public.lkps_prodi_upps to anon;
grant select, insert, update, delete, truncate, references, trigger on public.lkps_prodi_upps to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.lkps_prodi_upps to service_role;
grant select, insert, update, delete, truncate, references, trigger on public.lkps_publikasi_mahasiswa to anon;
grant select, insert, update, delete, truncate, references, trigger on public.lkps_publikasi_mahasiswa to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.lkps_publikasi_mahasiswa to service_role;
grant select, insert, update, delete, truncate, references, trigger on public.lkps_sarana_standar to anon;
grant select, insert, update, delete, truncate, references, trigger on public.lkps_sarana_standar to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.lkps_sarana_standar to service_role;
grant select, insert, update, delete, truncate, references, trigger on public.lkps_spmi_ppepp to anon;
grant select, insert, update, delete, truncate, references, trigger on public.lkps_spmi_ppepp to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.lkps_spmi_ppepp to service_role;
grant select, insert, update, delete, truncate, references, trigger on public.lkps_target_kinerja to anon;
grant select, insert, update, delete, truncate, references, trigger on public.lkps_target_kinerja to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.lkps_target_kinerja to service_role;
grant select, insert, update, delete, truncate, references, trigger on public.lkps_tendik to anon;
grant select, insert, update, delete, truncate, references, trigger on public.lkps_tendik to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.lkps_tendik to service_role;
grant select, insert, update, delete, truncate, references, trigger on public.lkps_tracer_lulusan to anon;
grant select, insert, update, delete, truncate, references, trigger on public.lkps_tracer_lulusan to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.lkps_tracer_lulusan to service_role;
grant select, insert, update, delete, truncate, references, trigger on public.lkps_vmts to anon;
grant select, insert, update, delete, truncate, references, trigger on public.lkps_vmts to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.lkps_vmts to service_role;
grant select, insert, update, delete, truncate, references, trigger on public.lowongan to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.lowongan to service_role;
grant select, references, trigger on public.mahasiswa to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.mahasiswa to service_role;
grant select, references, trigger on public.mahasiswa_semester to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.mahasiswa_semester to service_role;
grant select, insert, update, delete, truncate, references, trigger on public.masukan_mahasiswa to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.masukan_mahasiswa to service_role;
grant select, references, trigger on public.mhs_ajakan_terkirim to anon;
grant select, references, trigger on public.mhs_ajakan_terkirim to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.mhs_ajakan_terkirim to service_role;
grant select, insert, update, delete, truncate, references, trigger on public.mhs_email_alt to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.mhs_email_alt to service_role;
grant select, insert, update, delete, truncate, references, trigger on public.mhs_email_alt_riwayat to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.mhs_email_alt_riwayat to service_role;
grant select, insert, update, delete, truncate, references, trigger on public.mhs_kabar_antre to service_role;
grant select, insert, update, delete, truncate, references, trigger on public.mk_koordinator_semester to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.mk_koordinator_semester to service_role;
grant select, truncate, references, trigger on public.mk_padanan_sah to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.mk_padanan_sah to service_role;
grant select, truncate, references, trigger on public.mk_padanan_sah_log to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.mk_padanan_sah_log to service_role;
grant select, insert, update, delete, truncate, references, trigger on public.mk_rps to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.mk_rps to service_role;
grant select, truncate, references, trigger on public.mk_rps_pengesahan to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.mk_rps_pengesahan to service_role;
grant select, truncate, references, trigger on public.mk_rps_review to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.mk_rps_review to service_role;
grant select, insert, update, delete, truncate, references, trigger on public.mk_rps_riwayat to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.mk_rps_riwayat to service_role;
grant select, insert, update, truncate, references, trigger on public.mk_rps_tinjauan to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.mk_rps_tinjauan to service_role;
grant select, truncate, references, trigger on public.mk_rps_tinjauan_log to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.mk_rps_tinjauan_log to service_role;
grant select, truncate, references, trigger on public.mk_rps_ttd to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.mk_rps_ttd to service_role;
grant select, truncate, references, trigger on public.mk_silabus to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.mk_silabus to service_role;
grant select, truncate, references, trigger on public.mk_silabus_log to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.mk_silabus_log to service_role;
grant select, insert, update, delete, truncate, references, trigger on public.mk_struktur to anon;
grant select, insert, update, delete, truncate, references, trigger on public.mk_struktur to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.mk_struktur to service_role;
grant select, insert, update, delete, truncate, references, trigger on public.mk_struktur_riwayat to anon;
grant select, insert, update, delete, truncate, references, trigger on public.mk_struktur_riwayat to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.mk_struktur_riwayat to service_role;
grant select, insert, update, delete, truncate, references, trigger on public.pemakaian_halaman to service_role;
grant select, insert, update, delete, truncate, references, trigger on public.pemakaian_harian to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.pemakaian_harian to service_role;
grant select, insert, update, delete, truncate, references, trigger on public.pemangku to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.pemangku to service_role;
grant select, insert, update, delete, truncate, references, trigger on public.pemangku_masukan to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.pemangku_masukan to service_role;
grant select, truncate, references, trigger on public.pengajuan_berkas to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.pengajuan_berkas to service_role;
grant select, truncate, references, trigger on public.pengajuan_mahasiswa to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.pengajuan_mahasiswa to service_role;
grant select, truncate, references, trigger on public.pengajuan_riwayat to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.pengajuan_riwayat to service_role;
grant select, insert, update, delete, truncate, references, trigger on public.pengajuan_token_lain to service_role;
grant select, insert, update, delete, truncate, references, trigger on public.pengaturan to anon;
grant select, insert, update, delete, truncate, references, trigger on public.pengaturan to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.pengaturan to service_role;
grant select, insert, update, delete, truncate, references, trigger on public.pengelola_prodi to anon;
grant select, insert, update, delete, truncate, references, trigger on public.pengelola_prodi to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.pengelola_prodi to service_role;
grant select, insert, update, delete, truncate, references, trigger on public.pengumuman_mahasiswa to anon;
grant select, insert, update, delete, truncate, references, trigger on public.pengumuman_mahasiswa to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.pengumuman_mahasiswa to service_role;
grant select, references, trigger on public.peringatan_keamanan to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.peringatan_keamanan to service_role;
grant select, insert, delete, references, trigger on public.perwalian_catatan to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.perwalian_catatan to service_role;
grant select, insert, update, delete, truncate, references, trigger on public.pintasan_saya to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.pintasan_saya to service_role;
grant select, insert, update, delete, truncate, references, trigger on public.portofolio_berkas to anon;
grant select, insert, update, delete, truncate, references, trigger on public.portofolio_berkas to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.portofolio_berkas to service_role;
grant select, insert, update, delete, truncate, references, trigger on public.potret_skor to anon;
grant select, insert, update, delete, truncate, references, trigger on public.potret_skor to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.potret_skor to service_role;
grant select, insert, update, delete, truncate, references, trigger on public.profil_prodi to anon;
grant select, insert, update, delete, truncate, references, trigger on public.profil_prodi to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.profil_prodi to service_role;
grant insert, update, delete, truncate, references, trigger on public.rapat to anon;
grant insert, update, delete, truncate, references, trigger on public.rapat to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.rapat to service_role;
grant select, insert, update, delete, truncate, references, trigger on public.rapat_peserta to anon;
grant select, insert, update, delete, truncate, references, trigger on public.rapat_peserta to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.rapat_peserta to service_role;
grant select, insert, update, delete, truncate, references, trigger on public.rapat_tindak to anon;
grant select, insert, update, delete, truncate, references, trigger on public.rapat_tindak to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.rapat_tindak to service_role;
grant select, insert, update, delete, truncate, references, trigger on public.ref_bidang_keahlian to anon;
grant select, insert, update, delete, truncate, references, trigger on public.ref_bidang_keahlian to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.ref_bidang_keahlian to service_role;
grant select, insert, update, delete, truncate, references, trigger on public.ref_cpl to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.ref_cpl to service_role;
grant select, insert, update, delete, truncate, references, trigger on public.ref_cpl_korelasi to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.ref_cpl_korelasi to service_role;
grant select, insert, update, delete, truncate, references, trigger on public.ref_kata_visi to anon;
grant select, insert, update, delete, truncate, references, trigger on public.ref_kata_visi to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.ref_kata_visi to service_role;
grant select, insert, update, delete, truncate, references, trigger on public.ref_kategori_publikasi to anon;
grant select, insert, update, delete, truncate, references, trigger on public.ref_kategori_publikasi to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.ref_kategori_publikasi to service_role;
grant select, insert, update, delete, truncate, references, trigger on public.ref_kelompok_dana to anon;
grant select, insert, update, delete, truncate, references, trigger on public.ref_kelompok_dana to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.ref_kelompok_dana to service_role;
grant select, insert, update, delete, truncate, references, trigger on public.ref_mata_kuliah to anon;
grant select, insert, update, delete, truncate, references, trigger on public.ref_mata_kuliah to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.ref_mata_kuliah to service_role;
grant select, insert, update, delete, truncate, references, trigger on public.ref_mk_cpl to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.ref_mk_cpl to service_role;
grant select, insert, update, delete, truncate, references, trigger on public.ref_mk_padanan to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.ref_mk_padanan to service_role;
grant select, insert, update, delete, truncate, references, trigger on public.ref_profil_lulusan to anon;
grant select, insert, update, delete, truncate, references, trigger on public.ref_profil_lulusan to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.ref_profil_lulusan to service_role;
grant select, insert, update, delete, truncate, references, trigger on public.ref_skema_dana to anon;
grant select, insert, update, delete, truncate, references, trigger on public.ref_skema_dana to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.ref_skema_dana to service_role;
grant select, insert, update, delete, truncate, references, trigger on public.ref_tema_peta_jalan to anon;
grant select, insert, update, delete, truncate, references, trigger on public.ref_tema_peta_jalan to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.ref_tema_peta_jalan to service_role;
grant select, insert, update, delete, truncate, references, trigger on public.ref_topik_keahlian to anon;
grant select, insert, update, delete, truncate, references, trigger on public.ref_topik_keahlian to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.ref_topik_keahlian to service_role;
grant select, insert, update, delete, truncate, references, trigger on public.sdm_rencana to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.sdm_rencana to service_role;
grant select on public.sidik_pdf to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.sidik_pdf to service_role;
grant select, truncate, references, trigger on public.soal_validasi to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.soal_validasi to service_role;
grant select, insert, update, delete, truncate, references, trigger on public.spmi_capaian to anon;
grant select, insert, update, delete, truncate, references, trigger on public.spmi_capaian to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.spmi_capaian to service_role;
grant select, insert, update, delete, truncate, references, trigger on public.spmi_standar to anon;
grant select, insert, update, delete, truncate, references, trigger on public.spmi_standar to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.spmi_standar to service_role;
grant select, insert, update, delete, truncate, references, trigger on public.spmi_standar_revisi to anon;
grant select, insert, update, delete, truncate, references, trigger on public.spmi_standar_revisi to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.spmi_standar_revisi to service_role;
grant select, insert, update, delete, truncate, references, trigger on public.status_sistem to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.status_sistem to service_role;
grant select, insert, update, delete, truncate, references, trigger on public.surat to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.surat to service_role;
grant select, insert, update, delete, truncate, references, trigger on public.surat_jejak to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.surat_jejak to service_role;
grant select, insert, update, delete, truncate, references, trigger on public.surat_jenis to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.surat_jenis to service_role;
grant select, insert, update, delete, truncate, references, trigger on public.surat_kabar to service_role;
grant select, insert, update, delete, truncate, references, trigger on public.surat_nomor_urut to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.surat_nomor_urut to service_role;
grant select, insert, update, delete, truncate, references, trigger on public.survei to anon;
grant select, insert, update, delete, truncate, references, trigger on public.survei to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.survei to service_role;
grant select, insert, update, delete, truncate, references, trigger on public.survei_jawaban to anon;
grant select, insert, update, delete, truncate, references, trigger on public.survei_jawaban to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.survei_jawaban to service_role;
grant select, references, trigger on public.ta_arsip to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.ta_arsip to service_role;
grant select, insert, update, references, trigger on public.ta_berkas to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.ta_berkas to service_role;
grant select, references, trigger on public.ta_bimbingan to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.ta_bimbingan to service_role;
grant select, references, trigger on public.ta_kecuali_urutan to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.ta_kecuali_urutan to service_role;
grant select, truncate, references, trigger on public.ta_kk_dekat to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.ta_kk_dekat to service_role;
grant select, truncate, references, trigger on public.ta_kuota to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.ta_kuota to service_role;
grant select, references, trigger on public.ta_nilai to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.ta_nilai to service_role;
grant select, references, trigger on public.ta_pengingat_terkirim to anon;
grant select, references, trigger on public.ta_pengingat_terkirim to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.ta_pengingat_terkirim to service_role;
grant select, references, trigger on public.ta_rubrik to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.ta_rubrik to service_role;
grant select, update, references, trigger on public.ta_syarat_bimbingan to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.ta_syarat_bimbingan to service_role;
grant select, insert, update, delete, truncate, references, trigger on public.ta_ubah to service_role;
grant select, insert, update, delete, truncate, references, trigger on public.ta_ubah_ttd to service_role;
grant select, insert, update, delete, truncate, references, trigger on public.tanya_jawab to anon;
grant select, insert, update, delete, truncate, references, trigger on public.tanya_jawab to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.tanya_jawab to service_role;
grant select, insert, update, delete, truncate, references, trigger on public.target_baku to anon;
grant select, insert, update, delete, truncate, references, trigger on public.target_baku to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.target_baku to service_role;
grant select, insert, update, delete, truncate, references, trigger on public.target_dosen to anon;
grant select, insert, update, delete, truncate, references, trigger on public.target_dosen to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.target_dosen to service_role;
grant select, insert, update, delete, truncate, references, trigger on public.tautan_ami to anon;
grant select, insert, update, delete, truncate, references, trigger on public.tautan_ami to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.tautan_ami to service_role;
grant select, insert, update, delete, truncate, references, trigger on public.templat_email to anon;
grant select, insert, update, delete, truncate, references, trigger on public.templat_email to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.templat_email to service_role;
grant select, insert, update, delete, truncate, references, trigger on public.testimoni to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.testimoni to service_role;
grant select on public.ttd_dokumen to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.ttd_dokumen to service_role;
grant select on public.ttd_qr to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.ttd_qr to service_role;
grant select on public.ttd_spesimen to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.ttd_spesimen to service_role;
grant select, insert, update, delete, truncate, references, trigger on public.ujian_jadwal to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.ujian_jadwal to service_role;
grant select, insert, update, delete, truncate, references, trigger on public.ujian_pengawas to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.ujian_pengawas to service_role;
grant select, insert, update, delete, truncate, references, trigger on public.v_mahasiswa_terlibat to anon;
grant select, insert, update, delete, truncate, references, trigger on public.v_mahasiswa_terlibat to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.v_mahasiswa_terlibat to service_role;
grant select, insert, update, delete, truncate, references, trigger on public.v_mitra to anon;
grant select, insert, update, delete, truncate, references, trigger on public.v_mitra to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.v_mitra to service_role;
grant select, insert, update, delete, truncate, references, trigger on public.v_penulis_utama to anon;
grant select, insert, update, delete, truncate, references, trigger on public.v_penulis_utama to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.v_penulis_utama to service_role;
grant select, insert, update, delete, truncate, references, trigger on public.v_rekap_karya to anon;
grant select, insert, update, delete, truncate, references, trigger on public.v_rekap_karya to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.v_rekap_karya to service_role;
grant select, insert, update, delete, truncate, references, trigger on public.v_rekap_skema to anon;
grant select, insert, update, delete, truncate, references, trigger on public.v_rekap_skema to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.v_rekap_skema to service_role;
grant select, insert, update, delete, truncate, references, trigger on public.yudisium_berkas to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.yudisium_berkas to service_role;
grant select, insert, update, delete, truncate, references, trigger on public.yudisium_kabar to service_role;
grant select, insert, update on public.yudisium_periode to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.yudisium_periode to service_role;
grant select on public.yudisium_salinan to authenticated;
grant select, insert, update, delete, truncate, references, trigger on public.yudisium_salinan to service_role;
grant usage, select, update on sequence public.agenda_tugas_id_seq to anon;
grant usage, select, update on sequence public.agenda_tugas_id_seq to authenticated;
grant usage, select, update on sequence public.agenda_tugas_id_seq to service_role;
grant usage, select, update on sequence public.ajuan_bkd_id_seq to anon;
grant usage, select, update on sequence public.ajuan_bkd_id_seq to authenticated;
grant usage, select, update on sequence public.ajuan_bkd_id_seq to service_role;
grant usage, select, update on sequence public.ajuan_hapus_id_seq to anon;
grant usage, select, update on sequence public.ajuan_hapus_id_seq to authenticated;
grant usage, select, update on sequence public.ajuan_hapus_id_seq to service_role;
grant usage, select, update on sequence public.ajuan_prestasi_id_seq to anon;
grant usage, select, update on sequence public.ajuan_prestasi_id_seq to authenticated;
grant usage, select, update on sequence public.ajuan_prestasi_id_seq to service_role;
grant usage, select, update on sequence public.ajuan_ubah_id_seq to anon;
grant usage, select, update on sequence public.ajuan_ubah_id_seq to authenticated;
grant usage, select, update on sequence public.ajuan_ubah_id_seq to service_role;
grant usage, select, update on sequence public.ami_temuan_id_seq to anon;
grant usage, select, update on sequence public.ami_temuan_id_seq to authenticated;
grant usage, select, update on sequence public.ami_temuan_id_seq to service_role;
grant usage, select, update on sequence public.asisten_lamaran_id_seq to anon;
grant usage, select, update on sequence public.asisten_lamaran_id_seq to authenticated;
grant usage, select, update on sequence public.asisten_lamaran_id_seq to service_role;
grant usage, select, update on sequence public.asisten_rekrutmen_id_seq to anon;
grant usage, select, update on sequence public.asisten_rekrutmen_id_seq to authenticated;
grant usage, select, update on sequence public.asisten_rekrutmen_id_seq to service_role;
grant usage, select, update on sequence public.berkas_buang_antre_id_seq to anon;
grant usage, select, update on sequence public.berkas_buang_antre_id_seq to authenticated;
grant usage, select, update on sequence public.berkas_buang_antre_id_seq to service_role;
grant usage, select, update on sequence public.butir_bukti_id_seq to anon;
grant usage, select, update on sequence public.butir_bukti_id_seq to authenticated;
grant usage, select, update on sequence public.butir_bukti_id_seq to service_role;
grant usage, select, update on sequence public.cpl_berkas_id_seq to anon;
grant usage, select, update on sequence public.cpl_berkas_id_seq to authenticated;
grant usage, select, update on sequence public.cpl_berkas_id_seq to service_role;
grant usage, select, update on sequence public.cpl_kelas_id_seq to anon;
grant usage, select, update on sequence public.cpl_kelas_id_seq to authenticated;
grant usage, select, update on sequence public.cpl_kelas_id_seq to service_role;
grant usage, select, update on sequence public.cpl_ringkasan_id_seq to anon;
grant usage, select, update on sequence public.cpl_ringkasan_id_seq to authenticated;
grant usage, select, update on sequence public.cpl_ringkasan_id_seq to service_role;
grant usage, select, update on sequence public.dokumen_id_seq to anon;
grant usage, select, update on sequence public.dokumen_id_seq to authenticated;
grant usage, select, update on sequence public.dokumen_id_seq to service_role;
grant usage, select, update on sequence public.dosen_berhalangan_id_seq to anon;
grant usage, select, update on sequence public.dosen_berhalangan_id_seq to authenticated;
grant usage, select, update on sequence public.dosen_berhalangan_id_seq to service_role;
grant usage, select, update on sequence public.dosen_berhalangan_rentang_id_seq to anon;
grant usage, select, update on sequence public.dosen_berhalangan_rentang_id_seq to authenticated;
grant usage, select, update on sequence public.dosen_berhalangan_rentang_id_seq to service_role;
grant usage, select, update on sequence public.dosen_berhalangan_tgl_id_seq to anon;
grant usage, select, update on sequence public.dosen_berhalangan_tgl_id_seq to authenticated;
grant usage, select, update on sequence public.dosen_berhalangan_tgl_id_seq to service_role;
grant usage, select, update on sequence public.evaluasi_mk_id_seq to anon;
grant usage, select, update on sequence public.evaluasi_mk_id_seq to authenticated;
grant usage, select, update on sequence public.evaluasi_mk_id_seq to service_role;
grant usage, select, update on sequence public.evaluasi_tindak_id_seq to anon;
grant usage, select, update on sequence public.evaluasi_tindak_id_seq to authenticated;
grant usage, select, update on sequence public.evaluasi_tindak_id_seq to service_role;
grant usage, select, update on sequence public.galat_halaman_id_seq to anon;
grant usage, select, update on sequence public.galat_halaman_id_seq to authenticated;
grant usage, select, update on sequence public.galat_halaman_id_seq to service_role;
grant usage, select, update on sequence public.hibah_panggilan_id_seq to anon;
grant usage, select, update on sequence public.hibah_panggilan_id_seq to authenticated;
grant usage, select, update on sequence public.hibah_panggilan_id_seq to service_role;
grant usage, select, update on sequence public.insentif_pengajuan_id_seq to anon;
grant usage, select, update on sequence public.insentif_pengajuan_id_seq to authenticated;
grant usage, select, update on sequence public.insentif_pengajuan_id_seq to service_role;
grant usage, select, update on sequence public.insentif_publikasi_id_seq to anon;
grant usage, select, update on sequence public.insentif_publikasi_id_seq to authenticated;
grant usage, select, update on sequence public.insentif_publikasi_id_seq to service_role;
grant usage, select, update on sequence public.jadwal_slot_id_seq to anon;
grant usage, select, update on sequence public.jadwal_slot_id_seq to authenticated;
grant usage, select, update on sequence public.jadwal_slot_id_seq to service_role;
grant usage, select, update on sequence public.jadwal_ta_id_seq to anon;
grant usage, select, update on sequence public.jadwal_ta_id_seq to authenticated;
grant usage, select, update on sequence public.jadwal_ta_id_seq to service_role;
grant usage, select, update on sequence public.jejak_id_seq to anon;
grant usage, select, update on sequence public.jejak_id_seq to authenticated;
grant usage, select, update on sequence public.jejak_id_seq to service_role;
grant usage, select, update on sequence public.kabar_kegiatan_id_seq to anon;
grant usage, select, update on sequence public.kabar_kegiatan_id_seq to authenticated;
grant usage, select, update on sequence public.kabar_kegiatan_id_seq to service_role;
grant usage, select, update on sequence public.kalender_akademik_id_seq to anon;
grant usage, select, update on sequence public.kalender_akademik_id_seq to authenticated;
grant usage, select, update on sequence public.kalender_akademik_id_seq to service_role;
grant usage, select, update on sequence public.karya_bukti_id_seq to anon;
grant usage, select, update on sequence public.karya_bukti_id_seq to authenticated;
grant usage, select, update on sequence public.karya_bukti_id_seq to service_role;
grant usage, select, update on sequence public.kegiatan_id_seq to anon;
grant usage, select, update on sequence public.kegiatan_id_seq to authenticated;
grant usage, select, update on sequence public.kegiatan_id_seq to service_role;
grant usage, select, update on sequence public.kelas_batal_id_seq to anon;
grant usage, select, update on sequence public.kelas_batal_id_seq to authenticated;
grant usage, select, update on sequence public.kelas_batal_id_seq to service_role;
grant usage, select, update on sequence public.kelas_kuliah_id_seq to anon;
grant usage, select, update on sequence public.kelas_kuliah_id_seq to authenticated;
grant usage, select, update on sequence public.kelas_kuliah_id_seq to service_role;
grant usage, select, update on sequence public.kelas_pertemuan_id_seq to anon;
grant usage, select, update on sequence public.kelas_pertemuan_id_seq to authenticated;
grant usage, select, update on sequence public.kelas_pertemuan_id_seq to service_role;
grant usage, select, update on sequence public.koordinator_id_seq to anon;
grant usage, select, update on sequence public.koordinator_id_seq to authenticated;
grant usage, select, update on sequence public.koordinator_id_seq to service_role;
grant usage, select, update on sequence public.kp_bimbingan_id_seq to anon;
grant usage, select, update on sequence public.kp_bimbingan_id_seq to authenticated;
grant usage, select, update on sequence public.kp_bimbingan_id_seq to service_role;
grant usage, select, update on sequence public.kp_dispensasi_id_seq to anon;
grant usage, select, update on sequence public.kp_dispensasi_id_seq to authenticated;
grant usage, select, update on sequence public.kp_dispensasi_id_seq to service_role;
grant usage, select, update on sequence public.kp_kuota_id_seq to anon;
grant usage, select, update on sequence public.kp_kuota_id_seq to authenticated;
grant usage, select, update on sequence public.kp_kuota_id_seq to service_role;
grant usage, select, update on sequence public.kp_tolak_instansi_id_seq to anon;
grant usage, select, update on sequence public.kp_tolak_instansi_id_seq to authenticated;
grant usage, select, update on sequence public.kp_tolak_instansi_id_seq to service_role;
grant usage, select, update on sequence public.lab_alat_id_seq to anon;
grant usage, select, update on sequence public.lab_alat_id_seq to authenticated;
grant usage, select, update on sequence public.lab_alat_id_seq to service_role;
grant usage, select, update on sequence public.lab_induksi_k3_id_seq to anon;
grant usage, select, update on sequence public.lab_induksi_k3_id_seq to authenticated;
grant usage, select, update on sequence public.lab_induksi_k3_id_seq to service_role;
grant usage, select, update on sequence public.lab_klien_id_seq to anon;
grant usage, select, update on sequence public.lab_klien_id_seq to authenticated;
grant usage, select, update on sequence public.lab_klien_id_seq to service_role;
grant usage, select, update on sequence public.lab_layanan_id_seq to anon;
grant usage, select, update on sequence public.lab_layanan_id_seq to authenticated;
grant usage, select, update on sequence public.lab_layanan_id_seq to service_role;
grant usage, select, update on sequence public.lab_perawatan_id_seq to anon;
grant usage, select, update on sequence public.lab_perawatan_id_seq to authenticated;
grant usage, select, update on sequence public.lab_perawatan_id_seq to service_role;
grant usage, select, update on sequence public.lab_permintaan_id_seq to anon;
grant usage, select, update on sequence public.lab_permintaan_id_seq to authenticated;
grant usage, select, update on sequence public.lab_permintaan_id_seq to service_role;
grant usage, select, update on sequence public.lab_pinjam_id_seq to anon;
grant usage, select, update on sequence public.lab_pinjam_id_seq to authenticated;
grant usage, select, update on sequence public.lab_pinjam_id_seq to service_role;
grant usage, select, update on sequence public.lab_sertifikat_id_seq to anon;
grant usage, select, update on sequence public.lab_sertifikat_id_seq to authenticated;
grant usage, select, update on sequence public.lab_sertifikat_id_seq to service_role;
grant usage, select, update on sequence public.laboratorium_id_seq to anon;
grant usage, select, update on sequence public.laboratorium_id_seq to authenticated;
grant usage, select, update on sequence public.laboratorium_id_seq to service_role;
grant usage, select, update on sequence public.laporan_semester_id_seq to anon;
grant usage, select, update on sequence public.laporan_semester_id_seq to authenticated;
grant usage, select, update on sequence public.laporan_semester_id_seq to service_role;
grant usage, select, update on sequence public.led_tim_id_seq to anon;
grant usage, select, update on sequence public.led_tim_id_seq to authenticated;
grant usage, select, update on sequence public.led_tim_id_seq to service_role;
grant usage, select, update on sequence public.lkps_bimbingan_utama_id_seq to anon;
grant usage, select, update on sequence public.lkps_bimbingan_utama_id_seq to authenticated;
grant usage, select, update on sequence public.lkps_bimbingan_utama_id_seq to service_role;
grant usage, select, update on sequence public.lkps_bkd_id_seq to anon;
grant usage, select, update on sequence public.lkps_bkd_id_seq to authenticated;
grant usage, select, update on sequence public.lkps_bkd_id_seq to service_role;
grant usage, select, update on sequence public.lkps_bukti_id_seq to anon;
grant usage, select, update on sequence public.lkps_bukti_id_seq to authenticated;
grant usage, select, update on sequence public.lkps_bukti_id_seq to service_role;
grant usage, select, update on sequence public.lkps_dokumen_k3l_id_seq to anon;
grant usage, select, update on sequence public.lkps_dokumen_k3l_id_seq to authenticated;
grant usage, select, update on sequence public.lkps_dokumen_k3l_id_seq to service_role;
grant usage, select, update on sequence public.lkps_fasilitas_k3l_id_seq to anon;
grant usage, select, update on sequence public.lkps_fasilitas_k3l_id_seq to authenticated;
grant usage, select, update on sequence public.lkps_fasilitas_k3l_id_seq to service_role;
grant usage, select, update on sequence public.lkps_kepuasan_pengguna_id_seq to anon;
grant usage, select, update on sequence public.lkps_kepuasan_pengguna_id_seq to authenticated;
grant usage, select, update on sequence public.lkps_kepuasan_pengguna_id_seq to service_role;
grant usage, select, update on sequence public.lkps_kerjasama_id_seq to anon;
grant usage, select, update on sequence public.lkps_kerjasama_id_seq to authenticated;
grant usage, select, update on sequence public.lkps_kerjasama_id_seq to service_role;
grant usage, select, update on sequence public.lkps_keuangan_id_seq to anon;
grant usage, select, update on sequence public.lkps_keuangan_id_seq to authenticated;
grant usage, select, update on sequence public.lkps_keuangan_id_seq to service_role;
grant usage, select, update on sequence public.lkps_kohort_lulusan_id_seq to anon;
grant usage, select, update on sequence public.lkps_kohort_lulusan_id_seq to authenticated;
grant usage, select, update on sequence public.lkps_kohort_lulusan_id_seq to service_role;
grant usage, select, update on sequence public.lkps_luaran_mahasiswa_id_seq to anon;
grant usage, select, update on sequence public.lkps_luaran_mahasiswa_id_seq to authenticated;
grant usage, select, update on sequence public.lkps_luaran_mahasiswa_id_seq to service_role;
grant usage, select, update on sequence public.lkps_mahasiswa_angkatan_id_seq to anon;
grant usage, select, update on sequence public.lkps_mahasiswa_angkatan_id_seq to authenticated;
grant usage, select, update on sequence public.lkps_mahasiswa_angkatan_id_seq to service_role;
grant usage, select, update on sequence public.lkps_mahasiswa_ta_id_seq to anon;
grant usage, select, update on sequence public.lkps_mahasiswa_ta_id_seq to authenticated;
grant usage, select, update on sequence public.lkps_mahasiswa_ta_id_seq to service_role;
grant usage, select, update on sequence public.lkps_penggunaan_dana_id_seq to anon;
grant usage, select, update on sequence public.lkps_penggunaan_dana_id_seq to authenticated;
grant usage, select, update on sequence public.lkps_penggunaan_dana_id_seq to service_role;
grant usage, select, update on sequence public.lkps_peta_jalan_id_seq to anon;
grant usage, select, update on sequence public.lkps_peta_jalan_id_seq to authenticated;
grant usage, select, update on sequence public.lkps_peta_jalan_id_seq to service_role;
grant usage, select, update on sequence public.lkps_prasarana_id_seq to anon;
grant usage, select, update on sequence public.lkps_prasarana_id_seq to authenticated;
grant usage, select, update on sequence public.lkps_prasarana_id_seq to service_role;
grant usage, select, update on sequence public.lkps_prestasi_mahasiswa_id_seq to anon;
grant usage, select, update on sequence public.lkps_prestasi_mahasiswa_id_seq to authenticated;
grant usage, select, update on sequence public.lkps_prestasi_mahasiswa_id_seq to service_role;
grant usage, select, update on sequence public.lkps_prodi_upps_id_seq to anon;
grant usage, select, update on sequence public.lkps_prodi_upps_id_seq to authenticated;
grant usage, select, update on sequence public.lkps_prodi_upps_id_seq to service_role;
grant usage, select, update on sequence public.lkps_publikasi_mahasiswa_id_seq to anon;
grant usage, select, update on sequence public.lkps_publikasi_mahasiswa_id_seq to authenticated;
grant usage, select, update on sequence public.lkps_publikasi_mahasiswa_id_seq to service_role;
grant usage, select, update on sequence public.lkps_sarana_standar_id_seq to anon;
grant usage, select, update on sequence public.lkps_sarana_standar_id_seq to authenticated;
grant usage, select, update on sequence public.lkps_sarana_standar_id_seq to service_role;
grant usage, select, update on sequence public.lkps_spmi_ppepp_id_seq to anon;
grant usage, select, update on sequence public.lkps_spmi_ppepp_id_seq to authenticated;
grant usage, select, update on sequence public.lkps_spmi_ppepp_id_seq to service_role;
grant usage, select, update on sequence public.lkps_target_kinerja_id_seq to anon;
grant usage, select, update on sequence public.lkps_target_kinerja_id_seq to authenticated;
grant usage, select, update on sequence public.lkps_target_kinerja_id_seq to service_role;
grant usage, select, update on sequence public.lkps_tendik_id_seq to anon;
grant usage, select, update on sequence public.lkps_tendik_id_seq to authenticated;
grant usage, select, update on sequence public.lkps_tendik_id_seq to service_role;
grant usage, select, update on sequence public.lkps_tracer_lulusan_id_seq to anon;
grant usage, select, update on sequence public.lkps_tracer_lulusan_id_seq to authenticated;
grant usage, select, update on sequence public.lkps_tracer_lulusan_id_seq to service_role;
grant usage, select, update on sequence public.lkps_vmts_id_seq to anon;
grant usage, select, update on sequence public.lkps_vmts_id_seq to authenticated;
grant usage, select, update on sequence public.lkps_vmts_id_seq to service_role;
grant usage, select, update on sequence public.lowongan_id_seq to anon;
grant usage, select, update on sequence public.lowongan_id_seq to authenticated;
grant usage, select, update on sequence public.lowongan_id_seq to service_role;
grant usage, select, update on sequence public.masukan_mahasiswa_id_seq to anon;
grant usage, select, update on sequence public.masukan_mahasiswa_id_seq to authenticated;
grant usage, select, update on sequence public.masukan_mahasiswa_id_seq to service_role;
grant usage, select, update on sequence public.mhs_email_alt_riwayat_id_seq to anon;
grant usage, select, update on sequence public.mhs_email_alt_riwayat_id_seq to authenticated;
grant usage, select, update on sequence public.mhs_email_alt_riwayat_id_seq to service_role;
grant usage, select, update on sequence public.mhs_kabar_antre_id_seq to anon;
grant usage, select, update on sequence public.mhs_kabar_antre_id_seq to authenticated;
grant usage, select, update on sequence public.mhs_kabar_antre_id_seq to service_role;
grant usage, select, update on sequence public.mk_padanan_sah_log_id_seq to anon;
grant usage, select, update on sequence public.mk_padanan_sah_log_id_seq to authenticated;
grant usage, select, update on sequence public.mk_padanan_sah_log_id_seq to service_role;
grant usage, select, update on sequence public.mk_rps_pengesahan_id_seq to anon;
grant usage, select, update on sequence public.mk_rps_pengesahan_id_seq to authenticated;
grant usage, select, update on sequence public.mk_rps_pengesahan_id_seq to service_role;
grant usage, select, update on sequence public.mk_rps_review_id_seq to anon;
grant usage, select, update on sequence public.mk_rps_review_id_seq to authenticated;
grant usage, select, update on sequence public.mk_rps_review_id_seq to service_role;
grant usage, select, update on sequence public.mk_rps_riwayat_id_seq to anon;
grant usage, select, update on sequence public.mk_rps_riwayat_id_seq to authenticated;
grant usage, select, update on sequence public.mk_rps_riwayat_id_seq to service_role;
grant usage, select, update on sequence public.mk_rps_tinjauan_id_seq to anon;
grant usage, select, update on sequence public.mk_rps_tinjauan_id_seq to authenticated;
grant usage, select, update on sequence public.mk_rps_tinjauan_id_seq to service_role;
grant usage, select, update on sequence public.mk_rps_tinjauan_log_id_seq to anon;
grant usage, select, update on sequence public.mk_rps_tinjauan_log_id_seq to authenticated;
grant usage, select, update on sequence public.mk_rps_tinjauan_log_id_seq to service_role;
grant usage, select, update on sequence public.mk_rps_ttd_id_seq to anon;
grant usage, select, update on sequence public.mk_rps_ttd_id_seq to authenticated;
grant usage, select, update on sequence public.mk_rps_ttd_id_seq to service_role;
grant usage, select, update on sequence public.mk_silabus_log_id_seq to anon;
grant usage, select, update on sequence public.mk_silabus_log_id_seq to authenticated;
grant usage, select, update on sequence public.mk_silabus_log_id_seq to service_role;
grant usage, select, update on sequence public.mk_struktur_riwayat_id_seq to anon;
grant usage, select, update on sequence public.mk_struktur_riwayat_id_seq to authenticated;
grant usage, select, update on sequence public.mk_struktur_riwayat_id_seq to service_role;
grant usage, select, update on sequence public.pemangku_id_seq to anon;
grant usage, select, update on sequence public.pemangku_id_seq to authenticated;
grant usage, select, update on sequence public.pemangku_id_seq to service_role;
grant usage, select, update on sequence public.pemangku_masukan_id_seq to anon;
grant usage, select, update on sequence public.pemangku_masukan_id_seq to authenticated;
grant usage, select, update on sequence public.pemangku_masukan_id_seq to service_role;
grant usage, select, update on sequence public.pengajuan_berkas_id_seq to anon;
grant usage, select, update on sequence public.pengajuan_berkas_id_seq to authenticated;
grant usage, select, update on sequence public.pengajuan_berkas_id_seq to service_role;
grant usage, select, update on sequence public.pengajuan_mahasiswa_id_seq to anon;
grant usage, select, update on sequence public.pengajuan_mahasiswa_id_seq to authenticated;
grant usage, select, update on sequence public.pengajuan_mahasiswa_id_seq to service_role;
grant usage, select, update on sequence public.pengajuan_riwayat_id_seq to anon;
grant usage, select, update on sequence public.pengajuan_riwayat_id_seq to authenticated;
grant usage, select, update on sequence public.pengajuan_riwayat_id_seq to service_role;
grant usage, select, update on sequence public.pengelola_prodi_id_seq to anon;
grant usage, select, update on sequence public.pengelola_prodi_id_seq to authenticated;
grant usage, select, update on sequence public.pengelola_prodi_id_seq to service_role;
grant usage, select, update on sequence public.pengumuman_mahasiswa_id_seq to anon;
grant usage, select, update on sequence public.pengumuman_mahasiswa_id_seq to authenticated;
grant usage, select, update on sequence public.pengumuman_mahasiswa_id_seq to service_role;
grant usage, select, update on sequence public.peringatan_keamanan_id_seq to anon;
grant usage, select, update on sequence public.peringatan_keamanan_id_seq to authenticated;
grant usage, select, update on sequence public.peringatan_keamanan_id_seq to service_role;
grant usage, select, update on sequence public.perwalian_catatan_id_seq to anon;
grant usage, select, update on sequence public.perwalian_catatan_id_seq to authenticated;
grant usage, select, update on sequence public.perwalian_catatan_id_seq to service_role;
grant usage, select, update on sequence public.portofolio_berkas_id_seq to anon;
grant usage, select, update on sequence public.portofolio_berkas_id_seq to authenticated;
grant usage, select, update on sequence public.portofolio_berkas_id_seq to service_role;
grant usage, select, update on sequence public.potret_skor_id_seq to anon;
grant usage, select, update on sequence public.potret_skor_id_seq to authenticated;
grant usage, select, update on sequence public.potret_skor_id_seq to service_role;
grant usage, select, update on sequence public.rapat_id_seq to anon;
grant usage, select, update on sequence public.rapat_id_seq to authenticated;
grant usage, select, update on sequence public.rapat_id_seq to service_role;
grant usage, select, update on sequence public.rapat_peserta_id_seq to anon;
grant usage, select, update on sequence public.rapat_peserta_id_seq to authenticated;
grant usage, select, update on sequence public.rapat_peserta_id_seq to service_role;
grant usage, select, update on sequence public.rapat_tindak_id_seq to anon;
grant usage, select, update on sequence public.rapat_tindak_id_seq to authenticated;
grant usage, select, update on sequence public.rapat_tindak_id_seq to service_role;
grant usage, select, update on sequence public.ref_bidang_keahlian_id_seq to anon;
grant usage, select, update on sequence public.ref_bidang_keahlian_id_seq to authenticated;
grant usage, select, update on sequence public.ref_bidang_keahlian_id_seq to service_role;
grant usage, select, update on sequence public.ref_cpl_id_seq to anon;
grant usage, select, update on sequence public.ref_cpl_id_seq to authenticated;
grant usage, select, update on sequence public.ref_cpl_id_seq to service_role;
grant usage, select, update on sequence public.ref_cpl_korelasi_id_seq to anon;
grant usage, select, update on sequence public.ref_cpl_korelasi_id_seq to authenticated;
grant usage, select, update on sequence public.ref_cpl_korelasi_id_seq to service_role;
grant usage, select, update on sequence public.ref_mata_kuliah_id_seq to anon;
grant usage, select, update on sequence public.ref_mata_kuliah_id_seq to authenticated;
grant usage, select, update on sequence public.ref_mata_kuliah_id_seq to service_role;
grant usage, select, update on sequence public.ref_mk_cpl_id_seq to anon;
grant usage, select, update on sequence public.ref_mk_cpl_id_seq to authenticated;
grant usage, select, update on sequence public.ref_mk_cpl_id_seq to service_role;
grant usage, select, update on sequence public.ref_mk_padanan_id_seq to anon;
grant usage, select, update on sequence public.ref_mk_padanan_id_seq to authenticated;
grant usage, select, update on sequence public.ref_mk_padanan_id_seq to service_role;
grant usage, select, update on sequence public.ref_profil_lulusan_id_seq to anon;
grant usage, select, update on sequence public.ref_profil_lulusan_id_seq to authenticated;
grant usage, select, update on sequence public.ref_profil_lulusan_id_seq to service_role;
grant usage, select, update on sequence public.ref_tema_peta_jalan_id_seq to anon;
grant usage, select, update on sequence public.ref_tema_peta_jalan_id_seq to authenticated;
grant usage, select, update on sequence public.ref_tema_peta_jalan_id_seq to service_role;
grant usage, select, update on sequence public.ref_topik_keahlian_id_seq to anon;
grant usage, select, update on sequence public.ref_topik_keahlian_id_seq to authenticated;
grant usage, select, update on sequence public.ref_topik_keahlian_id_seq to service_role;
grant usage, select, update on sequence public.sdm_rencana_id_seq to anon;
grant usage, select, update on sequence public.sdm_rencana_id_seq to authenticated;
grant usage, select, update on sequence public.sdm_rencana_id_seq to service_role;
grant usage, select, update on sequence public.soal_validasi_id_seq to anon;
grant usage, select, update on sequence public.soal_validasi_id_seq to authenticated;
grant usage, select, update on sequence public.soal_validasi_id_seq to service_role;
grant usage, select, update on sequence public.spmi_standar_id_seq to anon;
grant usage, select, update on sequence public.spmi_standar_id_seq to authenticated;
grant usage, select, update on sequence public.spmi_standar_id_seq to service_role;
grant usage, select, update on sequence public.spmi_standar_revisi_id_seq to anon;
grant usage, select, update on sequence public.spmi_standar_revisi_id_seq to authenticated;
grant usage, select, update on sequence public.spmi_standar_revisi_id_seq to service_role;
grant usage, select, update on sequence public.surat_id_seq to anon;
grant usage, select, update on sequence public.surat_id_seq to authenticated;
grant usage, select, update on sequence public.surat_id_seq to service_role;
grant usage, select, update on sequence public.surat_jejak_id_seq to anon;
grant usage, select, update on sequence public.surat_jejak_id_seq to authenticated;
grant usage, select, update on sequence public.surat_jejak_id_seq to service_role;
grant usage, select, update on sequence public.survei_id_seq to anon;
grant usage, select, update on sequence public.survei_id_seq to authenticated;
grant usage, select, update on sequence public.survei_id_seq to service_role;
grant usage, select, update on sequence public.survei_jawaban_id_seq to anon;
grant usage, select, update on sequence public.survei_jawaban_id_seq to authenticated;
grant usage, select, update on sequence public.survei_jawaban_id_seq to service_role;
grant usage, select, update on sequence public.ta_bimbingan_id_seq to anon;
grant usage, select, update on sequence public.ta_bimbingan_id_seq to authenticated;
grant usage, select, update on sequence public.ta_bimbingan_id_seq to service_role;
grant usage, select, update on sequence public.ta_kecuali_urutan_id_seq to anon;
grant usage, select, update on sequence public.ta_kecuali_urutan_id_seq to authenticated;
grant usage, select, update on sequence public.ta_kecuali_urutan_id_seq to service_role;
grant usage, select, update on sequence public.ta_kuota_id_seq to anon;
grant usage, select, update on sequence public.ta_kuota_id_seq to authenticated;
grant usage, select, update on sequence public.ta_kuota_id_seq to service_role;
grant usage, select, update on sequence public.ta_nilai_id_seq to anon;
grant usage, select, update on sequence public.ta_nilai_id_seq to authenticated;
grant usage, select, update on sequence public.ta_nilai_id_seq to service_role;
grant usage, select, update on sequence public.ta_rubrik_id_seq to anon;
grant usage, select, update on sequence public.ta_rubrik_id_seq to authenticated;
grant usage, select, update on sequence public.ta_rubrik_id_seq to service_role;
grant usage, select, update on sequence public.ta_ubah_id_seq to anon;
grant usage, select, update on sequence public.ta_ubah_id_seq to authenticated;
grant usage, select, update on sequence public.ta_ubah_id_seq to service_role;
grant usage, select, update on sequence public.ta_ubah_ttd_id_seq to anon;
grant usage, select, update on sequence public.ta_ubah_ttd_id_seq to authenticated;
grant usage, select, update on sequence public.ta_ubah_ttd_id_seq to service_role;
grant usage, select, update on sequence public.tanya_jawab_id_seq to anon;
grant usage, select, update on sequence public.tanya_jawab_id_seq to authenticated;
grant usage, select, update on sequence public.tanya_jawab_id_seq to service_role;
grant usage, select, update on sequence public.tautan_ami_id_seq to anon;
grant usage, select, update on sequence public.tautan_ami_id_seq to authenticated;
grant usage, select, update on sequence public.tautan_ami_id_seq to service_role;
grant usage, select, update on sequence public.testimoni_id_seq to anon;
grant usage, select, update on sequence public.testimoni_id_seq to authenticated;
grant usage, select, update on sequence public.testimoni_id_seq to service_role;
grant usage, select, update on sequence public.ttd_dokumen_id_seq to anon;
grant usage, select, update on sequence public.ttd_dokumen_id_seq to authenticated;
grant usage, select, update on sequence public.ttd_dokumen_id_seq to service_role;
grant usage, select, update on sequence public.ujian_jadwal_id_seq to anon;
grant usage, select, update on sequence public.ujian_jadwal_id_seq to authenticated;
grant usage, select, update on sequence public.ujian_jadwal_id_seq to service_role;
grant usage, select, update on sequence public.yudisium_periode_id_seq to anon;
grant usage, select, update on sequence public.yudisium_periode_id_seq to authenticated;
grant usage, select, update on sequence public.yudisium_periode_id_seq to service_role;
grant usage, select, update on sequence public.yudisium_salinan_id_seq to anon;
grant usage, select, update on sequence public.yudisium_salinan_id_seq to authenticated;
grant usage, select, update on sequence public.yudisium_salinan_id_seq to service_role;
revoke delete on public.agenda_tugas from anon;
revoke insert on public.agenda_tugas from anon;
revoke references on public.agenda_tugas from anon;
revoke select on public.agenda_tugas from anon;
revoke trigger on public.agenda_tugas from anon;
revoke truncate on public.agenda_tugas from anon;
revoke update on public.agenda_tugas from anon;
revoke delete on public.asisten_lamaran from anon;
revoke insert on public.asisten_lamaran from anon;
revoke references on public.asisten_lamaran from anon;
revoke select on public.asisten_lamaran from anon;
revoke trigger on public.asisten_lamaran from anon;
revoke truncate on public.asisten_lamaran from anon;
revoke update on public.asisten_lamaran from anon;
revoke delete on public.asisten_rekrutmen from anon;
revoke insert on public.asisten_rekrutmen from anon;
revoke references on public.asisten_rekrutmen from anon;
revoke select on public.asisten_rekrutmen from anon;
revoke trigger on public.asisten_rekrutmen from anon;
revoke truncate on public.asisten_rekrutmen from anon;
revoke update on public.asisten_rekrutmen from anon;
revoke delete on public.berhalangan_konfirmasi from anon;
revoke insert on public.berhalangan_konfirmasi from anon;
revoke references on public.berhalangan_konfirmasi from anon;
revoke select on public.berhalangan_konfirmasi from anon;
revoke trigger on public.berhalangan_konfirmasi from anon;
revoke truncate on public.berhalangan_konfirmasi from anon;
revoke update on public.berhalangan_konfirmasi from anon;
revoke delete on public.berkas_buang_antre from anon;
revoke insert on public.berkas_buang_antre from anon;
revoke references on public.berkas_buang_antre from anon;
revoke select on public.berkas_buang_antre from anon;
revoke trigger on public.berkas_buang_antre from anon;
revoke truncate on public.berkas_buang_antre from anon;
revoke update on public.berkas_buang_antre from anon;
revoke delete on public.berkas_buang_antre from authenticated;
revoke insert on public.berkas_buang_antre from authenticated;
revoke references on public.berkas_buang_antre from authenticated;
revoke select on public.berkas_buang_antre from authenticated;
revoke trigger on public.berkas_buang_antre from authenticated;
revoke truncate on public.berkas_buang_antre from authenticated;
revoke update on public.berkas_buang_antre from authenticated;
revoke delete on public.dosen_ampu_ts from anon;
revoke insert on public.dosen_ampu_ts from anon;
revoke references on public.dosen_ampu_ts from anon;
revoke select on public.dosen_ampu_ts from anon;
revoke trigger on public.dosen_ampu_ts from anon;
revoke truncate on public.dosen_ampu_ts from anon;
revoke update on public.dosen_ampu_ts from anon;
revoke delete on public.dosen_berhalangan from anon;
revoke insert on public.dosen_berhalangan from anon;
revoke references on public.dosen_berhalangan from anon;
revoke select on public.dosen_berhalangan from anon;
revoke trigger on public.dosen_berhalangan from anon;
revoke truncate on public.dosen_berhalangan from anon;
revoke update on public.dosen_berhalangan from anon;
revoke delete on public.dosen_berhalangan_rentang from anon;
revoke insert on public.dosen_berhalangan_rentang from anon;
revoke references on public.dosen_berhalangan_rentang from anon;
revoke select on public.dosen_berhalangan_rentang from anon;
revoke trigger on public.dosen_berhalangan_rentang from anon;
revoke truncate on public.dosen_berhalangan_rentang from anon;
revoke update on public.dosen_berhalangan_rentang from anon;
revoke delete on public.dosen_berhalangan_tgl from anon;
revoke insert on public.dosen_berhalangan_tgl from anon;
revoke references on public.dosen_berhalangan_tgl from anon;
revoke select on public.dosen_berhalangan_tgl from anon;
revoke trigger on public.dosen_berhalangan_tgl from anon;
revoke truncate on public.dosen_berhalangan_tgl from anon;
revoke update on public.dosen_berhalangan_tgl from anon;
revoke delete on public.galat_halaman from anon;
revoke insert on public.galat_halaman from anon;
revoke references on public.galat_halaman from anon;
revoke select on public.galat_halaman from anon;
revoke trigger on public.galat_halaman from anon;
revoke truncate on public.galat_halaman from anon;
revoke update on public.galat_halaman from anon;
revoke delete on public.galat_halaman from authenticated;
revoke insert on public.galat_halaman from authenticated;
revoke references on public.galat_halaman from authenticated;
revoke select on public.galat_halaman from authenticated;
revoke trigger on public.galat_halaman from authenticated;
revoke truncate on public.galat_halaman from authenticated;
revoke update on public.galat_halaman from authenticated;
revoke delete on public.hari_libur from anon;
revoke insert on public.hari_libur from anon;
revoke references on public.hari_libur from anon;
revoke select on public.hari_libur from anon;
revoke trigger on public.hari_libur from anon;
revoke truncate on public.hari_libur from anon;
revoke update on public.hari_libur from anon;
revoke delete on public.insentif_pengajuan from anon;
revoke insert on public.insentif_pengajuan from anon;
revoke update on public.insentif_pengajuan from anon;
revoke delete on public.insentif_pengajuan from authenticated;
revoke insert on public.insentif_pengajuan from authenticated;
revoke update on public.insentif_pengajuan from authenticated;
revoke delete on public.insentif_publikasi from anon;
revoke insert on public.insentif_publikasi from anon;
revoke update on public.insentif_publikasi from anon;
revoke delete on public.insentif_publikasi from authenticated;
revoke insert on public.insentif_publikasi from authenticated;
revoke update on public.insentif_publikasi from authenticated;
revoke delete on public.jadwal_hari from anon;
revoke insert on public.jadwal_hari from anon;
revoke references on public.jadwal_hari from anon;
revoke select on public.jadwal_hari from anon;
revoke trigger on public.jadwal_hari from anon;
revoke truncate on public.jadwal_hari from anon;
revoke update on public.jadwal_hari from anon;
revoke delete on public.jadwal_kuliah from anon;
revoke insert on public.jadwal_kuliah from anon;
revoke references on public.jadwal_kuliah from anon;
revoke select on public.jadwal_kuliah from anon;
revoke trigger on public.jadwal_kuliah from anon;
revoke truncate on public.jadwal_kuliah from anon;
revoke update on public.jadwal_kuliah from anon;
revoke delete on public.jadwal_kuliah_sah from anon;
revoke insert on public.jadwal_kuliah_sah from anon;
revoke references on public.jadwal_kuliah_sah from anon;
revoke select on public.jadwal_kuliah_sah from anon;
revoke trigger on public.jadwal_kuliah_sah from anon;
revoke truncate on public.jadwal_kuliah_sah from anon;
revoke update on public.jadwal_kuliah_sah from anon;
revoke delete on public.jadwal_slot from anon;
revoke insert on public.jadwal_slot from anon;
revoke references on public.jadwal_slot from anon;
revoke select on public.jadwal_slot from anon;
revoke trigger on public.jadwal_slot from anon;
revoke truncate on public.jadwal_slot from anon;
revoke update on public.jadwal_slot from anon;
revoke delete on public.jadwal_ta from anon;
revoke insert on public.jadwal_ta from anon;
revoke references on public.jadwal_ta from anon;
revoke select on public.jadwal_ta from anon;
revoke trigger on public.jadwal_ta from anon;
revoke truncate on public.jadwal_ta from anon;
revoke update on public.jadwal_ta from anon;
revoke delete on public.jejak from anon;
revoke insert on public.jejak from anon;
revoke truncate on public.jejak from anon;
revoke update on public.jejak from anon;
revoke delete on public.jejak from authenticated;
revoke insert on public.jejak from authenticated;
revoke truncate on public.jejak from authenticated;
revoke update on public.jejak from authenticated;
revoke delete on public.kalender_akademik from anon;
revoke insert on public.kalender_akademik from anon;
revoke references on public.kalender_akademik from anon;
revoke select on public.kalender_akademik from anon;
revoke trigger on public.kalender_akademik from anon;
revoke truncate on public.kalender_akademik from anon;
revoke update on public.kalender_akademik from anon;
revoke delete on public.kelas_batal from anon;
revoke insert on public.kelas_batal from anon;
revoke references on public.kelas_batal from anon;
revoke select on public.kelas_batal from anon;
revoke trigger on public.kelas_batal from anon;
revoke truncate on public.kelas_batal from anon;
revoke update on public.kelas_batal from anon;
revoke delete on public.kelas_dosen from anon;
revoke insert on public.kelas_dosen from anon;
revoke references on public.kelas_dosen from anon;
revoke select on public.kelas_dosen from anon;
revoke trigger on public.kelas_dosen from anon;
revoke truncate on public.kelas_dosen from anon;
revoke update on public.kelas_dosen from anon;
revoke delete on public.kelas_kuliah from anon;
revoke insert on public.kelas_kuliah from anon;
revoke references on public.kelas_kuliah from anon;
revoke select on public.kelas_kuliah from anon;
revoke trigger on public.kelas_kuliah from anon;
revoke truncate on public.kelas_kuliah from anon;
revoke update on public.kelas_kuliah from anon;
revoke delete on public.kelas_pertemuan from anon;
revoke insert on public.kelas_pertemuan from anon;
revoke references on public.kelas_pertemuan from anon;
revoke select on public.kelas_pertemuan from anon;
revoke trigger on public.kelas_pertemuan from anon;
revoke truncate on public.kelas_pertemuan from anon;
revoke update on public.kelas_pertemuan from anon;
revoke delete on public.koordinator from anon;
revoke insert on public.koordinator from anon;
revoke references on public.koordinator from anon;
revoke select on public.koordinator from anon;
revoke trigger on public.koordinator from anon;
revoke truncate on public.koordinator from anon;
revoke update on public.koordinator from anon;
revoke delete on public.kp_bimbingan from anon;
revoke insert on public.kp_bimbingan from anon;
revoke references on public.kp_bimbingan from anon;
revoke select on public.kp_bimbingan from anon;
revoke trigger on public.kp_bimbingan from anon;
revoke truncate on public.kp_bimbingan from anon;
revoke update on public.kp_bimbingan from anon;
revoke delete on public.kp_bimbingan from authenticated;
revoke insert on public.kp_bimbingan from authenticated;
revoke truncate on public.kp_bimbingan from authenticated;
revoke update on public.kp_bimbingan from authenticated;
revoke delete on public.kp_dispensasi from anon;
revoke insert on public.kp_dispensasi from anon;
revoke references on public.kp_dispensasi from anon;
revoke select on public.kp_dispensasi from anon;
revoke trigger on public.kp_dispensasi from anon;
revoke truncate on public.kp_dispensasi from anon;
revoke update on public.kp_dispensasi from anon;
revoke delete on public.kp_dispensasi from authenticated;
revoke insert on public.kp_dispensasi from authenticated;
revoke truncate on public.kp_dispensasi from authenticated;
revoke update on public.kp_dispensasi from authenticated;
revoke delete on public.kp_instansi_keputusan from anon;
revoke insert on public.kp_instansi_keputusan from anon;
revoke references on public.kp_instansi_keputusan from anon;
revoke select on public.kp_instansi_keputusan from anon;
revoke trigger on public.kp_instansi_keputusan from anon;
revoke truncate on public.kp_instansi_keputusan from anon;
revoke update on public.kp_instansi_keputusan from anon;
revoke delete on public.kp_kuota from anon;
revoke insert on public.kp_kuota from anon;
revoke references on public.kp_kuota from anon;
revoke select on public.kp_kuota from anon;
revoke trigger on public.kp_kuota from anon;
revoke truncate on public.kp_kuota from anon;
revoke update on public.kp_kuota from anon;
revoke delete on public.kp_kuota from authenticated;
revoke insert on public.kp_kuota from authenticated;
revoke update on public.kp_kuota from authenticated;
revoke delete on public.kp_seminar from anon;
revoke insert on public.kp_seminar from anon;
revoke references on public.kp_seminar from anon;
revoke select on public.kp_seminar from anon;
revoke trigger on public.kp_seminar from anon;
revoke truncate on public.kp_seminar from anon;
revoke update on public.kp_seminar from anon;
revoke delete on public.kp_seminar from authenticated;
revoke insert on public.kp_seminar from authenticated;
revoke truncate on public.kp_seminar from authenticated;
revoke update on public.kp_seminar from authenticated;
revoke delete on public.kp_tolak_instansi from anon;
revoke insert on public.kp_tolak_instansi from anon;
revoke references on public.kp_tolak_instansi from anon;
revoke select on public.kp_tolak_instansi from anon;
revoke trigger on public.kp_tolak_instansi from anon;
revoke truncate on public.kp_tolak_instansi from anon;
revoke update on public.kp_tolak_instansi from anon;
revoke delete on public.kp_tolak_instansi from authenticated;
revoke insert on public.kp_tolak_instansi from authenticated;
revoke update on public.kp_tolak_instansi from authenticated;
revoke delete on public.kunjungan_publik from anon;
revoke insert on public.kunjungan_publik from anon;
revoke references on public.kunjungan_publik from anon;
revoke select on public.kunjungan_publik from anon;
revoke trigger on public.kunjungan_publik from anon;
revoke truncate on public.kunjungan_publik from anon;
revoke update on public.kunjungan_publik from anon;
revoke delete on public.kunjungan_publik from authenticated;
revoke insert on public.kunjungan_publik from authenticated;
revoke references on public.kunjungan_publik from authenticated;
revoke select on public.kunjungan_publik from authenticated;
revoke trigger on public.kunjungan_publik from authenticated;
revoke truncate on public.kunjungan_publik from authenticated;
revoke update on public.kunjungan_publik from authenticated;
revoke delete on public.lab_alat from anon;
revoke insert on public.lab_alat from anon;
revoke references on public.lab_alat from anon;
revoke select on public.lab_alat from anon;
revoke trigger on public.lab_alat from anon;
revoke truncate on public.lab_alat from anon;
revoke update on public.lab_alat from anon;
revoke delete on public.lab_induksi_k3 from anon;
revoke insert on public.lab_induksi_k3 from anon;
revoke references on public.lab_induksi_k3 from anon;
revoke select on public.lab_induksi_k3 from anon;
revoke trigger on public.lab_induksi_k3 from anon;
revoke truncate on public.lab_induksi_k3 from anon;
revoke update on public.lab_induksi_k3 from anon;
revoke delete on public.lab_klien from anon;
revoke insert on public.lab_klien from anon;
revoke references on public.lab_klien from anon;
revoke select on public.lab_klien from anon;
revoke trigger on public.lab_klien from anon;
revoke truncate on public.lab_klien from anon;
revoke update on public.lab_klien from anon;
revoke delete on public.lab_layanan from anon;
revoke insert on public.lab_layanan from anon;
revoke references on public.lab_layanan from anon;
revoke select on public.lab_layanan from anon;
revoke trigger on public.lab_layanan from anon;
revoke truncate on public.lab_layanan from anon;
revoke update on public.lab_layanan from anon;
revoke delete on public.lab_perawatan from anon;
revoke insert on public.lab_perawatan from anon;
revoke references on public.lab_perawatan from anon;
revoke select on public.lab_perawatan from anon;
revoke trigger on public.lab_perawatan from anon;
revoke truncate on public.lab_perawatan from anon;
revoke update on public.lab_perawatan from anon;
revoke delete on public.lab_permintaan from anon;
revoke insert on public.lab_permintaan from anon;
revoke references on public.lab_permintaan from anon;
revoke select on public.lab_permintaan from anon;
revoke trigger on public.lab_permintaan from anon;
revoke truncate on public.lab_permintaan from anon;
revoke update on public.lab_permintaan from anon;
revoke delete on public.lab_permintaan from authenticated;
revoke insert on public.lab_permintaan from authenticated;
revoke truncate on public.lab_permintaan from authenticated;
revoke delete on public.lab_pinjam from anon;
revoke insert on public.lab_pinjam from anon;
revoke references on public.lab_pinjam from anon;
revoke select on public.lab_pinjam from anon;
revoke trigger on public.lab_pinjam from anon;
revoke truncate on public.lab_pinjam from anon;
revoke update on public.lab_pinjam from anon;
revoke delete on public.lab_sertifikat from anon;
revoke insert on public.lab_sertifikat from anon;
revoke references on public.lab_sertifikat from anon;
revoke select on public.lab_sertifikat from anon;
revoke trigger on public.lab_sertifikat from anon;
revoke truncate on public.lab_sertifikat from anon;
revoke update on public.lab_sertifikat from anon;
revoke delete on public.laporan_semester from anon;
revoke insert on public.laporan_semester from anon;
revoke references on public.laporan_semester from anon;
revoke select on public.laporan_semester from anon;
revoke trigger on public.laporan_semester from anon;
revoke truncate on public.laporan_semester from anon;
revoke update on public.laporan_semester from anon;
revoke delete on public.laporan_semester from authenticated;
revoke insert on public.laporan_semester from authenticated;
revoke update on public.laporan_semester from authenticated;
revoke delete on public.layanan_kunci from anon;
revoke insert on public.layanan_kunci from anon;
revoke references on public.layanan_kunci from anon;
revoke select on public.layanan_kunci from anon;
revoke trigger on public.layanan_kunci from anon;
revoke truncate on public.layanan_kunci from anon;
revoke update on public.layanan_kunci from anon;
revoke delete on public.layanan_kunci from authenticated;
revoke insert on public.layanan_kunci from authenticated;
revoke references on public.layanan_kunci from authenticated;
revoke select on public.layanan_kunci from authenticated;
revoke trigger on public.layanan_kunci from authenticated;
revoke truncate on public.layanan_kunci from authenticated;
revoke update on public.layanan_kunci from authenticated;
revoke delete on public.layanan_nilai from anon;
revoke insert on public.layanan_nilai from anon;
revoke references on public.layanan_nilai from anon;
revoke select on public.layanan_nilai from anon;
revoke trigger on public.layanan_nilai from anon;
revoke truncate on public.layanan_nilai from anon;
revoke update on public.layanan_nilai from anon;
revoke delete on public.lowongan from anon;
revoke insert on public.lowongan from anon;
revoke references on public.lowongan from anon;
revoke select on public.lowongan from anon;
revoke trigger on public.lowongan from anon;
revoke truncate on public.lowongan from anon;
revoke update on public.lowongan from anon;
revoke delete on public.mahasiswa from anon;
revoke insert on public.mahasiswa from anon;
revoke references on public.mahasiswa from anon;
revoke select on public.mahasiswa from anon;
revoke trigger on public.mahasiswa from anon;
revoke truncate on public.mahasiswa from anon;
revoke update on public.mahasiswa from anon;
revoke delete on public.mahasiswa from authenticated;
revoke insert on public.mahasiswa from authenticated;
revoke truncate on public.mahasiswa from authenticated;
revoke update on public.mahasiswa from authenticated;
revoke delete on public.mahasiswa_semester from anon;
revoke insert on public.mahasiswa_semester from anon;
revoke references on public.mahasiswa_semester from anon;
revoke select on public.mahasiswa_semester from anon;
revoke trigger on public.mahasiswa_semester from anon;
revoke truncate on public.mahasiswa_semester from anon;
revoke update on public.mahasiswa_semester from anon;
revoke delete on public.mahasiswa_semester from authenticated;
revoke insert on public.mahasiswa_semester from authenticated;
revoke truncate on public.mahasiswa_semester from authenticated;
revoke update on public.mahasiswa_semester from authenticated;
revoke delete on public.masukan_mahasiswa from anon;
revoke insert on public.masukan_mahasiswa from anon;
revoke references on public.masukan_mahasiswa from anon;
revoke select on public.masukan_mahasiswa from anon;
revoke trigger on public.masukan_mahasiswa from anon;
revoke truncate on public.masukan_mahasiswa from anon;
revoke update on public.masukan_mahasiswa from anon;
revoke delete on public.mhs_ajakan_terkirim from anon;
revoke insert on public.mhs_ajakan_terkirim from anon;
revoke truncate on public.mhs_ajakan_terkirim from anon;
revoke update on public.mhs_ajakan_terkirim from anon;
revoke delete on public.mhs_ajakan_terkirim from authenticated;
revoke insert on public.mhs_ajakan_terkirim from authenticated;
revoke truncate on public.mhs_ajakan_terkirim from authenticated;
revoke update on public.mhs_ajakan_terkirim from authenticated;
revoke delete on public.mhs_email_alt from anon;
revoke insert on public.mhs_email_alt from anon;
revoke references on public.mhs_email_alt from anon;
revoke select on public.mhs_email_alt from anon;
revoke trigger on public.mhs_email_alt from anon;
revoke truncate on public.mhs_email_alt from anon;
revoke update on public.mhs_email_alt from anon;
revoke delete on public.mhs_email_alt_riwayat from anon;
revoke insert on public.mhs_email_alt_riwayat from anon;
revoke references on public.mhs_email_alt_riwayat from anon;
revoke select on public.mhs_email_alt_riwayat from anon;
revoke trigger on public.mhs_email_alt_riwayat from anon;
revoke truncate on public.mhs_email_alt_riwayat from anon;
revoke update on public.mhs_email_alt_riwayat from anon;
revoke delete on public.mhs_kabar_antre from anon;
revoke insert on public.mhs_kabar_antre from anon;
revoke references on public.mhs_kabar_antre from anon;
revoke select on public.mhs_kabar_antre from anon;
revoke trigger on public.mhs_kabar_antre from anon;
revoke truncate on public.mhs_kabar_antre from anon;
revoke update on public.mhs_kabar_antre from anon;
revoke delete on public.mhs_kabar_antre from authenticated;
revoke insert on public.mhs_kabar_antre from authenticated;
revoke references on public.mhs_kabar_antre from authenticated;
revoke select on public.mhs_kabar_antre from authenticated;
revoke trigger on public.mhs_kabar_antre from authenticated;
revoke truncate on public.mhs_kabar_antre from authenticated;
revoke update on public.mhs_kabar_antre from authenticated;
revoke delete on public.mk_koordinator_semester from anon;
revoke insert on public.mk_koordinator_semester from anon;
revoke references on public.mk_koordinator_semester from anon;
revoke select on public.mk_koordinator_semester from anon;
revoke trigger on public.mk_koordinator_semester from anon;
revoke truncate on public.mk_koordinator_semester from anon;
revoke update on public.mk_koordinator_semester from anon;
revoke delete on public.mk_padanan_sah from anon;
revoke insert on public.mk_padanan_sah from anon;
revoke references on public.mk_padanan_sah from anon;
revoke select on public.mk_padanan_sah from anon;
revoke trigger on public.mk_padanan_sah from anon;
revoke truncate on public.mk_padanan_sah from anon;
revoke update on public.mk_padanan_sah from anon;
revoke delete on public.mk_padanan_sah from authenticated;
revoke insert on public.mk_padanan_sah from authenticated;
revoke update on public.mk_padanan_sah from authenticated;
revoke delete on public.mk_padanan_sah_log from anon;
revoke insert on public.mk_padanan_sah_log from anon;
revoke references on public.mk_padanan_sah_log from anon;
revoke select on public.mk_padanan_sah_log from anon;
revoke trigger on public.mk_padanan_sah_log from anon;
revoke truncate on public.mk_padanan_sah_log from anon;
revoke update on public.mk_padanan_sah_log from anon;
revoke delete on public.mk_padanan_sah_log from authenticated;
revoke insert on public.mk_padanan_sah_log from authenticated;
revoke update on public.mk_padanan_sah_log from authenticated;
revoke delete on public.mk_rps from anon;
revoke insert on public.mk_rps from anon;
revoke references on public.mk_rps from anon;
revoke select on public.mk_rps from anon;
revoke trigger on public.mk_rps from anon;
revoke truncate on public.mk_rps from anon;
revoke update on public.mk_rps from anon;
revoke delete on public.mk_rps_pengesahan from anon;
revoke insert on public.mk_rps_pengesahan from anon;
revoke references on public.mk_rps_pengesahan from anon;
revoke select on public.mk_rps_pengesahan from anon;
revoke trigger on public.mk_rps_pengesahan from anon;
revoke truncate on public.mk_rps_pengesahan from anon;
revoke update on public.mk_rps_pengesahan from anon;
revoke delete on public.mk_rps_pengesahan from authenticated;
revoke insert on public.mk_rps_pengesahan from authenticated;
revoke update on public.mk_rps_pengesahan from authenticated;
revoke delete on public.mk_rps_review from anon;
revoke insert on public.mk_rps_review from anon;
revoke references on public.mk_rps_review from anon;
revoke select on public.mk_rps_review from anon;
revoke trigger on public.mk_rps_review from anon;
revoke truncate on public.mk_rps_review from anon;
revoke update on public.mk_rps_review from anon;
revoke delete on public.mk_rps_review from authenticated;
revoke insert on public.mk_rps_review from authenticated;
revoke update on public.mk_rps_review from authenticated;
revoke delete on public.mk_rps_riwayat from anon;
revoke insert on public.mk_rps_riwayat from anon;
revoke references on public.mk_rps_riwayat from anon;
revoke select on public.mk_rps_riwayat from anon;
revoke trigger on public.mk_rps_riwayat from anon;
revoke truncate on public.mk_rps_riwayat from anon;
revoke update on public.mk_rps_riwayat from anon;
revoke delete on public.mk_rps_tinjauan from anon;
revoke insert on public.mk_rps_tinjauan from anon;
revoke references on public.mk_rps_tinjauan from anon;
revoke select on public.mk_rps_tinjauan from anon;
revoke trigger on public.mk_rps_tinjauan from anon;
revoke truncate on public.mk_rps_tinjauan from anon;
revoke update on public.mk_rps_tinjauan from anon;
revoke delete on public.mk_rps_tinjauan from authenticated;
revoke delete on public.mk_rps_tinjauan_log from anon;
revoke insert on public.mk_rps_tinjauan_log from anon;
revoke references on public.mk_rps_tinjauan_log from anon;
revoke select on public.mk_rps_tinjauan_log from anon;
revoke trigger on public.mk_rps_tinjauan_log from anon;
revoke truncate on public.mk_rps_tinjauan_log from anon;
revoke update on public.mk_rps_tinjauan_log from anon;
revoke delete on public.mk_rps_tinjauan_log from authenticated;
revoke insert on public.mk_rps_tinjauan_log from authenticated;
revoke update on public.mk_rps_tinjauan_log from authenticated;
revoke delete on public.mk_rps_ttd from anon;
revoke insert on public.mk_rps_ttd from anon;
revoke references on public.mk_rps_ttd from anon;
revoke select on public.mk_rps_ttd from anon;
revoke trigger on public.mk_rps_ttd from anon;
revoke truncate on public.mk_rps_ttd from anon;
revoke update on public.mk_rps_ttd from anon;
revoke delete on public.mk_rps_ttd from authenticated;
revoke insert on public.mk_rps_ttd from authenticated;
revoke update on public.mk_rps_ttd from authenticated;
revoke delete on public.mk_silabus from anon;
revoke insert on public.mk_silabus from anon;
revoke references on public.mk_silabus from anon;
revoke select on public.mk_silabus from anon;
revoke trigger on public.mk_silabus from anon;
revoke truncate on public.mk_silabus from anon;
revoke update on public.mk_silabus from anon;
revoke delete on public.mk_silabus from authenticated;
revoke insert on public.mk_silabus from authenticated;
revoke update on public.mk_silabus from authenticated;
revoke delete on public.mk_silabus_log from anon;
revoke insert on public.mk_silabus_log from anon;
revoke references on public.mk_silabus_log from anon;
revoke select on public.mk_silabus_log from anon;
revoke trigger on public.mk_silabus_log from anon;
revoke truncate on public.mk_silabus_log from anon;
revoke update on public.mk_silabus_log from anon;
revoke delete on public.mk_silabus_log from authenticated;
revoke insert on public.mk_silabus_log from authenticated;
revoke update on public.mk_silabus_log from authenticated;
revoke delete on public.pemakaian_halaman from anon;
revoke insert on public.pemakaian_halaman from anon;
revoke references on public.pemakaian_halaman from anon;
revoke select on public.pemakaian_halaman from anon;
revoke trigger on public.pemakaian_halaman from anon;
revoke truncate on public.pemakaian_halaman from anon;
revoke update on public.pemakaian_halaman from anon;
revoke delete on public.pemakaian_halaman from authenticated;
revoke insert on public.pemakaian_halaman from authenticated;
revoke references on public.pemakaian_halaman from authenticated;
revoke select on public.pemakaian_halaman from authenticated;
revoke trigger on public.pemakaian_halaman from authenticated;
revoke truncate on public.pemakaian_halaman from authenticated;
revoke update on public.pemakaian_halaman from authenticated;
revoke delete on public.pemakaian_harian from anon;
revoke insert on public.pemakaian_harian from anon;
revoke references on public.pemakaian_harian from anon;
revoke select on public.pemakaian_harian from anon;
revoke trigger on public.pemakaian_harian from anon;
revoke truncate on public.pemakaian_harian from anon;
revoke update on public.pemakaian_harian from anon;
revoke delete on public.pemangku from anon;
revoke insert on public.pemangku from anon;
revoke references on public.pemangku from anon;
revoke select on public.pemangku from anon;
revoke trigger on public.pemangku from anon;
revoke truncate on public.pemangku from anon;
revoke update on public.pemangku from anon;
revoke delete on public.pemangku_masukan from anon;
revoke insert on public.pemangku_masukan from anon;
revoke references on public.pemangku_masukan from anon;
revoke select on public.pemangku_masukan from anon;
revoke trigger on public.pemangku_masukan from anon;
revoke truncate on public.pemangku_masukan from anon;
revoke update on public.pemangku_masukan from anon;
revoke delete on public.pengajuan_berkas from anon;
revoke insert on public.pengajuan_berkas from anon;
revoke references on public.pengajuan_berkas from anon;
revoke select on public.pengajuan_berkas from anon;
revoke trigger on public.pengajuan_berkas from anon;
revoke truncate on public.pengajuan_berkas from anon;
revoke update on public.pengajuan_berkas from anon;
revoke delete on public.pengajuan_berkas from authenticated;
revoke insert on public.pengajuan_berkas from authenticated;
revoke update on public.pengajuan_berkas from authenticated;
revoke delete on public.pengajuan_mahasiswa from anon;
revoke insert on public.pengajuan_mahasiswa from anon;
revoke references on public.pengajuan_mahasiswa from anon;
revoke select on public.pengajuan_mahasiswa from anon;
revoke trigger on public.pengajuan_mahasiswa from anon;
revoke truncate on public.pengajuan_mahasiswa from anon;
revoke update on public.pengajuan_mahasiswa from anon;
revoke delete on public.pengajuan_mahasiswa from authenticated;
revoke insert on public.pengajuan_mahasiswa from authenticated;
revoke update on public.pengajuan_mahasiswa from authenticated;
revoke delete on public.pengajuan_riwayat from anon;
revoke insert on public.pengajuan_riwayat from anon;
revoke references on public.pengajuan_riwayat from anon;
revoke select on public.pengajuan_riwayat from anon;
revoke trigger on public.pengajuan_riwayat from anon;
revoke truncate on public.pengajuan_riwayat from anon;
revoke update on public.pengajuan_riwayat from anon;
revoke delete on public.pengajuan_riwayat from authenticated;
revoke insert on public.pengajuan_riwayat from authenticated;
revoke update on public.pengajuan_riwayat from authenticated;
revoke delete on public.pengajuan_token_lain from anon;
revoke insert on public.pengajuan_token_lain from anon;
revoke references on public.pengajuan_token_lain from anon;
revoke select on public.pengajuan_token_lain from anon;
revoke trigger on public.pengajuan_token_lain from anon;
revoke truncate on public.pengajuan_token_lain from anon;
revoke update on public.pengajuan_token_lain from anon;
revoke delete on public.pengajuan_token_lain from authenticated;
revoke insert on public.pengajuan_token_lain from authenticated;
revoke references on public.pengajuan_token_lain from authenticated;
revoke select on public.pengajuan_token_lain from authenticated;
revoke trigger on public.pengajuan_token_lain from authenticated;
revoke truncate on public.pengajuan_token_lain from authenticated;
revoke update on public.pengajuan_token_lain from authenticated;
revoke delete on public.peringatan_keamanan from anon;
revoke insert on public.peringatan_keamanan from anon;
revoke references on public.peringatan_keamanan from anon;
revoke select on public.peringatan_keamanan from anon;
revoke trigger on public.peringatan_keamanan from anon;
revoke truncate on public.peringatan_keamanan from anon;
revoke update on public.peringatan_keamanan from anon;
revoke delete on public.peringatan_keamanan from authenticated;
revoke insert on public.peringatan_keamanan from authenticated;
revoke truncate on public.peringatan_keamanan from authenticated;
revoke update on public.peringatan_keamanan from authenticated;
revoke delete on public.perwalian_catatan from anon;
revoke insert on public.perwalian_catatan from anon;
revoke references on public.perwalian_catatan from anon;
revoke select on public.perwalian_catatan from anon;
revoke trigger on public.perwalian_catatan from anon;
revoke truncate on public.perwalian_catatan from anon;
revoke update on public.perwalian_catatan from anon;
revoke truncate on public.perwalian_catatan from authenticated;
revoke update on public.perwalian_catatan from authenticated;
revoke delete on public.pintasan_saya from anon;
revoke insert on public.pintasan_saya from anon;
revoke references on public.pintasan_saya from anon;
revoke select on public.pintasan_saya from anon;
revoke trigger on public.pintasan_saya from anon;
revoke truncate on public.pintasan_saya from anon;
revoke update on public.pintasan_saya from anon;
revoke select on public.rapat from anon;
revoke select on public.rapat from authenticated;
revoke delete on public.ref_cpl from anon;
revoke insert on public.ref_cpl from anon;
revoke references on public.ref_cpl from anon;
revoke select on public.ref_cpl from anon;
revoke trigger on public.ref_cpl from anon;
revoke truncate on public.ref_cpl from anon;
revoke update on public.ref_cpl from anon;
revoke delete on public.ref_cpl_korelasi from anon;
revoke insert on public.ref_cpl_korelasi from anon;
revoke references on public.ref_cpl_korelasi from anon;
revoke select on public.ref_cpl_korelasi from anon;
revoke trigger on public.ref_cpl_korelasi from anon;
revoke truncate on public.ref_cpl_korelasi from anon;
revoke update on public.ref_cpl_korelasi from anon;
revoke delete on public.ref_mk_cpl from anon;
revoke insert on public.ref_mk_cpl from anon;
revoke references on public.ref_mk_cpl from anon;
revoke select on public.ref_mk_cpl from anon;
revoke trigger on public.ref_mk_cpl from anon;
revoke truncate on public.ref_mk_cpl from anon;
revoke update on public.ref_mk_cpl from anon;
revoke delete on public.ref_mk_padanan from anon;
revoke insert on public.ref_mk_padanan from anon;
revoke references on public.ref_mk_padanan from anon;
revoke select on public.ref_mk_padanan from anon;
revoke trigger on public.ref_mk_padanan from anon;
revoke truncate on public.ref_mk_padanan from anon;
revoke update on public.ref_mk_padanan from anon;
revoke delete on public.sdm_rencana from anon;
revoke insert on public.sdm_rencana from anon;
revoke references on public.sdm_rencana from anon;
revoke select on public.sdm_rencana from anon;
revoke trigger on public.sdm_rencana from anon;
revoke truncate on public.sdm_rencana from anon;
revoke update on public.sdm_rencana from anon;
revoke delete on public.sidik_pdf from anon;
revoke insert on public.sidik_pdf from anon;
revoke references on public.sidik_pdf from anon;
revoke select on public.sidik_pdf from anon;
revoke trigger on public.sidik_pdf from anon;
revoke truncate on public.sidik_pdf from anon;
revoke update on public.sidik_pdf from anon;
revoke delete on public.sidik_pdf from authenticated;
revoke insert on public.sidik_pdf from authenticated;
revoke references on public.sidik_pdf from authenticated;
revoke trigger on public.sidik_pdf from authenticated;
revoke truncate on public.sidik_pdf from authenticated;
revoke update on public.sidik_pdf from authenticated;
revoke delete on public.soal_validasi from anon;
revoke insert on public.soal_validasi from anon;
revoke references on public.soal_validasi from anon;
revoke select on public.soal_validasi from anon;
revoke trigger on public.soal_validasi from anon;
revoke truncate on public.soal_validasi from anon;
revoke update on public.soal_validasi from anon;
revoke delete on public.soal_validasi from authenticated;
revoke insert on public.soal_validasi from authenticated;
revoke update on public.soal_validasi from authenticated;
revoke delete on public.status_sistem from anon;
revoke insert on public.status_sistem from anon;
revoke references on public.status_sistem from anon;
revoke select on public.status_sistem from anon;
revoke trigger on public.status_sistem from anon;
revoke truncate on public.status_sistem from anon;
revoke update on public.status_sistem from anon;
revoke delete on public.surat from anon;
revoke insert on public.surat from anon;
revoke references on public.surat from anon;
revoke select on public.surat from anon;
revoke trigger on public.surat from anon;
revoke truncate on public.surat from anon;
revoke update on public.surat from anon;
revoke delete on public.surat_jejak from anon;
revoke insert on public.surat_jejak from anon;
revoke references on public.surat_jejak from anon;
revoke select on public.surat_jejak from anon;
revoke trigger on public.surat_jejak from anon;
revoke truncate on public.surat_jejak from anon;
revoke update on public.surat_jejak from anon;
revoke delete on public.surat_jenis from anon;
revoke insert on public.surat_jenis from anon;
revoke references on public.surat_jenis from anon;
revoke select on public.surat_jenis from anon;
revoke trigger on public.surat_jenis from anon;
revoke truncate on public.surat_jenis from anon;
revoke update on public.surat_jenis from anon;
revoke delete on public.surat_kabar from anon;
revoke insert on public.surat_kabar from anon;
revoke references on public.surat_kabar from anon;
revoke select on public.surat_kabar from anon;
revoke trigger on public.surat_kabar from anon;
revoke truncate on public.surat_kabar from anon;
revoke update on public.surat_kabar from anon;
revoke delete on public.surat_kabar from authenticated;
revoke insert on public.surat_kabar from authenticated;
revoke references on public.surat_kabar from authenticated;
revoke select on public.surat_kabar from authenticated;
revoke trigger on public.surat_kabar from authenticated;
revoke truncate on public.surat_kabar from authenticated;
revoke update on public.surat_kabar from authenticated;
revoke delete on public.surat_nomor_urut from anon;
revoke insert on public.surat_nomor_urut from anon;
revoke references on public.surat_nomor_urut from anon;
revoke select on public.surat_nomor_urut from anon;
revoke trigger on public.surat_nomor_urut from anon;
revoke truncate on public.surat_nomor_urut from anon;
revoke update on public.surat_nomor_urut from anon;
revoke delete on public.ta_arsip from anon;
revoke insert on public.ta_arsip from anon;
revoke references on public.ta_arsip from anon;
revoke select on public.ta_arsip from anon;
revoke trigger on public.ta_arsip from anon;
revoke truncate on public.ta_arsip from anon;
revoke update on public.ta_arsip from anon;
revoke delete on public.ta_arsip from authenticated;
revoke insert on public.ta_arsip from authenticated;
revoke truncate on public.ta_arsip from authenticated;
revoke update on public.ta_arsip from authenticated;
revoke delete on public.ta_berkas from anon;
revoke insert on public.ta_berkas from anon;
revoke references on public.ta_berkas from anon;
revoke select on public.ta_berkas from anon;
revoke trigger on public.ta_berkas from anon;
revoke truncate on public.ta_berkas from anon;
revoke update on public.ta_berkas from anon;
revoke delete on public.ta_berkas from authenticated;
revoke truncate on public.ta_berkas from authenticated;
revoke delete on public.ta_bimbingan from anon;
revoke insert on public.ta_bimbingan from anon;
revoke references on public.ta_bimbingan from anon;
revoke select on public.ta_bimbingan from anon;
revoke trigger on public.ta_bimbingan from anon;
revoke truncate on public.ta_bimbingan from anon;
revoke update on public.ta_bimbingan from anon;
revoke delete on public.ta_bimbingan from authenticated;
revoke insert on public.ta_bimbingan from authenticated;
revoke truncate on public.ta_bimbingan from authenticated;
revoke update on public.ta_bimbingan from authenticated;
revoke delete on public.ta_kecuali_urutan from anon;
revoke insert on public.ta_kecuali_urutan from anon;
revoke references on public.ta_kecuali_urutan from anon;
revoke select on public.ta_kecuali_urutan from anon;
revoke trigger on public.ta_kecuali_urutan from anon;
revoke truncate on public.ta_kecuali_urutan from anon;
revoke update on public.ta_kecuali_urutan from anon;
revoke delete on public.ta_kecuali_urutan from authenticated;
revoke insert on public.ta_kecuali_urutan from authenticated;
revoke truncate on public.ta_kecuali_urutan from authenticated;
revoke update on public.ta_kecuali_urutan from authenticated;
revoke delete on public.ta_kk_dekat from anon;
revoke insert on public.ta_kk_dekat from anon;
revoke references on public.ta_kk_dekat from anon;
revoke select on public.ta_kk_dekat from anon;
revoke trigger on public.ta_kk_dekat from anon;
revoke truncate on public.ta_kk_dekat from anon;
revoke update on public.ta_kk_dekat from anon;
revoke delete on public.ta_kk_dekat from authenticated;
revoke insert on public.ta_kk_dekat from authenticated;
revoke update on public.ta_kk_dekat from authenticated;
revoke delete on public.ta_kuota from anon;
revoke insert on public.ta_kuota from anon;
revoke references on public.ta_kuota from anon;
revoke select on public.ta_kuota from anon;
revoke trigger on public.ta_kuota from anon;
revoke truncate on public.ta_kuota from anon;
revoke update on public.ta_kuota from anon;
revoke delete on public.ta_kuota from authenticated;
revoke insert on public.ta_kuota from authenticated;
revoke update on public.ta_kuota from authenticated;
revoke delete on public.ta_nilai from anon;
revoke insert on public.ta_nilai from anon;
revoke references on public.ta_nilai from anon;
revoke select on public.ta_nilai from anon;
revoke trigger on public.ta_nilai from anon;
revoke truncate on public.ta_nilai from anon;
revoke update on public.ta_nilai from anon;
revoke delete on public.ta_nilai from authenticated;
revoke insert on public.ta_nilai from authenticated;
revoke truncate on public.ta_nilai from authenticated;
revoke update on public.ta_nilai from authenticated;
revoke delete on public.ta_pengingat_terkirim from anon;
revoke insert on public.ta_pengingat_terkirim from anon;
revoke truncate on public.ta_pengingat_terkirim from anon;
revoke update on public.ta_pengingat_terkirim from anon;
revoke delete on public.ta_pengingat_terkirim from authenticated;
revoke insert on public.ta_pengingat_terkirim from authenticated;
revoke truncate on public.ta_pengingat_terkirim from authenticated;
revoke update on public.ta_pengingat_terkirim from authenticated;
revoke delete on public.ta_rubrik from anon;
revoke insert on public.ta_rubrik from anon;
revoke references on public.ta_rubrik from anon;
revoke select on public.ta_rubrik from anon;
revoke trigger on public.ta_rubrik from anon;
revoke truncate on public.ta_rubrik from anon;
revoke update on public.ta_rubrik from anon;
revoke delete on public.ta_rubrik from authenticated;
revoke insert on public.ta_rubrik from authenticated;
revoke truncate on public.ta_rubrik from authenticated;
revoke update on public.ta_rubrik from authenticated;
revoke delete on public.ta_syarat_bimbingan from anon;
revoke insert on public.ta_syarat_bimbingan from anon;
revoke references on public.ta_syarat_bimbingan from anon;
revoke select on public.ta_syarat_bimbingan from anon;
revoke trigger on public.ta_syarat_bimbingan from anon;
revoke truncate on public.ta_syarat_bimbingan from anon;
revoke update on public.ta_syarat_bimbingan from anon;
revoke delete on public.ta_syarat_bimbingan from authenticated;
revoke insert on public.ta_syarat_bimbingan from authenticated;
revoke truncate on public.ta_syarat_bimbingan from authenticated;
revoke delete on public.ta_ubah from anon;
revoke insert on public.ta_ubah from anon;
revoke references on public.ta_ubah from anon;
revoke select on public.ta_ubah from anon;
revoke trigger on public.ta_ubah from anon;
revoke truncate on public.ta_ubah from anon;
revoke update on public.ta_ubah from anon;
revoke delete on public.ta_ubah from authenticated;
revoke insert on public.ta_ubah from authenticated;
revoke references on public.ta_ubah from authenticated;
revoke select on public.ta_ubah from authenticated;
revoke trigger on public.ta_ubah from authenticated;
revoke truncate on public.ta_ubah from authenticated;
revoke update on public.ta_ubah from authenticated;
revoke delete on public.ta_ubah_ttd from anon;
revoke insert on public.ta_ubah_ttd from anon;
revoke references on public.ta_ubah_ttd from anon;
revoke select on public.ta_ubah_ttd from anon;
revoke trigger on public.ta_ubah_ttd from anon;
revoke truncate on public.ta_ubah_ttd from anon;
revoke update on public.ta_ubah_ttd from anon;
revoke delete on public.ta_ubah_ttd from authenticated;
revoke insert on public.ta_ubah_ttd from authenticated;
revoke references on public.ta_ubah_ttd from authenticated;
revoke select on public.ta_ubah_ttd from authenticated;
revoke trigger on public.ta_ubah_ttd from authenticated;
revoke truncate on public.ta_ubah_ttd from authenticated;
revoke update on public.ta_ubah_ttd from authenticated;
revoke delete on public.testimoni from anon;
revoke insert on public.testimoni from anon;
revoke references on public.testimoni from anon;
revoke select on public.testimoni from anon;
revoke trigger on public.testimoni from anon;
revoke truncate on public.testimoni from anon;
revoke update on public.testimoni from anon;
revoke delete on public.ttd_dokumen from anon;
revoke insert on public.ttd_dokumen from anon;
revoke references on public.ttd_dokumen from anon;
revoke select on public.ttd_dokumen from anon;
revoke trigger on public.ttd_dokumen from anon;
revoke truncate on public.ttd_dokumen from anon;
revoke update on public.ttd_dokumen from anon;
revoke delete on public.ttd_dokumen from authenticated;
revoke insert on public.ttd_dokumen from authenticated;
revoke references on public.ttd_dokumen from authenticated;
revoke trigger on public.ttd_dokumen from authenticated;
revoke truncate on public.ttd_dokumen from authenticated;
revoke update on public.ttd_dokumen from authenticated;
revoke delete on public.ttd_qr from anon;
revoke insert on public.ttd_qr from anon;
revoke references on public.ttd_qr from anon;
revoke select on public.ttd_qr from anon;
revoke trigger on public.ttd_qr from anon;
revoke truncate on public.ttd_qr from anon;
revoke update on public.ttd_qr from anon;
revoke delete on public.ttd_qr from authenticated;
revoke insert on public.ttd_qr from authenticated;
revoke references on public.ttd_qr from authenticated;
revoke trigger on public.ttd_qr from authenticated;
revoke truncate on public.ttd_qr from authenticated;
revoke update on public.ttd_qr from authenticated;
revoke delete on public.ttd_spesimen from anon;
revoke insert on public.ttd_spesimen from anon;
revoke references on public.ttd_spesimen from anon;
revoke select on public.ttd_spesimen from anon;
revoke trigger on public.ttd_spesimen from anon;
revoke truncate on public.ttd_spesimen from anon;
revoke update on public.ttd_spesimen from anon;
revoke delete on public.ttd_spesimen from authenticated;
revoke insert on public.ttd_spesimen from authenticated;
revoke references on public.ttd_spesimen from authenticated;
revoke trigger on public.ttd_spesimen from authenticated;
revoke truncate on public.ttd_spesimen from authenticated;
revoke update on public.ttd_spesimen from authenticated;
revoke delete on public.ujian_jadwal from anon;
revoke insert on public.ujian_jadwal from anon;
revoke references on public.ujian_jadwal from anon;
revoke select on public.ujian_jadwal from anon;
revoke trigger on public.ujian_jadwal from anon;
revoke truncate on public.ujian_jadwal from anon;
revoke update on public.ujian_jadwal from anon;
revoke delete on public.ujian_pengawas from anon;
revoke insert on public.ujian_pengawas from anon;
revoke references on public.ujian_pengawas from anon;
revoke select on public.ujian_pengawas from anon;
revoke trigger on public.ujian_pengawas from anon;
revoke truncate on public.ujian_pengawas from anon;
revoke update on public.ujian_pengawas from anon;
revoke delete on public.yudisium_berkas from anon;
revoke insert on public.yudisium_berkas from anon;
revoke references on public.yudisium_berkas from anon;
revoke select on public.yudisium_berkas from anon;
revoke trigger on public.yudisium_berkas from anon;
revoke truncate on public.yudisium_berkas from anon;
revoke update on public.yudisium_berkas from anon;
revoke delete on public.yudisium_kabar from anon;
revoke insert on public.yudisium_kabar from anon;
revoke references on public.yudisium_kabar from anon;
revoke select on public.yudisium_kabar from anon;
revoke trigger on public.yudisium_kabar from anon;
revoke truncate on public.yudisium_kabar from anon;
revoke update on public.yudisium_kabar from anon;
revoke delete on public.yudisium_kabar from authenticated;
revoke insert on public.yudisium_kabar from authenticated;
revoke references on public.yudisium_kabar from authenticated;
revoke select on public.yudisium_kabar from authenticated;
revoke trigger on public.yudisium_kabar from authenticated;
revoke truncate on public.yudisium_kabar from authenticated;
revoke update on public.yudisium_kabar from authenticated;
revoke delete on public.yudisium_periode from anon;
revoke insert on public.yudisium_periode from anon;
revoke references on public.yudisium_periode from anon;
revoke select on public.yudisium_periode from anon;
revoke trigger on public.yudisium_periode from anon;
revoke truncate on public.yudisium_periode from anon;
revoke update on public.yudisium_periode from anon;
revoke delete on public.yudisium_periode from authenticated;
revoke references on public.yudisium_periode from authenticated;
revoke trigger on public.yudisium_periode from authenticated;
revoke truncate on public.yudisium_periode from authenticated;
revoke delete on public.yudisium_salinan from anon;
revoke insert on public.yudisium_salinan from anon;
revoke references on public.yudisium_salinan from anon;
revoke select on public.yudisium_salinan from anon;
revoke trigger on public.yudisium_salinan from anon;
revoke truncate on public.yudisium_salinan from anon;
revoke update on public.yudisium_salinan from anon;
revoke delete on public.yudisium_salinan from authenticated;
revoke insert on public.yudisium_salinan from authenticated;
revoke references on public.yudisium_salinan from authenticated;
revoke trigger on public.yudisium_salinan from authenticated;
revoke truncate on public.yudisium_salinan from authenticated;
revoke update on public.yudisium_salinan from authenticated;
grant update (tanggal, jenis, cara, topik, tindak_lanjut, diperbarui) on public.perwalian_catatan to authenticated;
grant select (id, judul, jenis, tanggal, mulai, selesai, tempat, pimpinan, notulis, agenda, terbatas, status, dokumen_id, token_hadir, hadir_sampai, dibuat_oleh, oleh, dibuat, diperbarui) on public.rapat to authenticated;

-- Penyimpanan berkas
insert into storage.buckets (id, name, public) values ('bukti', 'bukti', false)
  on conflict (id) do nothing;
create policy bukti_baca on storage.objects as permissive for select to authenticated
  using (((bucket_id = 'bukti'::text) AND (public.me() IS NOT NULL)));
create policy bukti_hapus on storage.objects as permissive for delete to authenticated
  using (((bucket_id = 'bukti'::text) AND (((storage.foldername(name))[1] = (public.me())::text) OR public.is_admin())));

-- =====================================================================
--  284 — Hapus dosen dari Kelola dosen (pemilik 2026-12-15)
--
--  Untuk salah input atau baris ganda. Dosen yang datanya sudah dipakai TIDAK bisa dihapus lewat jalan ini: banyak
--  tabel memakai "on delete cascade" (karya_penulis, kelas_dosen, hibah_tim, ...) atau "set null" (pengesah RPS,
--  pembimbing TA, ...), jadi penghapusan biasa menghilangkan data tanpa peringatan. Yang pindah: nonaktifkan.
--
--    dosen_terpakai(p_dosen uuid) -> (tabel, kolom, jumlah)   khusus admin; kosong = boleh dihapus.
--        Relasi dibaca dari katalog (foreign key ke dosen), jadi tabel baru ikut diperiksa; ditambah kolom
--        teks NIDN, email penugasan, dan larik penguji/pembimbing yang tidak punya foreign key.
--        Tidak dihitung: pemakaian_halaman dan pintasan_saya (catatan pribadi, ikut terhapus).
--    hapus_dosen(p_dosen uuid) -> nama yang dihapus            khusus admin; bukan akun sendiri; menolak bila terpakai.
--
--  Penghapusan tercatat di jejak (trigger catat_jejak). Aman dijalankan ulang.
-- =====================================================================

create or replace function public.dosen_terpakai(p_dosen uuid)
returns table (tabel text, kolom text, jumlah bigint)
language plpgsql stable security definer set search_path = public as $$
declare d dosen; r record; v_n bigint;
begin
  if not is_admin() then raise exception 'Khusus admin.'; end if;
  select * into d from dosen where id = p_dosen;
  if d.id is null then raise exception 'Dosen tidak ditemukan.'; end if;
  for r in
    -- foreign key ke dosen (id atau nidn)
    select c.relname::text as t, a.attname::text as k, 'sama' as cara,
           case when f.attname = 'nidn' then d.nidn else d.id::text end as nilai
      from pg_constraint x
      join pg_class c on c.oid = x.conrelid
      join pg_attribute a on a.attrelid = x.conrelid and a.attnum = x.conkey[1]
      join pg_attribute f on f.attrelid = x.confrelid and f.attnum = x.confkey[1]
     where x.contype = 'f' and x.confrelid = 'public.dosen'::regclass
       and c.relname not in ('pemakaian_halaman', 'pintasan_saya')
    union
    -- kolom teks berisi NIDN, tanpa foreign key
    select k.table_name::text, k.column_name::text, 'sama', d.nidn
      from information_schema.columns k
      join information_schema.tables t on t.table_schema = k.table_schema and t.table_name = k.table_name and t.table_type = 'BASE TABLE'
     where k.table_schema = 'public' and k.data_type = 'text' and k.column_name like '%nidn%' and k.table_name <> 'dosen'
    union
    -- penugasan lewat email, dan larik NIDN atau id
    select k.table_name::text, k.column_name::text, m.cara, m.nilai
      from (values ('led_penugasan', 'email', 'email', d.email), ('cpl_kelas', 'dosen_email', 'email', d.email),
                   ('ami_temuan', 'pj_email', 'email', d.email),
                   ('jadwal_ta', 'pembimbing', 'larik', d.nidn), ('jadwal_ta', 'penguji', 'larik', d.nidn),
                   ('pengajuan_mahasiswa', 'ta_penguji', 'larik', d.nidn),
                   ('lkps_prestasi_mahasiswa', 'pembimbing', 'larik', d.nidn),
                   ('surat', 'dosen_ids', 'larik', d.id::text)) as m(t, k, cara, nilai)
      join information_schema.columns k on k.table_schema = 'public' and k.table_name = m.t and k.column_name = m.k
     where m.nilai is not null
    order by 1, 2
  loop
    execute format(case r.cara
        when 'larik' then 'select count(*) from public.%I where $1 = any(%I::text[])'
        when 'email' then 'select count(*) from public.%I where lower(%I) = lower($1)'
        else 'select count(*) from public.%I where %I::text = $1' end, r.t, r.k) into v_n using r.nilai;
    if v_n > 0 then tabel := r.t; kolom := r.k; jumlah := v_n; return next; end if;
  end loop;
end $$;

create or replace function public.hapus_dosen(p_dosen uuid)
returns text language plpgsql security definer set search_path = public as $$
declare d dosen; v_pakai text;
begin
  if not is_admin() then raise exception 'Khusus admin.'; end if;
  select * into d from dosen where id = p_dosen for update;
  if d.id is null then raise exception 'Dosen tidak ditemukan.'; end if;
  if d.id = me() then raise exception 'Akun Anda sendiri tidak bisa dihapus.'; end if;
  select string_agg(t.tabel || '.' || t.kolom || ' (' || t.jumlah || ')', ', ') into v_pakai from dosen_terpakai(p_dosen) t;
  if v_pakai is not null then
    raise exception '% sudah dipakai di: %. Nonaktifkan saja.', d.nama, v_pakai; end if;
  delete from dosen where id = p_dosen;
  return d.nama;
end $$;

revoke all on function public.dosen_terpakai(uuid) from public, anon;
revoke all on function public.hapus_dosen(uuid) from public, anon;
grant execute on function public.dosen_terpakai(uuid) to authenticated;
grant execute on function public.hapus_dosen(uuid) to authenticated;
