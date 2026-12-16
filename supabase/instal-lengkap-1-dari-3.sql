-- instal-lengkap bagian 1 dari 3 (paket f38a7bec). Jalankan berurutan mulai bagian 1, masing-masing SEKALI, tiap bagian di tab New query baru (panduan tahap 4).
-- Hasil pemeriksaan setelah bagian terakhir: tabel 192, policy 365.
-- =====================================================================
--  INSTAL-LENGKAP.SQL: seluruh tabel situs dalam satu berkas.
--
--  Jalankan SEKALI di SQL Editor Supabase pada proyek KOSONG. Berkas ini
--  tidak menghapus apa pun: kalau tabelnya sudah ada, ia berhenti dengan
--  galat "already exists" dan data tetap aman.
--
--  Dibuat otomatis oleh tools/make_full_schema.mjs. Jangan disunting tangan.
-- =====================================================================

create extension if not exists "pgcrypto" with schema extensions;

SELECT pg_catalog.set_config('search_path', '', false);
SET check_function_bodies = false;
SET client_min_messages = warning;

CREATE FUNCTION public._terapkan_karya(k uuid, d jsonb) RETURNS void
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $_$
declare
  boleh constant text[] := array['judul', 'kategori', 'jenis', 'tahun', 'bulan',
    'induk_id', 'nama_terbitan', 'tingkat', 'indeksasi', 'doi', 'url', 'skema_kode',
    'nama_pemberi_dana', 'besaran_dana', 'keterangan', 'sub_jenis', 'mata_kuliah',
    'kerjasama_id', 'tkt', 'nomor_tkt', 'jumlah_sitasi', 'tema_id', 'keterlibatan_mhs',
    'bukti_integrasi', 'sesuai_rps', 'manfaat_ks', 'mulai_ks', 'selesai_ks', 'jenis_bukti_ks',
    'sdgs', 'volume', 'nomor', 'halaman',
    'penulis_luar',   -- 247
    'urutan_penulis'];   -- 279
  r     public.karya;
  kat   text;
  kolom text[];
begin
  select kategori into kat from public.karya where id = k;
  if kat is null then raise exception 'Karya tidak ditemukan.'; end if;

  if d ? 'karya' then
    r := jsonb_populate_record(null::public.karya, d -> 'karya');
    select array_agg(x) into kolom
      from jsonb_object_keys(d -> 'karya') x where x = any(boleh);
    -- Kategori hanya boleh bertukar antara penelitian dan PkM (satu form).
    if 'kategori' = any(kolom) and not (kat in ('penelitian', 'pkm')
        and r.kategori in ('penelitian', 'pkm')) then
      raise exception 'Kategori hanya bisa diubah antara penelitian dan PkM.';
    end if;
    -- 247: daftar kosong/null tersimpan sebagai daftar kosong (kolom not null).
    if 'penulis_luar' = any(kolom) then r.penulis_luar := coalesce(r.penulis_luar, '{}'); end if;
    if 'urutan_penulis' = any(kolom) then r.urutan_penulis := coalesce(r.urutan_penulis, '{}'); end if;   -- 279
    if kolom is not null then
      execute format('update public.karya set %s where id = $2',
        (select string_agg(format('%1$I = ($1).%1$I', c), ', ') from unnest(kolom) c))
        using r, k;
    end if;
  end if;

  if d ? 'penulis' then
    if jsonb_array_length(d -> 'penulis') < 1 then
      raise exception 'Karya harus punya sedikitnya satu penulis dari prodi.';
    end if;
    delete from public.karya_penulis where karya_id = k;
    insert into public.karya_penulis (karya_id, dosen_id, peran, korespondensi, ditambahkan_sendiri)
      select k, x.dosen_id, coalesce(x.peran, 'anggota'), coalesce(x.korespondensi, false), false
      from jsonb_to_recordset(d -> 'penulis') as x(dosen_id uuid, peran text, korespondensi boolean);
  end if;

  if d ? 'mitra' then
    delete from public.karya_mitra where karya_id = k;
    insert into public.karya_mitra (karya_id, institusi, tingkat, negara)
      select k, x.institusi, x.tingkat, nullif(trim(x.negara), '')
      from jsonb_to_recordset(d -> 'mitra') as x(institusi text, tingkat text, negara text);
  end if;

  if d ? 'mahasiswa' then
    delete from public.karya_mahasiswa where karya_id = k;
    insert into public.karya_mahasiswa (karya_id, nim, nama, peran, korespondensi)
      select k, x.nim, x.nama, coalesce(x.peran, 'anggota'), coalesce(x.korespondensi, false)
      from jsonb_to_recordset(d -> 'mahasiswa') as x(nim text, nama text, peran text, korespondensi boolean);
  end if;
end $_$;

CREATE FUNCTION public.admin_dosen() RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  select exists (select 1 from public.dosen d
    where lower(d.email) = public.email_saya() and d.aktif and d.peran = 'admin' and (d.dtps or d.kategori is not null))
$$;

CREATE FUNCTION public.agenda_cap() RETURNS trigger
    LANGUAGE plpgsql
    SET search_path TO 'public'
    AS $$
begin
  if tg_op = 'UPDATE' then new.dibuat := old.dibuat; end if;
  new.diperbarui := now();
  return new;
end $$;

CREATE FUNCTION public.agenda_ulang() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
begin
  if new.status in ('selesai', 'diabaikan') and new.ulang_tahun is not null
     and (tg_op = 'INSERT' or old.status = 'terbuka') then
    insert into agenda_tugas (judul, keterangan, kelompok, mulai, tenggat, tautan, status, ulang_tahun, asal_id, oleh)
    values (new.judul, new.keterangan, new.kelompok, (new.mulai + make_interval(years => new.ulang_tahun))::date,
            (new.tenggat + make_interval(years => new.ulang_tahun))::date, new.tautan, 'terbuka', new.ulang_tahun, new.id,
            'otomatis: periode berikutnya')
    on conflict (asal_id) do nothing;
  end if;
  return new;
end $$;

CREATE FUNCTION public.ajukan_karya(k uuid) RETURNS void
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare
  r public.karya;
begin
  select * into r from public.karya where id = k;
  if not found then raise exception 'Karya tidak ditemukan.'; end if;
  if r.status <> 'draf' then raise exception 'Hanya draf yang bisa diajukan.'; end if;
  if not (r.dilaporkan_oleh = public.me() or public.penulis_karya(k)) then
    raise exception 'Hanya penulis karya ini yang bisa mengajukannya.';
  end if;
  if r.tingkat is null then raise exception 'Lengkapi tingkat karya sebelum diajukan.'; end if;
  update public.karya set status = 'diajukan', catatan = null where id = k;
end $$;

CREATE FUNCTION public.ajukan_permintaan_uji(p_lab bigint, p_layanan bigint, p_nama text, p_instansi text, p_email text, p_telepon text, p_jumlah integer, p_rincian text, p_tanggal date, p_jebakan text DEFAULT NULL::text) RETURNS text
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $_$
declare v_lab laboratorium; v_ly lab_layanan; v_email text := lower(btrim(coalesce(p_email, '')));
  v_tel text := nullif(btrim(coalesce(p_telepon, '')), ''); v_rinci text := btrim(coalesce(p_rincian, ''));
  v_hari date := (now() at time zone 'Asia/Jakarta')::date; v_kode text;
begin
  if coalesce(btrim(p_jebakan), '') <> '' then return public.masukan_kode(); end if;
  select * into v_lab from laboratorium where id = p_lab;
  if v_lab.id is null or not v_lab.tampil
     or not exists (select 1 from lab_layanan s where s.laboratorium_id = v_lab.id and s.tampil) then
    raise exception 'Laboratorium ini tidak sedang menerima permintaan pengujian.'; end if;
  if p_layanan is not null then
    select * into v_ly from lab_layanan where id = p_layanan and laboratorium_id = v_lab.id and tampil;
    if v_ly.id is null then raise exception 'Layanan tidak ditemukan di laboratorium ini.'; end if;
  end if;
  if length(btrim(coalesce(p_nama, ''))) < 2 then raise exception 'Tulis nama lengkap.'; end if;
  if v_email !~ '^[^@\s]+@[^@\s]+\.[^@\s]+$' or length(v_email) > 200 then raise exception 'Alamat email tidak sah.'; end if;
  if v_tel is not null and v_tel !~ '^[0-9+() .-]{6,30}$' then raise exception 'Nomor telepon tidak sah.'; end if;
  if p_jumlah is not null and (p_jumlah < 1 or p_jumlah > 100000) then raise exception 'Jumlah contoh tidak sah.'; end if;
  if length(v_rinci) < 10 then raise exception 'Jelaskan kebutuhan pengujian (minimal 10 huruf).'; end if;
  if length(v_rinci) > 2000 then raise exception 'Rincian paling banyak 2000 huruf.'; end if;
  if p_tanggal is not null and p_tanggal < v_hari then raise exception 'Rencana tanggal tidak boleh sebelum hari ini.'; end if;
  if (select count(*) from lab_permintaan p where lower(p.email) = v_email and p.status = 'baru') >= 3 then
    raise exception 'Email ini sudah punya 3 permintaan yang belum ditanggapi. Tunggu tanggapan laboratorium dulu.'; end if;
  if (select count(*) from lab_permintaan p where p.diajukan_pada > now() - interval '1 hour') >= 60 then
    raise exception 'Terlalu banyak permintaan saat ini. Coba lagi satu jam lagi.'; end if;
  insert into lab_permintaan (laboratorium_id, layanan_id, layanan_nama, nama, instansi, email, telepon, jumlah_contoh, rincian,
                              rencana_tanggal, kode, oleh)
  values (v_lab.id, v_ly.id, coalesce(v_ly.nama, 'Pengujian lain (lihat rincian)'), left(btrim(p_nama), 120),
          left(nullif(btrim(coalesce(p_instansi, '')), ''), 200), v_email, v_tel, p_jumlah, v_rinci, p_tanggal,
          public.masukan_kode(), 'formulir publik')
  returning kode into v_kode;
  return v_kode;
end $_$;

CREATE FUNCTION public.ajukan_pinjam_alat(p_alat bigint, p_nim text, p_nama text, p_email text, p_jumlah integer, p_keperluan text, p_tanggal_pinjam date, p_rencana_kembali date, p_jebakan text DEFAULT NULL::text) RETURNS text
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $_$
declare a lab_alat; v_nim text := btrim(coalesce(p_nim, '')); v_email text := lower(btrim(coalesce(p_email, '')));
  v_kep text := btrim(coalesce(p_keperluan, '')); v_hari date := (now() at time zone 'Asia/Jakarta')::date; v_pakai int; v_kode text;
begin
  if coalesce(btrim(p_jebakan), '') <> '' then return public.masukan_kode(); end if;
  select * into a from lab_alat where id = p_alat;
  if a.id is null or not a.boleh_dipinjam or a.kondisi <> 'baik' then raise exception 'Alat ini tidak sedang ditawarkan untuk dipinjam.'; end if;
  if v_nim !~ '^[0-9]{6,15}$' then raise exception 'NIM tidak sah.'; end if;
  if length(btrim(coalesce(p_nama, ''))) < 2 then raise exception 'Tulis nama lengkap.'; end if;
  if v_email !~ '^[^@\s]+@[^@\s]+\.[^@\s]+$' or length(v_email) > 200 then raise exception 'Alamat email tidak sah.'; end if;
  if coalesce(p_jumlah, 0) < 1 then raise exception 'Jumlah minimal 1.'; end if;
  if length(v_kep) < 10 then raise exception 'Tulis keperluan (minimal 10 huruf), mis. praktikum/tugas/TA dan mata kuliahnya.'; end if;
  if p_tanggal_pinjam is null or p_tanggal_pinjam < v_hari then raise exception 'Tanggal pinjam tidak boleh sebelum hari ini.'; end if;
  if p_rencana_kembali is null or p_rencana_kembali < p_tanggal_pinjam then raise exception 'Isi rencana kembali (tidak sebelum tanggal pinjam).'; end if;
  if not exists (select 1 from lab_induksi_k3 s where s.laboratorium_id = a.laboratorium_id and v_nim = any (s.peserta_nim)) then
    raise exception 'NIM ini belum tercatat mengikuti induksi K3 %. Ikuti induksi K3 lab itu dulu (hubungi kepala laboratorium).',
      (select nama from laboratorium where id = a.laboratorium_id); end if;
  v_pakai := lab_alat_terpakai(a.id, p_tanggal_pinjam, p_rencana_kembali);
  if v_pakai + p_jumlah > a.jumlah then
    raise exception 'Hanya % unit tersedia pada tanggal itu (dari % unit).', greatest(a.jumlah - v_pakai, 0), a.jumlah; end if;
  if exists (select 1 from lab_pinjam p where p.alat_id = a.id and p.nim = v_nim and p.status = 'diajukan') then
    raise exception 'NIM ini masih punya pengajuan yang menunggu untuk alat ini.'; end if;
  if (select count(*) from lab_pinjam p where p.diajukan_pada > now() - interval '1 hour') >= 60 then
    raise exception 'Terlalu banyak pengajuan saat ini. Coba lagi satu jam lagi.'; end if;
  insert into lab_pinjam (alat_id, peminjam, nim, email, keperluan, jumlah, tanggal_pinjam, rencana_kembali, status, kode, diajukan_pada)
  values (a.id, left(btrim(p_nama), 120), v_nim, v_email, left(v_kep, 300), p_jumlah, p_tanggal_pinjam, p_rencana_kembali, 'diajukan',
          public.masukan_kode(), now())
  returning kode into v_kode;
  return v_kode;
end;
$_$;

CREATE FUNCTION public.akses_masuk_ditutup() RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  select exists (select 1 from public.dosen d
    where not d.boleh_masuk
      and (lower(d.email) = lower(auth.jwt() ->> 'email')
           or lower(d.email_alternatif) = lower(auth.jwt() ->> 'email')))
$$;

CREATE FUNCTION public.ami_buka(p_token text) RETURNS jsonb
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  select jsonb_build_object(
    'judul', t.judul, 'mode', t.mode, 'periode', t.periode, 'akhir', t.akhir,
    'ts_iku', t.ts_iku, 'sampai', t.sampai,
    'iku', coalesce((select jsonb_agg(jsonb_build_object(
        'jenis', k.jenis, 'nama', k.nama, 'butir', k.butir, 'satuan', k.satuan,
        'arah', k.arah, 'target', k.target, 'capaian', k.capaian,
        'tahun_ts', k.tahun_ts, 'sumber', k.sumber, 'urutan', k.urutan))
      from public.lkps_target_kinerja k), '[]'::jsonb),
    'temuan', coalesce((select jsonb_agg(jsonb_build_object(
        'id', a.id, 'siklus', a.siklus, 'tahun_ts', a.tahun_ts, 'tanggal_audit', a.tanggal_audit,
        'kode', a.kode, 'standar', a.standar, 'butir', a.butir, 'kategori', a.kategori,
        'uraian', a.uraian, 'akar_masalah', a.akar_masalah, 'rencana', a.rencana,
        'pihak', a.pihak, 'pj_nama', a.pj_nama, 'tenggat', a.tenggat, 'status', a.status,
        'tanggal_selesai', a.tanggal_selesai, 'verifikasi', a.verifikasi))
      from public.ami_temuan a), '[]'::jsonb),
    'bukti_temuan', coalesce((select jsonb_agg(jsonb_build_object(
        'baris_id', b.baris_id, 'judul', b.judul, 'url', b.url))
      from public.lkps_bukti b where b.tabel = 'ami_temuan'), '[]'::jsonb),
    'cpl', (select jsonb_build_object('dibuat', c.dibuat, 'diunggah', c.diunggah, 'catatan', c.catatan, 'data', c.data)
      from public.cpl_ringkasan c order by c.diunggah desc, c.id desc limit 1),
    'korelasi', coalesce((select jsonb_agg(jsonb_build_object(
        'kurikulum_asal', r.kurikulum_asal, 'cpl_asal', r.cpl_asal,
        'kurikulum_tujuan', r.kurikulum_tujuan, 'cpl_tujuan', r.cpl_tujuan,
        'tingkat', r.tingkat, 'status', r.status))
      from public.ref_cpl_korelasi r), '[]'::jsonb))
  from public.tautan_ami t
  where length(coalesce(p_token, '')) >= 32
    and t.token = p_token and not t.dicabut and t.sampai > now()
$$;

CREATE FUNCTION public.ami_laporan_semester(p_token text) RETURNS jsonb
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  select coalesce(jsonb_agg(jsonb_build_object('id', l.id, 'tahun_akademik', l.tahun_akademik, 'semester', l.semester, 'isi', l.isi,
           'sah', l.sah, 'sah_pada', l.sah_pada, 'kode_verifikasi', l.kode_verifikasi) order by l.tahun_akademik desc, l.semester desc), '[]'::jsonb)
    from laporan_semester l
   where l.status = 'disahkan' and public.ami_portofolio_cakup(p_token, l.tahun_akademik)
$$;

CREATE FUNCTION public.ami_portofolio(p_token text) RETURNS jsonb
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
begin
  if not exists (select 1 from public.tautan_ami t where t.token = p_token and not t.dicabut and t.sampai > now()) then
    raise exception 'Tautan AMI tidak berlaku.'; end if;
  return jsonb_build_object(
    'berkas', coalesce((select jsonb_agg(jsonb_build_object('id', b.id, 'tahun_akademik', b.tahun_akademik, 'semester', b.semester,
        'kurikulum', b.kurikulum, 'kode_mk', b.kode_mk, 'kelas', b.kelas, 'komponen', b.komponen, 'asesmen', b.asesmen,
        'nama_berkas', b.nama_berkas, 'diunggah', b.diunggah) order by b.id)
      from public.portofolio_berkas b where public.ami_portofolio_cakup(p_token, b.tahun_akademik)), '[]'::jsonb),
    'kelas', coalesce((select jsonb_agg(jsonb_build_object('id', k.id, 'tahun_akademik', k.tahun_akademik, 'semester', k.semester,
        'kode_mk', k.kode_mk, 'nama_mk', k.nama_mk, 'kelas', k.kelas,
        'nilai', exists (select 1 from public.cpl_berkas c where c.kelas_id = k.id)))
      from public.cpl_kelas k where public.ami_portofolio_cakup(p_token, k.tahun_akademik)), '[]'::jsonb),
    'mk', coalesce((select jsonb_agg(jsonb_build_object('kurikulum', m.kurikulum, 'kode', m.kode, 'nama', m.nama,
        'rps_url', m.rps_url, 'rps_9_komponen', m.rps_9_komponen, 'struktur', s.data))
      from public.ref_mata_kuliah m left join public.mk_struktur s on s.kurikulum = m.kurikulum and s.kode_mk = m.kode
      where m.aktif is not false), '[]'::jsonb),
    'evaluasi', coalesce((select jsonb_agg(jsonb_build_object('tahun_akademik', e.tahun_akademik, 'semester', e.semester,
        'kode_mk', e.kode_mk, 'refleksi', e.rps_sesuai is not null,
        'tindak', (select count(*) from public.evaluasi_tindak t where t.evaluasi_id = e.id)))
      from public.evaluasi_mk e where public.ami_portofolio_cakup(p_token, e.tahun_akademik)), '[]'::jsonb));
end $$;

CREATE FUNCTION public.ami_portofolio_cakup(p_token text, p_ta text) RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $_$
  select exists (select 1 from public.tautan_ami t where t.token = p_token and not t.dicabut and t.sampai > now() and (
    t.periode = 'semua'
    or (t.periode ~ '^\d{4}$' and (split_part(p_ta, '/', 2)::int = t.periode::int
                                   or (t.mode = 'kal' and split_part(p_ta, '/', 1)::int = t.periode::int)))
    or (t.periode = 'ts3' and split_part(p_ta, '/', 2)::int between
          coalesce(t.akhir, extract(year from now())::int + (extract(month from now()) >= 9)::int) - 2
          and coalesce(t.akhir, extract(year from now())::int + (extract(month from now()) >= 9)::int))))
$_$;

CREATE FUNCTION public.ami_portofolio_url(p_token text, p_id bigint) RETURNS text
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare b public.portofolio_berkas;
begin
  select * into b from public.portofolio_berkas where id = p_id;
  if b.id is null or not public.ami_portofolio_cakup(p_token, b.tahun_akademik) then
    raise exception 'Berkas tidak termasuk tautan AMI ini, atau tautannya tidak berlaku.'; end if;
  return b.url;
end $$;

CREATE FUNCTION public.asesor_aktif() RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  select exists (select 1 from dosen d where d.id = me() and d.peran = 'asesor' and d.aktif)
$$;

CREATE FUNCTION public.asisten_ipk_sistem(p_rekrutmen bigint) RETURNS TABLE(nim text, ipk numeric, ts integer, semester text, terdaftar boolean)
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  select l.nim, s.ipk, s.ts, s.semester, exists (select 1 from mahasiswa m where m.nim = l.nim)
    from asisten_lamaran l
    left join lateral (select x.ipk, x.ts, x.semester from mahasiswa_semester x where x.nim = l.nim and x.ipk is not null
                        order by x.ts desc, case x.semester when 'Genap' then 2 else 1 end desc limit 1) s on true
   where l.rekrutmen_id = p_rekrutmen and public.asisten_kelola(p_rekrutmen)
$$;

CREATE FUNCTION public.asisten_kelola(p_rekrutmen bigint) RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  select public.is_admin() or public.koordinator_aktif('kaprodi')
      or exists (select 1 from public.asisten_rekrutmen r where r.id = p_rekrutmen
                  and ((r.laboratorium_id is not null and public.kepala_lab_dari(r.laboratorium_id))
                       or (r.pj_dosen_id is not null and r.pj_dosen_id = public.me())))
$$;

CREATE FUNCTION public.asisten_rapikan() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
begin
  new.oleh := coalesce(auth.jwt() ->> 'email', new.oleh);
  if tg_table_name = 'asisten_rekrutmen' then
    new.diperbarui := now();
    if new.jenis = 'praktikum' then new.kurikulum := null; new.kode_mk := null; end if;
    if tg_op = 'UPDATE' and not (public.is_admin() or public.koordinator_aktif('kaprodi')) then
      new.sk_surat_id := old.sk_surat_id;   -- SK hanya ditautkan penyusun surat (admin/Kaprodi)
    end if;
    return new;
  end if;
  -- asisten_lamaran (UPDATE oleh pengelola): isi lamaran tetap; hanya status dan catatan.
  if tg_op = 'UPDATE' then
    new.rekrutmen_id := old.rekrutmen_id; new.nim := old.nim; new.nama := old.nama; new.email := old.email; new.ipk := old.ipk;
    new.nilai_mk := old.nilai_mk; new.motivasi := old.motivasi; new.pengalaman := old.pengalaman; new.kode := old.kode; new.dikirim := old.dikirim;
    if new.status is distinct from old.status then new.diputuskan := case when new.status = 'masuk' then null else now() end; end if;
  end if;
  return new;
end;
$$;

CREATE FUNCTION public.asisten_rekrutmen_publik() RETURNS jsonb
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  select coalesce(jsonb_agg(jsonb_build_object('id', r.id, 'judul', r.judul, 'jenis', r.jenis,
           'laboratorium', (select l.nama from laboratorium l where l.id = r.laboratorium_id),
           'kode_mk', r.kode_mk, 'nama_mk', (select m.nama from ref_mata_kuliah m where m.kurikulum = r.kurikulum and m.kode = r.kode_mk),
           'tahun_akademik', r.tahun_akademik, 'semester', r.semester, 'kuota', r.kuota, 'ipk_min', r.ipk_min, 'syarat', r.syarat,
           'buka', r.buka, 'tutup', r.tutup) order by r.tutup), '[]'::jsonb)
    from asisten_rekrutmen r
   where r.status = 'buka' and (now() at time zone 'Asia/Jakarta')::date between r.buka and r.tutup
$$;

CREATE FUNCTION public.atur_foto_profil(u text) RETURNS void
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $_$
declare v text := nullif(btrim(coalesce(u, '')), '');
begin
  if public.me() is null then raise exception 'Belum masuk sebagai dosen terdaftar.'; end if;
  if v is not null and v !~* '^https://drive\.google\.com/\S+$' then
    raise exception 'Foto harus berupa tautan Google Drive.';
  end if;
  update public.dosen set foto_url = v where id = public.me();
end $_$;

CREATE FUNCTION public.atur_nama_gelar(p text) RETURNS void
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare v text := nullif(regexp_replace(btrim(coalesce(p, '')), '\s+', ' ', 'g'), '');
begin
  if public.me() is null then raise exception 'Belum masuk sebagai dosen terdaftar.'; end if;
  if v is not null and length(v) not between 3 and 200 then raise exception 'Nama dengan gelar 3 sampai 200 huruf.'; end if;
  update public.dosen set nama_gelar = v where id = public.me();
end $$;

CREATE FUNCTION public.atur_nip_nuptk(p_nip text, p_nuptk text) RETURNS void
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $_$
declare
  n text := nullif(regexp_replace(btrim(coalesce(p_nip, '')), '\s+', ' ', 'g'), '');
  u text := nullif(regexp_replace(btrim(coalesce(p_nuptk, '')), '\s+', ' ', 'g'), '');
  pola constant text := '^[0-9A-Za-z][0-9A-Za-z ./-]{1,38}[0-9A-Za-z]$';
begin
  if public.me() is null then raise exception 'Belum masuk sebagai dosen terdaftar.'; end if;
  if n is not null and n !~ pola then
    raise exception 'NIP: 3–40 karakter berupa angka, huruf, spasi, titik, garis miring, atau tanda hubung.';
  end if;
  if u is not null and u !~ pola then
    raise exception 'NUPTK: 3–40 karakter berupa angka, huruf, spasi, titik, garis miring, atau tanda hubung.';
  end if;
  update public.dosen set nip = n, nuptk = u, diubah_pada = now() where id = public.me();
end $_$;

CREATE FUNCTION public.beban_bimbingan(p_ts integer) RETURNS TABLE(dosen_id uuid, nama text, kk text, kp integer, kp_selesai integer, kp_kuota integer, ta integer, ta_lulus integer, uji integer, lomba integer)
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  with d as (
    select x.id, x.nama, ds.kelompok_keahlian as kk, nullif(btrim(ds.nidn), '') as nidn
      from pembimbing_pilihan() x join dosen ds on ds.id = x.id
     where me() is not null),
  kp as (
    select p.pembimbing_id as id, count(*)::int as n,
           (count(*) filter (where p.tahap = 'selesai' and p.status = 'disetujui'))::int as selesai
      from pengajuan_mahasiswa p
     where p.jenis = 'kp' and p.status not in ('draf', 'ditolak') and ts_dari(kp_tanggal_acuan(p)) = p_ts
     group by p.pembimbing_id),
  ta_mhs as (
    select d.id, coalesce(nullif(btrim(p.nim), ''), lower(btrim(p.nama))) as m
      from pengajuan_mahasiswa p join d on d.id = p.pembimbing_id or d.id::text = p.data ->> 'pembimbing_2'
     where p.jenis = 'ta' and p.status not in ('draf', 'ditolak')
       and ts_dari((p.dibuat at time zone 'Asia/Jakarta')::date) = p_ts
    union
    select d.id, coalesce(nullif(btrim(j.nim), ''), lower(btrim(j.nama_mahasiswa)))
      from jadwal_ta j join d on d.nidn = any(j.pembimbing)
     where j.status <> 'batal' and ts_dari(j.tanggal) = p_ts),
  lulus as (
    select d.id, count(distinct coalesce(nullif(btrim(j.nim), ''), lower(btrim(j.nama_mahasiswa))))::int as n
      from jadwal_ta j join d on d.nidn = any(j.pembimbing)
     where j.tahap = 'sidang_akhir' and j.hasil in ('lulus', 'lulus_revisi') and j.status <> 'batal' and ts_dari(j.tanggal) = p_ts
     group by d.id),
  uji as (
    select d.id, count(*)::int as n
      from jadwal_ta j join d on d.nidn = any(j.penguji)
     where j.status <> 'batal' and ts_dari(j.tanggal) = p_ts
     group by d.id),
  lomba as (
    select d.id, count(*)::int as n
      from lkps_prestasi_mahasiswa r join d on d.nidn = any(r.pembimbing)
     where r.status <> 'ditolak' and r.tahun + case when coalesce(r.bulan, 1) >= 9 then 1 else 0 end = p_ts
     group by d.id)
  select d.id, d.nama, d.kk,
         coalesce(kp.n, 0), coalesce(kp.selesai, 0),
         coalesce((select k.kuota from kp_kuota k where k.ts = p_ts and k.dosen_id = d.id),
                  (select k.kuota from kp_kuota k where k.ts = p_ts and k.dosen_id is null)),
         (select count(distinct t.m)::int from ta_mhs t where t.id = d.id),
         coalesce(lulus.n, 0), coalesce(uji.n, 0), coalesce(lomba.n, 0)
    from d
    left join kp on kp.id = d.id
    left join lulus on lulus.id = d.id
    left join uji on uji.id = d.id
    left join lomba on lomba.id = d.id
   order by d.nama
$$;

CREATE FUNCTION public.berhalangan_diisi_oleh() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare saya uuid := public.me();
begin
  new.diisi_oleh := case when saya is not null and saya is distinct from new.dosen_id then saya end;
  if tg_op = 'UPDATE' then new.diperbarui := now(); end if;
  return new;
end $$;

CREATE FUNCTION public.berhalangan_rentang_cek() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
begin
  if new.slot_ids is not null then
    new.slot_ids := (select array_agg(distinct s order by s) from unnest(new.slot_ids) s);
    if exists (select 1 from unnest(new.slot_ids) s where not exists (select 1 from jadwal_slot j where j.id = s)) then
      raise exception 'Slot jam tidak dikenal; muat ulang halaman.'; end if;
  end if;
  if new.hari is not null then new.hari := (select array_agg(distinct h order by h) from unnest(new.hari) h); end if;
  new.diperbarui := now();
  return new;
end $$;

CREATE FUNCTION public.berhalangan_rentang_slot_hapus() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
begin
  -- Urutan penting: rentang yang hanya berisi slot ini dihapus dulu, supaya array_remove tidak menghasilkan daftar kosong
  -- (melanggar batas 1-30 slot dan tidak boleh menjadi "sepanjang hari").
  delete from dosen_berhalangan_rentang where slot_ids = array[old.id];
  update dosen_berhalangan_rentang set slot_ids = array_remove(slot_ids, old.id) where old.id = any(slot_ids);
  return old;
end $$;

CREATE FUNCTION public.berkas_buang_ambil(p_kunci text) RETURNS TABLE(id bigint, url text)
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
begin
  if not mhs_kunci_sah(p_kunci) then raise exception 'Kunci layanan salah.'; end if;
  return query select a.id, a.url from berkas_buang_antre a order by a.id limit 200;
end;
$$;

CREATE FUNCTION public.berkas_buang_selesai(p_kunci text, p_id bigint) RETURNS text
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
begin
  if not mhs_kunci_sah(p_kunci) then raise exception 'Kunci layanan salah.'; end if;
  delete from berkas_buang_antre where id = p_id;
  return case when found then 'selesai' else 'tidak' end;
end;
$$;

CREATE TABLE public.pengajuan_berkas (
    id bigint NOT NULL,
    pengajuan_id bigint NOT NULL,
    jenis text NOT NULL,
    nama text DEFAULT ''::text NOT NULL,
    url text,
    oleh text DEFAULT 'mahasiswa'::text NOT NULL,
    dibuat timestamp with time zone DEFAULT now() NOT NULL,
    tautan boolean DEFAULT false NOT NULL,
    dihapus timestamp with time zone,
    periksa text,
    periksa_catatan text,
    diperiksa timestamp with time zone,
    diperiksa_oleh uuid,
    CONSTRAINT pengajuan_berkas_jenis_check CHECK (((jenis = ANY (ARRAY['surat_permohonan'::text, 'surat_balasan'::text, 'laporan_kp'::text, 'surat_selesai'::text, 'logbook'::text, 'nilai_lapangan'::text, 'laporan_lomba'::text, 'sertifikat'::text, 'surat_tugas'::text, 'foto'::text, 'lainnya'::text, 'surat_pengantar'::text, 'surat_jadi'::text, 'naskah_ta'::text, 'bukti_luaran'::text, 'dokumen_pendukung'::text, 'formulir_ttd'::text])) OR (jenis ~ '^yud_[a-z0-9_]{2,40}$'::text) OR (jenis ~ '^ta_[a-z0-9_]{2,40}$'::text))),
    CONSTRAINT pengajuan_berkas_nama_check CHECK ((length(nama) <= 200)),
    CONSTRAINT pengajuan_berkas_periksa_catatan_check CHECK (((periksa_catatan IS NULL) OR (length(periksa_catatan) <= 1000))),
    CONSTRAINT pengajuan_berkas_periksa_check CHECK ((periksa = ANY (ARRAY['benar'::text, 'ditolak'::text]))),
    CONSTRAINT pengajuan_berkas_url_check CHECK ((url ~* '^https://\S+$'::text))
);

CREATE FUNCTION public.berkas_kedaluwarsa(b public.pengajuan_berkas) RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  select b.url is not null and b.oleh = 'mahasiswa'
     and b.jenis not in ('laporan_kp', 'naskah_ta', 'surat_selesai')
     and exists (select 1 from pengajuan_mahasiswa p
                  where p.id = b.pengajuan_id and p.jenis not in ('lomba', 'luaran', 'kabar')
                    and ta_lulus_pada(p.nim) + interval '2 years' <= (now() at time zone 'Asia/Jakarta')::date)
     and not exists (select 1 from lkps_bukti k where k.url = b.url)
$$;

CREATE FUNCTION public.bersihkan_jejak() RETURNS integer
    LANGUAGE plpgsql
    SET search_path TO 'public'
    AS $$
declare n integer;
begin
  delete from public.jejak where waktu < now() - interval '3 years';
  get diagnostics n = row_count;
  return n;
end $$;

CREATE FUNCTION public.bimbingan_saya() RETURNS jsonb
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare v_saya uuid := me(); v_hari date := (now() at time zone 'Asia/Jakarta')::date;
begin
  if v_saya is null then raise exception 'Perlu masuk.'; end if;
  return jsonb_build_object(
    'ta', coalesce((select jsonb_agg(s.x order by s.x ->> 'nama') from (
      select jsonb_build_object(
        'nim', n.nim,
        'nama', (select o.nama from pengajuan_mahasiswa o where upper(btrim(o.nim)) = n.nim and o.jenis = 'ta'
                  order by o.diperbarui desc, o.id desc limit 1),
        'peran', p.ke,
        'judul', (select o.data ->> 'judul' from pengajuan_mahasiswa o where upper(btrim(o.nim)) = n.nim and o.jenis = 'ta'
                   and o.status not in ('draf', 'ditolak', 'dibatalkan') order by o.diperbarui desc, o.id desc limit 1),
        'lulus', (select t.tahap from jadwal_ta t where upper(btrim(coalesce(t.nim, ''))) = n.nim and t.status = 'selesai'
                   and t.hasil in ('lulus', 'lulus_revisi')
                   order by case t.tahap when 'sidang_akhir' then 3 when 'seminar_kemajuan' then 2 else 1 end desc limit 1),
        'berjalan', (select jsonb_build_object('id', o.id, 'tahap', o.data ->> 'tahap_ta', 'status', o.status)
                      from pengajuan_mahasiswa o where upper(btrim(o.nim)) = n.nim and o.jenis = 'ta'
                       and o.status in ('pembimbing', 'admin', 'dikembalikan') order by o.diperbarui desc, o.id desc limit 1),
        'jadwal', (select jsonb_build_object('tahap', t.tahap, 'tanggal', t.tanggal, 'jam', t.jam)
                    from jadwal_ta t where upper(btrim(coalesce(t.nim, ''))) = n.nim and t.status = 'terjadwal' and t.tanggal >= v_hari
                    order by t.tanggal, t.id limit 1),
        'sah', (select count(*) from ta_bimbingan b where upper(btrim(b.nim)) = n.nim and ta_bimbingan_sah(b.status, b.diajukan)),
        'menunggu', (select count(*) from ta_bimbingan b where upper(btrim(b.nim)) = n.nim and b.status = 'menunggu'
                      and not ta_bimbingan_sah(b.status, b.diajukan)),
        'terakhir', (select max(b.tanggal) from ta_bimbingan b where upper(btrim(b.nim)) = n.nim)) as x
      from (select distinct upper(btrim(o.nim)) as nim from pengajuan_mahasiswa o
             where o.jenis = 'ta' and o.status not in ('draf', 'ditolak', 'dibatalkan')) n
      cross join lateral ta_pembimbing_nim(n.nim) p
      where p.id = v_saya) s), '[]'::jsonb),
    'kp', coalesce((select jsonb_agg(jsonb_build_object(
          'id', o.id, 'nim', o.nim, 'nama', o.nama, 'instansi', o.data ->> 'instansi', 'program', o.data ->> 'program',
          'status', o.status, 'tahap', o.tahap,
          'mulai', coalesce(o.data_selesai ->> 'tanggal_mulai', o.data ->> 'tanggal_mulai', o.data ->> 'rencana_mulai'),
          'selesai_tgl', coalesce(o.data_selesai ->> 'tanggal_selesai', o.data ->> 'rencana_selesai'),
          'selesai', o.tahap = 'selesai' and o.status = 'disetujui') order by o.nama, o.id)
        from pengajuan_mahasiswa o
       where o.jenis = 'kp' and o.pembimbing_id = v_saya and o.status not in ('draf', 'ditolak', 'dibatalkan')), '[]'::jsonb));
end;
$$;

CREATE FUNCTION public.bkd_milik(p bigint) RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  select exists (select 1 from public.lkps_bkd b where b.id = p and b.nidn = public.nidn_saya())
$$;

CREATE FUNCTION public.boleh_email_alt() RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  select is_admin() or koordinator_aktif('koordinator_kp') or koordinator_aktif('koordinator_ta')
      or koordinator_aktif('pembina_kemahasiswaan')
$$;

CREATE FUNCTION public.boleh_hibah() RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  select exists (select 1 from public.dosen d
    where lower(d.email) = public.email_saya()
      and d.aktif and d.peran <> 'asesor')
$$;

CREATE FUNCTION public.boleh_mk(p_kurikulum text, p_kode text) RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  select public.is_admin() or public.boleh_mutu()
    or exists (select 1 from public.ref_mata_kuliah m join public.dosen d on d.id = public.me()
               where m.kurikulum = p_kurikulum and m.kode = p_kode and d.nidn = any(m.pengampu))
    or exists (select 1 from public.cpl_kelas k
               where upper(k.kode_mk) = upper(p_kode) and public.me() is not null
                 and lower(k.dosen_email) = lower(auth.jwt() ->> 'email')
                 and (k.tahun_akademik, k.semester) = (select c.tahun_akademik, c.semester from public.cpl_kelas c
                   order by c.tahun_akademik desc, case c.semester when 'Genap' then 2 else 1 end desc limit 1))
    or public.mengajar_mk(p_kurikulum, p_kode)
$$;

CREATE FUNCTION public.boleh_mutu() RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  select is_admin() or koordinator_aktif('gkm')
$$;

CREATE FUNCTION public.boleh_narasi() RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  select exists (select 1 from public.dosen d
    where lower(d.email) = lower(auth.jwt() ->> 'email') and d.aktif
      and (d.peran = 'admin' or (d.tim_penyusun and d.peran <> 'asesor')))
    or public.koordinator_aktif('gkm')
$$;

CREATE FUNCTION public.boleh_pengajuan(p_jenis text) RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  select is_admin() or case p_jenis
    when 'ta' then koordinator_aktif('koordinator_ta')
    when 'kp' then koordinator_aktif('koordinator_kp')
    when 'lomba' then koordinator_aktif('pembina_kemahasiswaan')
    when 'luaran' then koordinator_aktif('pembina_kemahasiswaan')
    when 'kabar' then koordinator_aktif('pembina_kemahasiswaan')
    when 'cuti' then koordinator_aktif('kaprodi')
    when 'undur_diri' then koordinator_aktif('kaprodi')
    else false end
$$;

CREATE FUNCTION public.boleh_perwalian_semua() RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  select is_admin() or koordinator_aktif('kaprodi')
      or exists (select 1 from dosen d where d.id = me() and d.peran = 'pimpinan')
$$;

CREATE FUNCTION public.boleh_portofolio_baca(p_ta text, p_sm text, p_kur text, p_kode text) RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  select public.boleh_mk(p_kur, p_kode) or public.lihat_semua_hibah() or public.pengampu_kelas_mk(p_ta, p_sm, p_kode, null)
    or exists (select 1 from public.dosen d where d.id = public.me() and d.peran = 'asesor' and d.aktif)
    or public.koordinator_aktif('kaprodi')
$$;

CREATE FUNCTION public.boleh_portofolio_tulis(p_ta text, p_sm text, p_kur text, p_kode text, p_kelas text) RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  select case when p_kelas is null
    then public.boleh_mk(p_kur, p_kode) or public.pengampu_kelas_mk(p_ta, p_sm, p_kode, null)
    else public.is_admin() or public.boleh_mutu() or public.pengampu_kelas_mk(p_ta, p_sm, p_kode, p_kelas)
      or exists (select 1 from public.ref_mata_kuliah m join public.dosen d on d.id = public.me()
                 where m.kurikulum = p_kur and m.kode = p_kode and d.nidn = any(m.pengampu)) end
$$;

CREATE FUNCTION public.boleh_rps(p_kurikulum text, p_kode text) RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  select public.koordinator_mk_saya(p_kurikulum, p_kode)
$$;

CREATE FUNCTION public.boleh_silabus() RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  select public.is_admin() or exists (select 1 from public.dosen d where d.id = public.me() and d.aktif and d.peran <> 'asesor')
$$;

CREATE FUNCTION public.boleh_susun_mk(p_kurikulum text, p_kode text) RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  select public.koordinator_mk_saya(p_kurikulum, p_kode) or public.koordinator_aktif('kaprodi') or public.is_admin()
$$;

CREATE FUNCTION public.boleh_tabel(p_tabel text) RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  select is_admin() or case
    when p_tabel = 'jadwal_ta' then koordinator_aktif('koordinator_ta')
    when p_tabel in ('lkps_prestasi_mahasiswa', 'lkps_publikasi_mahasiswa', 'lkps_luaran_mahasiswa')
      then koordinator_aktif('pembina_kemahasiswaan')
    when p_tabel in ('lkps_spmi_ppepp', 'lkps_target_kinerja', 'lkps_kepuasan_pengguna', 'ami_temuan', 'spmi_standar',
                     'spmi_standar_revisi', 'dokumen')
      then koordinator_aktif('gkm')
    else false end
$$;

CREATE FUNCTION public.cari_sha256(h text) RETURNS TABLE(sumber text, id bigint, url text, keterangan text, dokumen_id bigint)
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $_$
#variable_conflict use_column
begin
  if public.me() is null then raise exception 'Belum masuk.'; end if;
  if h is null or h !~ '^[0-9a-f]{64}$' then return; end if;
  return query
    select t.sumber, t.id, t.url, t.keterangan, t.dokumen_id from (
      select 1 as urut, 'dokumen'::text as sumber, d.id, d.url,
             d.jenis || ' ' || d.tahun || case when d.judul <> '' then ' ' || d.judul else '' end as keterangan,
             d.id as dokumen_id
        from public.dokumen d where d.sha256 = h
      union all
      select 2, 'butir_bukti', b.id, b.url, 'butir ' || b.butir, null::bigint
        from public.butir_bukti b where b.sha256 = h and b.url is not null
      union all
      select 3, 'lkps_bukti', l.id, l.url, l.tabel, null::bigint
        from public.lkps_bukti l where l.sha256 = h and l.url is not null
      union all
      select 4, 'karya_bukti', kb.id, kb.url, coalesce(k.judul, ''), null::bigint
        from public.karya_bukti kb left join public.karya k on k.id = kb.karya_id
       where kb.sha256 = h
    ) t order by t.urut, t.id;
end $_$;

CREATE FUNCTION public.cari_waktu_rapat(p_peserta uuid[], p_dari date, p_sampai date, p_kecuali bigint DEFAULT NULL::bigint) RETURNS jsonb
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare v_nama boolean := pengatur_jadwal(); v jsonb;
begin
  if me() is null then raise exception 'Masuk sebagai dosen terdaftar dulu.'; end if;
  if p_dari is null or p_sampai is null or p_sampai < p_dari or p_sampai - p_dari > 31 then
    raise exception 'Rentang tanggal 1-32 hari.'; end if;
  if coalesce(cardinality(p_peserta), 0) not between 1 and 60 then raise exception 'Pilih 1-60 peserta dosen.'; end if;
  with tgl as (
    select g::date as t from generate_series(p_dari, p_sampai, interval '1 day') g
     where extract(isodow from g)::smallint in (select hari from jadwal_hari)),
  sl as (select id, mulai, selesai from jadwal_slot where aktif),
  sibuk as (
    select b.dosen_id, tgl.t, b.slot_id
      from dosen_berhalangan b
      join tgl on extract(isodow from tgl.t)::smallint = b.hari
      join sl on sl.id = b.slot_id
      cross join lateral semester_tanggal(tgl.t) s
     where b.dosen_id = any(p_peserta) and b.tahun_akademik = s.ta and b.semester = s.sm
    union all
    select x.dosen_id, x.tanggal, sl.id
      from dosen_berhalangan_tgl x join tgl on tgl.t = x.tanggal join sl on x.slot_id is null or sl.id = x.slot_id
     where x.dosen_id = any(p_peserta)
    union all
    select r.dosen_id, tgl.t, sl.id
      from dosen_berhalangan_rentang r join tgl on tgl.t between r.mulai and r.selesai
      join sl on r.slot_ids is null or sl.id = any(r.slot_ids)
     where r.dosen_id = any(p_peserta) and (r.hari is null or extract(isodow from tgl.t)::smallint = any(r.hari))
    union all
    select p.dosen_id, ra.tanggal, sl.id
      from rapat ra join rapat_peserta p on p.rapat_id = ra.id join tgl on tgl.t = ra.tanggal
      join sl on ra.mulai is not null and ra.selesai is not null and sl.mulai < ra.selesai and sl.selesai > ra.mulai
     where p.dosen_id = any(p_peserta) and ra.id is distinct from p_kecuali
    union all
    -- 152: jadwal kuliah yang sudah disahkan (150), pada tanggal masa kuliah semesternya.
    select kd.dosen_id, tgl.t, sl.id
      from jadwal_kuliah j
      join kelas_kuliah k on k.id = j.kelas_id
      join kelas_dosen kd on kd.kelas_id = k.id
      join tgl on extract(isodow from tgl.t)::smallint = j.hari
      cross join lateral semester_tanggal(tgl.t) s
      join sl on sl.mulai < j.selesai and sl.selesai > j.mulai
     where kd.dosen_id = any(p_peserta) and k.tahun_akademik = s.ta and k.semester = s.sm
       and jadwal_periode_sah(k.tahun_akademik, k.semester) and masa_kuliah_tanggal(tgl.t, s.ta, s.sm))
  select jsonb_build_object('nama', v_nama, 'sibuk', coalesce(jsonb_agg(
           jsonb_build_object('tanggal', z.t, 'slot_id', z.slot_id, 'n', z.n)
           || case when v_nama then jsonb_build_object('dosen', z.d) else '{}'::jsonb end order by z.t, z.slot_id), '[]'::jsonb))
    into v
    from (select t, slot_id, count(distinct dosen_id)::int as n, to_jsonb(array_agg(distinct dosen_id)) as d from sibuk group by t, slot_id) z;
  return v;
end $$;

CREATE FUNCTION public.catat_aktif() RETURNS void
    LANGUAGE sql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  update dosen set terakhir_aktif = now() where id = me()
$$;

CREATE FUNCTION public.catat_jejak() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare
  lama   jsonb := case when tg_op <> 'INSERT' then to_jsonb(old) end;
  baru   jsonb := case when tg_op <> 'DELETE' then to_jsonb(new) end;
  r      jsonb := coalesce(baru, lama);
  abaikan constant text[] := array['diperbarui', 'diubah_pada', 'dibuat', 'dibuat_pada', 'judul_norm',
                                   'topik', 'jumlah_sitasi', 'sumber_sitasi', 'sitasi_diambil', 'sha256'];
  beda   jsonb := '{}'::jsonb;
  k      text;
  kunci  text;
  j      jsonb;
begin
  if tg_op = 'UPDATE' then
    for k in select jsonb_object_keys(baru) loop
      if not (k = any(abaikan)) and (lama -> k) is distinct from (baru -> k) then
        beda := beda || jsonb_build_object(k, jsonb_build_array(lama -> k, baru -> k));
      end if;
    end loop;
    if beda = '{}'::jsonb then return null; end if;
  end if;
  select string_agg(r ->> a.attname, '|' order by array_position(i.indkey::int2[], a.attnum))
    into kunci
    from pg_index i join pg_attribute a on a.attrelid = i.indrelid and a.attnum = any(i.indkey)
   where i.indrelid = tg_relid and i.indisprimary;
  begin j := auth.jwt(); exception when others then j := null; end;
  insert into public.jejak (tabel, baris, aksi, oleh, ubah, isi)
  values (tg_table_name, kunci,
          case tg_op when 'INSERT' then 'tambah' when 'UPDATE' then 'ubah' else 'hapus' end,
          lower(coalesce(nullif(j ->> 'email', ''), 'sistem (' || coalesce(nullif(j ->> 'role', ''), session_user::text) || ')')),
          case when tg_op = 'UPDATE' then beda end,
          case tg_op when 'INSERT' then baru when 'DELETE' then lama end);
  return null;
end $$;

CREATE FUNCTION public.catat_koordinator_semester() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare s record;
begin
  if tg_op = 'UPDATE' and new.koordinator_nidn is not distinct from old.koordinator_nidn then return new; end if;
  select * into s from semester_kini_teks();
  insert into mk_koordinator_semester (kurikulum, kode_mk, tahun_akademik, semester, koordinator_nidn, oleh)
  values (new.kurikulum, new.kode, s.tahun_akademik, s.semester, new.koordinator_nidn, auth.jwt() ->> 'email')
  on conflict (kurikulum, kode_mk, tahun_akademik, semester) do update
    set koordinator_nidn = excluded.koordinator_nidn, dicatat = now(), oleh = excluded.oleh;
  return new;
end $$;

CREATE FUNCTION public.catat_kunjungan(p_halaman text) RETURNS void
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $_$
declare v_hari date := (now() at time zone 'Asia/Jakarta')::date; v_hal text := lower(btrim(coalesce(p_halaman, '')));
begin
  if public.me() is null or v_hal !~ '^[a-z0-9._-]{1,80}$' then return; end if;
  insert into pemakaian_halaman (tanggal, halaman, dosen_id, peran, jabatan)
  select v_hari, v_hal, d.id, d.peran,
         coalesce((select array_agg(distinct k.jabatan order by k.jabatan) from koordinator k where k.dosen_id = d.id
                     and k.mulai <= v_hari and (k.selesai is null or k.selesai >= v_hari)), '{}')
    from dosen d where d.id = public.me()
  on conflict (tanggal, halaman, dosen_id) do update set n = pemakaian_halaman.n + 1;
  if random() < 0.01 then delete from pemakaian_halaman where tanggal < v_hari - 180; end if;
end $_$;

CREATE FUNCTION public.catat_kunjungan_publik(p_halaman text, p_rujukan text, p_peristiwa text) RETURNS void
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $_$
declare
  v_hari date := (now() at time zone 'Asia/Jakarta')::date;
  v_hal text := lower(btrim(coalesce(p_halaman, '')));
  v_ruj text := lower(btrim(coalesce(p_rujukan, '')));
  v_per text := lower(btrim(coalesce(p_peristiwa, '')));
begin
  if v_hal !~ '^[a-z0-9._/:-]{1,100}$'
     or v_ruj not in ('langsung', 'internal', 'google', 'bing', 'instagram', 'facebook', 'whatsapp', 'linkedin', 'youtube',
                      'tiktok', 'x', 'kampus', 'lainnya')
     or v_per not in ('lihat', 'kuis_selesai', 'daftar_klik') then
    return;
  end if;
  insert into kunjungan_publik (tanggal, halaman, rujukan, peristiwa) values (v_hari, v_hal, v_ruj, v_per)
  on conflict (tanggal, halaman, rujukan, peristiwa) do update set n = kunjungan_publik.n + 1
    where kunjungan_publik.n < 100000;
  if random() < 0.005 then delete from kunjungan_publik where tanggal < v_hari - 400; end if;
end $_$;

CREATE FUNCTION public.catat_openalex(d jsonb) RETURNS integer
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $_$
declare n integer;
begin
  if not public.is_admin() then
    raise exception 'Mencatat ID OpenAlex khusus admin.';
  end if;
  update public.karya k set openalex_id = x.oa
    from jsonb_to_recordset(d) as x(id uuid, oa text)
   where k.id = x.id and k.status <> 'draf' and x.oa ~ '^W[0-9]+$'
     and k.openalex_id is distinct from x.oa;
  get diagnostics n = row_count;
  return n;
end $_$;

CREATE FUNCTION public.catat_terbitan(d jsonb) RETURNS integer
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare n integer;
begin
  if not public.is_admin() then
    raise exception 'Mencatat volume, nomor, dan halaman khusus admin.';
  end if;
  with baru as (
    select k.id,
           coalesce(nullif(trim(k.volume), ''),  nullif(left(trim(x.volume), 40), ''))  as v,
           coalesce(nullif(trim(k.nomor), ''),   nullif(left(trim(x.nomor), 40), ''))   as n,
           coalesce(nullif(trim(k.halaman), ''), nullif(left(trim(x.halaman), 40), '')) as h
      from public.karya k
      join jsonb_to_recordset(d) as x(id uuid, volume text, nomor text, halaman text) on x.id = k.id
     where k.kategori = 'publikasi' and k.status <> 'draf')
  update public.karya k set volume = b.v, nomor = b.n, halaman = b.h
    from baru b
   where k.id = b.id
     and (k.volume is distinct from b.v or k.nomor is distinct from b.n or k.halaman is distinct from b.h);
  get diagnostics n = row_count;
  return n;
end $$;

CREATE FUNCTION public.catat_topik(d jsonb) RETURNS integer
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare n integer;
begin
  if not public.is_admin() then
    raise exception 'Mencatat topik khusus admin.';
  end if;
  update public.karya k set topik = x.topik
    from jsonb_to_recordset(d) as x(id uuid, topik jsonb)
   where k.id = x.id and k.status <> 'draf' and jsonb_typeof(x.topik) = 'array'
     and k.topik is distinct from x.topik;
  get diagnostics n = row_count;
  return n;
end $$;

CREATE FUNCTION public.cek_nim_sipil(p_nim text[]) RETURNS text[]
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  select coalesce(array_agg(distinct m.nim), '{}')
    from (select nim_baku(x) n from unnest(coalesce(p_nim, '{}')) x limit 50) a
    join mahasiswa m on m.nim = a.n
$$;

CREATE FUNCTION public.cpl_belum_semester() RETURNS TABLE(tahun_akademik text, semester text, kode_mk text, belum text[])
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  with r as (select data from public.cpl_ringkasan order by diunggah desc, id desc limit 1),
  k as (select x, regexp_match(coalesce(x ->> 'term', ''), '(\d{4})\s*/\s*(\d{4})\s*(ganjil|genap)', 'i') m
        from r, jsonb_array_elements(case when jsonb_typeof(r.data -> 'kelas') = 'array' then r.data -> 'kelas' else '[]'::jsonb end) x)
  select k.m[1] || '/' || k.m[2], initcap(lower(k.m[3])), upper(k.x ->> 'course_code'),
         array_agg(distinct (k.x ->> 'cpl') || ' kelas ' || (k.x ->> 'class_name'))
  from k
  where k.m is not null and k.x ->> 'status' = 'BELUM' and coalesce(k.x ->> 'course_code', '') <> ''
  group by 1, 2, 3
$$;

CREATE FUNCTION public.cpl_belum_tanpa_evaluasi() RETURNS TABLE(tahun_akademik text, semester text, kode_mk text, belum text[])
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  select c.tahun_akademik, c.semester, c.kode_mk, c.belum
  from public.cpl_belum_semester() c
  where (public.lihat_semua_hibah() or public.boleh_mutu())
    and not exists (select 1 from public.evaluasi_mk e where e.tahun_akademik = c.tahun_akademik and e.semester = c.semester
                      and upper(e.kode_mk) = c.kode_mk)
  order by c.tahun_akademik desc, c.semester desc, c.kode_mk
$$;

CREATE FUNCTION public.cpl_kelas_milik(p_kelas bigint) RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  select exists (select 1 from public.cpl_kelas k
                 where k.id = p_kelas and public.me() is not null
                   and lower(k.dosen_email) = public.email_saya())
$$;

CREATE FUNCTION public.dispensasi_kp_verifikasi(p_kode uuid) RETURNS jsonb
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  select jsonb_build_object('status', x.status, 'nama', o.nama, 'nim', o.nim, 'mulai', x.mulai, 'selesai', x.selesai,
           'instansi', o.data ->> 'instansi', 'alamat_instansi', o.data ->> 'alamat_instansi',
           -- Durasi KP: tanggal pasti bila sudah ada (jawaban instansi / lapor selesai), selain itu rencana di pengajuan.
           'tanggal_mulai_kp', coalesce(o.data_selesai ->> 'tanggal_mulai', o.data ->> 'tanggal_mulai', o.data ->> 'rencana_mulai'),
           'tanggal_selesai_kp', coalesce(o.data_selesai ->> 'tanggal_selesai', o.data ->> 'rencana_selesai'),
           'pembimbing', (select coalesce(nullif(d.nama_gelar, ''), d.nama) from dosen d where d.id = o.pembimbing_id),
           'matkul', (select coalesce(jsonb_agg(e - 'dosen_ids' - 'kelas_id'), '[]'::jsonb) from jsonb_array_elements(x.matkul) e),
           'disetujui', x.sah, 'diajukan', x.diajukan)
    from kp_dispensasi x join pengajuan_mahasiswa o on o.id = x.pengajuan_id
   where x.kode_verifikasi = p_kode and x.status = 'disetujui'
$$;

CREATE FUNCTION public.dokumen_mahasiswa() RETURNS TABLE(id bigint, jenis text, tahun integer, judul text, nomor text, tanggal date, berlaku_sampai date, url text, diperbarui timestamp with time zone)
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  select d.id, d.jenis, d.tahun, d.judul, d.nomor, d.tanggal, d.berlaku_sampai, d.url, d.diperbarui
    from public.dokumen d
   where d.untuk_mahasiswa
     and d.url !~* 'lkd\.html'
     and (d.berlaku_sampai is null or d.berlaku_sampai >= current_date)
   order by d.diperbarui desc
   limit 500;
$$;

CREATE FUNCTION public.dosen_belum_masuk() RETURNS SETOF uuid
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  select d.id
    from public.dosen d
   where public.is_admin()
     and coalesce(d.aktif, true)
     and d.peran in ('dosen', 'admin')
     and nullif(btrim(d.email), '') is not null
     and not exists (select 1 from public.pemakaian_halaman p where p.dosen_id = d.id)
     and not exists (select 1 from auth.users u
                      where lower(u.email) = lower(btrim(d.email)) and u.last_sign_in_at is not null);
$$;

CREATE FUNCTION public.dosen_luar_tambah(p jsonb) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $_$
declare
  v_nama text := regexp_replace(btrim(coalesce(p ->> 'nama', '')), '\s+', ' ', 'g');
  v_nidn text := nullif(btrim(coalesce(p ->> 'nidn', '')), '');
  v_pend text := nullif(btrim(coalesce(p ->> 'pendidikan', '')), '');
  v_kat  text := case p ->> 'kelompok' when 'dt' then 'tetap' when 'dtt' then 'tidak_tetap' when 'industri' then 'industri' end;
  v_ada  text; v_id uuid;
begin
  if not public.pengatur_kelas() then raise exception 'Dosen luar DTPS ditambahkan admin atau Kaprodi aktif.'; end if;
  if length(v_nama) not between 3 and 120 then raise exception 'Tulis nama dosen (3–120 huruf).'; end if;
  if v_kat is null then raise exception 'Pilih kelompok: dosen tetap prodi lain (DT), dosen tidak tetap (DTT), atau industri.'; end if;
  if v_nidn is not null and v_nidn !~ '^[A-Za-z0-9.-]{4,30}$' then raise exception 'NIDN/NIDK: 4–30 huruf, angka, titik, atau strip.'; end if;
  if v_pend is not null and v_pend not in ('S2', 'S3') then raise exception 'Pendidikan: S2 atau S3.'; end if;
  if v_nidn is not null then
    select nama into v_ada from dosen where lower(nidn) = lower(v_nidn);
    if found then raise exception 'NIDN % sudah terdaftar atas nama %; pilih dari daftar dosen.', v_nidn, v_ada; end if;
  end if;
  select nama into v_ada from dosen
   where lower(regexp_replace(btrim(nama), '\s+', ' ', 'g')) = lower(v_nama)
      or lower(regexp_replace(btrim(coalesce(nama_gelar, '')), '\s+', ' ', 'g')) = lower(v_nama)
   limit 1;
  if found then raise exception 'Nama % sudah terdaftar; pilih dari daftar dosen.', v_ada; end if;
  if v_nidn is null then v_nidn := 'LUAR-' || upper(substr(md5(gen_random_uuid()::text), 1, 8)); end if;
  insert into dosen (nidn, nama, email, peran, aktif, dtps, kategori, boleh_masuk, pendidikan)
  values (v_nidn, v_nama, null, 'dosen', true, false, v_kat, false, v_pend)
  returning id into v_id;
  return jsonb_build_object('id', v_id, 'nidn', v_nidn, 'nama', v_nama, 'kategori', v_kat);
end $_$;

CREATE FUNCTION public.dosen_mengampu(p_ta text) RETURNS TABLE(dosen_id uuid, sumber text)
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
begin
  if me() is null then raise exception 'Masuk sebagai pengguna terdaftar dulu.'; end if;
  return query
    select distinct kd.dosen_id, 'kelas'::text from kelas_dosen kd join kelas_kuliah k on k.id = kd.kelas_id where k.tahun_akademik = p_ta
    union
    select a.dosen_id, 'manual'::text from dosen_ampu_ts a where a.tahun_akademik = p_ta;
end $$;

CREATE TABLE public.dosen (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    nidn text NOT NULL,
    nama text NOT NULL,
    email text,
    peran text DEFAULT 'dosen'::text NOT NULL,
    sinta_id text,
    scopus_id text,
    orcid text,
    aktif boolean DEFAULT true NOT NULL,
    diubah_pada timestamp with time zone DEFAULT now() NOT NULL,
    dtps boolean DEFAULT true NOT NULL,
    pendidikan text,
    jabatan text,
    kategori text,
    riwayat_pendidikan jsonb DEFAULT '[]'::jsonb NOT NULL,
    bidang_keahlian text,
    perusahaan text,
    sesuai_kompetensi_inti boolean,
    nomor_serdos text,
    sertifikat jsonb DEFAULT '[]'::jsonb NOT NULL,
    skip text,
    stri text,
    mk_ps_lain text,
    sesuai_keahlian_mk boolean,
    tim_penyusun boolean DEFAULT false NOT NULL,
    kata_kunci text[],
    topik_keahlian text[],
    email_alternatif text,
    foto_url text,
    kelompok_keahlian text,
    tugas_belajar text,
    nip text,
    nama_gelar text,
    terakhir_aktif timestamp with time zone,
    nuptk text,
    tautan_lain jsonb,
    boleh_masuk boolean DEFAULT true NOT NULL,
    tugas_belajar_mulai date,
    tugas_belajar_selesai date,
    pangkat_golongan text,
    CONSTRAINT dosen_admin_boleh_masuk_check CHECK (((peran <> 'admin'::text) OR boleh_masuk)),
    CONSTRAINT dosen_email_isi_check CHECK (((email IS NULL) OR (btrim(email) <> ''::text))),
    CONSTRAINT dosen_foto_url_check CHECK (((foto_url IS NULL) OR (foto_url ~* '^https://drive\.google\.com/\S+$'::text))),
    CONSTRAINT dosen_jabatan_check CHECK (((jabatan IS NULL) OR (jabatan = ANY (ARRAY['tenaga_pengajar'::text, 'asisten_ahli'::text, 'lektor'::text, 'lektor_kepala'::text, 'guru_besar'::text])))),
    CONSTRAINT dosen_kata_kunci_check CHECK (((kata_kunci IS NULL) OR (cardinality(kata_kunci) <= 10))),
    CONSTRAINT dosen_kategori_check CHECK (((kategori IS NULL) OR (kategori = ANY (ARRAY['tetap'::text, 'tidak_tetap'::text, 'industri'::text])))),
    CONSTRAINT dosen_kelompok_keahlian_check CHECK (((kelompok_keahlian IS NULL) OR (kelompok_keahlian ~ '^[A-Z0-9]{2,12}$'::text))),
    CONSTRAINT dosen_nama_gelar_panjang CHECK (((nama_gelar IS NULL) OR ((length(nama_gelar) >= 3) AND (length(nama_gelar) <= 200)))),
    CONSTRAINT dosen_nip_format CHECK (((nip IS NULL) OR (nip ~ '^[0-9A-Za-z][0-9A-Za-z ./-]{1,38}[0-9A-Za-z]$'::text))),
    CONSTRAINT dosen_nuptk_format CHECK (((nuptk IS NULL) OR (nuptk ~ '^[0-9A-Za-z][0-9A-Za-z ./-]{1,38}[0-9A-Za-z]$'::text))),
    CONSTRAINT dosen_pangkat_golongan_check CHECK (((pangkat_golongan IS NULL) OR (pangkat_golongan = ANY (ARRAY['III/a'::text, 'III/b'::text, 'III/c'::text, 'III/d'::text, 'IV/a'::text, 'IV/b'::text, 'IV/c'::text, 'IV/d'::text, 'IV/e'::text])))),
    CONSTRAINT dosen_pendidikan_check CHECK (((pendidikan IS NULL) OR (pendidikan = ANY (ARRAY['S2'::text, 'S3'::text])))),
    CONSTRAINT dosen_peran_check CHECK ((peran = ANY (ARRAY['dosen'::text, 'admin'::text, 'asesor'::text, 'pimpinan'::text]))),
    CONSTRAINT dosen_riwayat_pendidikan_check CHECK ((jsonb_typeof(riwayat_pendidikan) = 'array'::text)),
    CONSTRAINT dosen_sertifikat_check CHECK ((jsonb_typeof(sertifikat) = 'array'::text)),
    CONSTRAINT dosen_skip_check CHECK (((skip IS NULL) OR (skip = ANY (ARRAY['IPM'::text, 'IPU'::text])))),
    CONSTRAINT dosen_tautan_lain_check CHECK (((tautan_lain IS NULL) OR ((jsonb_typeof(tautan_lain) = 'array'::text) AND (jsonb_array_length(tautan_lain) <= 5)))),
    CONSTRAINT dosen_topik_keahlian_check CHECK (((topik_keahlian IS NULL) OR (cardinality(topik_keahlian) <= 15))),
    CONSTRAINT dosen_tugas_belajar_bukan_dtps CHECK (((tugas_belajar IS NULL) OR (dtps IS NOT TRUE))),
    CONSTRAINT dosen_tugas_belajar_panjang CHECK (((tugas_belajar IS NULL) OR ((length(btrim(tugas_belajar)) >= 2) AND (length(btrim(tugas_belajar)) <= 200)))),
    CONSTRAINT dosen_tugas_belajar_periode_check CHECK (((tugas_belajar_selesai IS NULL) OR (tugas_belajar_mulai IS NULL) OR (tugas_belajar_selesai >= tugas_belajar_mulai))),
    CONSTRAINT dosen_tugas_belajar_tanggal_check CHECK (((tugas_belajar IS NOT NULL) OR ((tugas_belajar_mulai IS NULL) AND (tugas_belajar_selesai IS NULL))))
);

COMMENT ON COLUMN public.dosen.boleh_masuk IS 'Boleh masuk situs (155, pemilik 2026-11-22). false = tidak bisa masuk walau email tercatat; tetap ada di daftar dan dihitung akreditasi bila mengampu MK pada TS.';

COMMENT ON COLUMN public.dosen.tugas_belajar_mulai IS 'Mulai tugas belajar (156, pemilik 2026-11-22); tidak dihitung DTPS pada TS yang beririsan.';

COMMENT ON COLUMN public.dosen.tugas_belajar_selesai IS 'Selesai tugas belajar (156); kosong = masih tugas belajar.';

CREATE FUNCTION public.dosen_sedang_tb(d public.dosen) RETURNS boolean
    LANGUAGE sql STABLE
    SET search_path TO 'public'
    AS $$
  select nullif(btrim(coalesce(d.tugas_belajar, '')), '') is not null
     and (d.tugas_belajar_mulai is null
          or (d.tugas_belajar_mulai <= (now() at time zone 'Asia/Jakarta')::date
              and (d.tugas_belajar_selesai is null or d.tugas_belajar_selesai >= (now() at time zone 'Asia/Jakarta')::date)))
$$;

CREATE FUNCTION public.email_saya() RETURNS text
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  with cocok as (
    select lower(d.email) as email, d.boleh_masuk from public.dosen d
     where lower(d.email) = lower(auth.jwt() ->> 'email')
        or lower(d.email_alternatif) = lower(auth.jwt() ->> 'email')
     -- coalesce: email kosong -> false (DESC menaruh NULL paling depan)
     order by coalesce(lower(d.email) = lower(auth.jwt() ->> 'email'), false) desc, d.aktif desc
     limit 1)
  select case when exists (select 1 from cocok)
              then (select case when c.boleh_masuk then c.email end from cocok c)
              else lower(auth.jwt() ->> 'email') end
$$;

CREATE FUNCTION public.evaluasi_perlu_tl() RETURNS TABLE(evaluasi_id bigint, dosen_id uuid, tahun_akademik text, semester text, kode_mk text, nama_mk text, alasan text[])
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  with amb as (select coalesce((select nilai::numeric from public.pengaturan where kunci = 'ambang_edom'), 3.00) a),
  c as (select * from public.cpl_belum_semester())
  select e.id, e.dosen_id, e.tahun_akademik, e.semester, e.kode_mk, e.nama_mk,
         array_remove(array[
           case when e.edom is not null and e.edom < amb.a then
             'EDOM ' || replace(to_char(e.edom, 'FM0.00'), '.', ',') || ' di bawah ' || replace(to_char(amb.a, 'FM0.00'), '.', ',') end,
           case when c.belum is not null then 'CPL belum tercapai: ' || array_to_string(c.belum, ', ') end,
           case when e.rps_sesuai = 'tidak' then 'pelaksanaan tidak sesuai RPS' end], null)
  from public.evaluasi_mk e cross join amb
  left join c on c.tahun_akademik = e.tahun_akademik and c.semester = e.semester and c.kode_mk = upper(e.kode_mk)
  where (e.dosen_id = public.me() or public.lihat_semua_hibah() or public.boleh_mutu())
    and not exists (select 1 from public.evaluasi_tindak t where t.evaluasi_id = e.id)
    and ((e.edom is not null and e.edom < amb.a) or c.belum is not null or e.rps_sesuai = 'tidak')
  order by e.tahun_akademik desc, e.semester desc, e.kode_mk
$$;

CREATE FUNCTION public.formulir_kunci_sistem() RETURNS text[]
    LANGUAGE sql IMMUTABLE
    AS $$
  select array['kode_verifikasi', 'sah_wali', 'sah_kaprodi', 'stempel_wali', 'stempel_kaprodi']
$$;

CREATE FUNCTION public.formulir_mhs_verifikasi(p_kode text) RETURNS jsonb
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $_$
  select jsonb_build_object('jenis', o.jenis, 'nama', o.nama, 'nim', o.nim, 'data', o.data - 'kode_verifikasi',
           'wali', (select coalesce(nullif(d.nama_gelar, ''), d.nama) from dosen d where d.id = o.pembimbing_id),
           'wali_nip', (select d.nip from dosen d where d.id = o.pembimbing_id), 'diajukan', o.dibuat,
           'status', o.status,
           'pindai', exists (select 1 from pengajuan_berkas b where b.pengajuan_id = o.id and b.jenis = 'formulir_ttd'))
    from pengajuan_mahasiswa o
   where o.jenis in ('cuti', 'undur_diri') and o.data ->> 'kode_verifikasi' = p_kode and p_kode ~ '^[0-9a-f-]{36}$'
     and (o.status = 'disetujui'
          or (o.status in ('pembimbing', 'admin') and (o.data ? 'stempel_wali' or o.data ? 'stempel_kaprodi')))
$_$;

CREATE TABLE public.pengajuan_mahasiswa (
    id bigint NOT NULL,
    jenis text NOT NULL,
    nim text NOT NULL,
    nama text NOT NULL,
    email text NOT NULL,
    pembimbing_id uuid,
    data jsonb DEFAULT '{}'::jsonb NOT NULL,
    status text DEFAULT 'draf'::text NOT NULL,
    token_hash text NOT NULL,
    tautan_dikirim timestamp with time zone DEFAULT now() NOT NULL,
    prestasi_id bigint,
    dibuat timestamp with time zone DEFAULT now() NOT NULL,
    diperbarui timestamp with time zone DEFAULT now() NOT NULL,
    tahap text DEFAULT 'pengajuan'::text NOT NULL,
    data_selesai jsonb DEFAULT '{}'::jsonb NOT NULL,
    luaran_id bigint,
    pemeriksa_dikabari text,
    pemeriksa_antre timestamp with time zone,
    kabar_id bigint,
    ta_penguji text[] DEFAULT '{}'::text[] NOT NULL,
    ta_penguji_luar text,
    ta_penguji_oleh text,
    ta_penguji_waktu timestamp with time zone,
    tanda_terima timestamp with time zone,
    dibuka timestamp with time zone,
    CONSTRAINT pengajuan_mahasiswa_data_check CHECK (((jsonb_typeof(data) = 'object'::text) AND (length((data)::text) <= 8000))),
    CONSTRAINT pengajuan_mahasiswa_email_check CHECK ((email ~ '^[^@\s]+@[^@\s]+\.[^@\s]+$'::text)),
    CONSTRAINT pengajuan_mahasiswa_jenis_check CHECK ((jenis = ANY (ARRAY['kp'::text, 'lomba'::text, 'surat'::text, 'ta'::text, 'luaran'::text, 'yudisium'::text, 'kabar'::text, 'cuti'::text, 'undur_diri'::text]))),
    CONSTRAINT pengajuan_mahasiswa_nama_check CHECK (((length(btrim(nama)) >= 2) AND (length(btrim(nama)) <= 120))),
    CONSTRAINT pengajuan_mahasiswa_nim_check CHECK ((nim ~ '^[0-9]{6,15}$'::text)),
    CONSTRAINT pengajuan_mahasiswa_status_check CHECK ((status = ANY (ARRAY['draf'::text, 'pembimbing'::text, 'admin'::text, 'disetujui'::text, 'dikembalikan'::text, 'ditolak'::text, 'dibatalkan'::text]))),
    CONSTRAINT pengajuan_mahasiswa_tahap_check CHECK (((tahap = ANY (ARRAY['pengajuan'::text, 'selesai'::text])) AND ((tahap = 'pengajuan'::text) OR (jenis = 'kp'::text)) AND (jsonb_typeof(data_selesai) = 'object'::text) AND (length((data_selesai)::text) <= 8000))),
    CONSTRAINT pengajuan_ta_penguji_cek CHECK (((cardinality(ta_penguji) <= 2) AND ((ta_penguji_luar IS NULL) OR ((length(ta_penguji_luar) >= 3) AND (length(ta_penguji_luar) <= 300)))))
);

CREATE FUNCTION public.formulir_peran(p public.pengajuan_mahasiswa) RETURNS text
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  select case when p.jenis = 'cuti' and p.status = 'pembimbing' and me() is not null and me() = p.pembimbing_id then 'wali'
              when p.jenis in ('cuti', 'undur_diri') and p.status = 'admin' and koordinator_aktif('kaprodi') then 'kaprodi' end
$$;

CREATE FUNCTION public.formulir_stempel_catat(p_berkas bigint, p_url text, p_nama text) RETURNS text
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $_$
declare b pengajuan_berkas; p pengajuan_mahasiswa; v_peran text; v_nama text;
begin
  select * into b from pengajuan_berkas where id = p_berkas and jenis = 'formulir_ttd';
  if b.id is null or b.url is null then raise exception 'Formulir bertanda tangan tidak ditemukan.'; end if;
  select * into p from pengajuan_mahasiswa where id = b.pengajuan_id for update;
  v_peran := formulir_peran(p);
  if v_peran is null then
    raise exception 'QR pada formulir dibubuhkan dosen wali mahasiswa ini (tahap dosen wali) atau Kaprodi yang sedang menjabat (tahap Kaprodi).'; end if;
  if p.data ? ('stempel_' || v_peran) then raise exception 'QR Anda sudah dibubuhkan pada formulir ini.'; end if;
  if coalesce(p_url, '') !~* '^https://\S+$' then raise exception 'Alamat berkas tidak sah.'; end if;
  select coalesce(nullif(d.nama_gelar, ''), d.nama) into v_nama from dosen d where d.id = me();
  update pengajuan_berkas set url = p_url, nama = left(coalesce(nullif(btrim(p_nama), ''), b.nama), 200) where id = b.id;
  update pengajuan_mahasiswa set data = data || jsonb_build_object('stempel_' || v_peran, jsonb_build_object('nama', v_nama, 'waktu', now())),
         diperbarui = now() where id = p.id;
  return b.url;
end $_$;

CREATE FUNCTION public.formulir_stempel_siap(p_id bigint) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare p pengajuan_mahasiswa; v_peran text; v_b bigint; v_kode text;
begin
  select * into p from pengajuan_mahasiswa where id = p_id for update;
  if p.id is null or p.jenis not in ('cuti', 'undur_diri') then raise exception 'Pengajuan tidak ditemukan.'; end if;
  v_peran := formulir_peran(p);
  if v_peran is null then
    raise exception 'QR pada formulir dibubuhkan dosen wali mahasiswa ini (tahap dosen wali) atau Kaprodi yang sedang menjabat (tahap Kaprodi).'; end if;
  select b.id into v_b from pengajuan_berkas b where b.pengajuan_id = p.id and b.jenis = 'formulir_ttd' and b.url is not null;
  if v_b is null then raise exception 'Mahasiswa belum mengunggah formulir bertanda tangan.'; end if;
  v_kode := coalesce(p.data ->> 'kode_verifikasi', gen_random_uuid()::text);
  if not (p.data ? 'kode_verifikasi') then
    update pengajuan_mahasiswa set data = data || jsonb_build_object('kode_verifikasi', v_kode) where id = p.id; end if;
  return jsonb_build_object('kode', v_kode, 'peran', v_peran, 'berkas', v_b, 'sudah', p.data ? ('stempel_' || v_peran));
end $$;

CREATE FUNCTION public.formulir_ttd_berkas_jaga() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
begin
  if tg_op = 'INSERT' then
    if new.jenis <> 'formulir_ttd' then return new; end if;
    if not exists (select 1 from pengajuan_mahasiswa where id = new.pengajuan_id and jenis in ('cuti', 'undur_diri')) then
      raise exception 'Formulir bertanda tangan hanya untuk cuti akademik dan pengunduran diri.'; end if;
    if exists (select 1 from pengajuan_berkas where pengajuan_id = new.pengajuan_id and jenis = 'formulir_ttd') then
      raise exception 'Formulir bertanda tangan sudah diunggah. Buang yang lama dulu bila ingin menggantinya.'; end if;
    update pengajuan_mahasiswa set data = data - 'stempel_wali' - 'stempel_kaprodi' where id = new.pengajuan_id;
    return new;
  end if;
  if old.jenis = 'formulir_ttd' then
    update pengajuan_mahasiswa set data = data - 'stempel_wali' - 'stempel_kaprodi' where id = old.pengajuan_id;
  end if;
  return old;
end $$;

CREATE FUNCTION public.galat_catat(p_halaman text, p_pesan text, p_sumber text, p_jenis text, p_peramban text) RETURNS void
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare
  v_hal text := left(split_part(split_part(btrim(coalesce(p_halaman, '')), '?', 1), '#', 1), 200);
  v_pesan text := left(btrim(coalesce(p_pesan, '')), 500);
  v_sumber text := left(split_part(btrim(coalesce(p_sumber, '')), '?', 1), 300);
  v_jenis text := lower(btrim(coalesce(p_jenis, '')));
  v_sidik text;
begin
  if v_hal = '' or v_pesan = '' or v_jenis not in ('galat', 'janji', 'muat') then return; end if;
  v_sidik := md5(v_hal || '|' || v_pesan || '|' || v_sumber);
  if not exists (select 1 from galat_halaman where sidik = v_sidik)
     and (select count(*) from galat_halaman) >= 1000 then return; end if;
  insert into galat_halaman (sidik, halaman, pesan, sumber, jenis, peramban)
  values (v_sidik, v_hal, v_pesan, v_sumber, v_jenis, left(coalesce(p_peramban, ''), 200))
  on conflict (sidik) do update set jumlah = least(galat_halaman.jumlah + 1, 1000000), terakhir = now(),
    peramban = excluded.peramban, selesai = false;
  if random() < 0.02 then delete from galat_halaman where terakhir < now() - interval '90 days'; end if;
exception when others then return;
end $$;

CREATE TABLE public.galat_halaman (
    id bigint NOT NULL,
    sidik text NOT NULL,
    halaman text NOT NULL,
    pesan text NOT NULL,
    sumber text DEFAULT ''::text NOT NULL,
    jenis text NOT NULL,
    peramban text DEFAULT ''::text NOT NULL,
    jumlah integer DEFAULT 1 NOT NULL,
    pertama timestamp with time zone DEFAULT now() NOT NULL,
    terakhir timestamp with time zone DEFAULT now() NOT NULL,
    selesai boolean DEFAULT false NOT NULL,
    CONSTRAINT galat_halaman_jenis_check CHECK ((jenis = ANY (ARRAY['galat'::text, 'janji'::text, 'muat'::text])))
);

CREATE FUNCTION public.galat_daftar() RETURNS SETOF public.galat_halaman
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
begin
  if not is_admin() then raise exception 'Daftar galat halaman hanya untuk admin.'; end if;
  return query select * from galat_halaman order by selesai, terakhir desc limit 500;
end $$;

CREATE FUNCTION public.galat_tandai(p_id bigint[], p_selesai boolean DEFAULT true) RETURNS integer
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare n int;
begin
  if not is_admin() then raise exception 'Menandai galat halaman hanya untuk admin.'; end if;
  update galat_halaman set selesai = coalesce(p_selesai, true) where id = any(coalesce(p_id, '{}'));
  get diagnostics n = row_count;
  return n;
end $$;

CREATE FUNCTION public.hanya_baca() RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  select exists (select 1 from public.dosen d
    where lower(d.email) = public.email_saya() and d.aktif
      and d.peran = 'pimpinan' and not coalesce(d.dtps, false))
$$;

CREATE FUNCTION public.hapus_bukti_awal(k uuid) RETURNS text
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare lama text;
begin
  if not (public.is_admin() or public.penulis_karya(k)) then
    raise exception 'Hanya penulis karya ini atau admin yang boleh menghapus buktinya.';
  end if;
  select bukti_url into lama from public.karya where id = k;
  if not found then raise exception 'Karya tidak ditemukan.'; end if;
  if lama is not null then
    update public.karya set bukti_url = null where id = k;
  end if;
  return lama;
end $$;

CREATE FUNCTION public.hapus_bukti_prestasi() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
begin
  delete from public.lkps_bukti where tabel = 'lkps_prestasi_mahasiswa' and baris_id = old.id;
  return old;
end $$;

CREATE FUNCTION public.hari_libur_antara(p_dari date, p_sampai date) RETURNS jsonb
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
begin
  if p_dari is null or p_sampai is null or p_sampai < p_dari or p_sampai - p_dari > 400 then
    raise exception 'Rentang tanggal hari libur 1-400 hari.';
  end if;
  return coalesce((select jsonb_agg(jsonb_build_object('tanggal', h.tanggal, 'nama', h.nama, 'jenis', h.jenis) order by h.tanggal)
                     from public.hari_libur h where h.tanggal between p_dari and p_sampai), '[]'::jsonb);
end $$;

CREATE FUNCTION public.hibah_rekap() RETURNS jsonb
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  select case when public.me() is null then '[]'::jsonb else coalesce((
    select jsonb_agg(jsonb_build_object(
      'tahun', x.tahun_usulan, 'kategori', x.kategori, 'skema', x.skema, 'kelompok', x.kelompok,
      'status', x.status, 'n', x.n, 'dana_usulan', x.du, 'dana_disetujui', x.dd)
      order by x.tahun_usulan, x.kategori, x.skema, x.status)
    from (select h.tahun_usulan, h.kategori, coalesce(r.nama, 'Belum dipilih') skema,
                 coalesce(k.nama, '') kelompok, h.status,
                 count(*)::int n, coalesce(sum(h.dana_usulan), 0) du, coalesce(sum(h.dana_disetujui), 0) dd
          from public.hibah_ajuan h
          left join public.ref_skema_dana r on r.kode = h.skema_kode
          left join public.ref_kelompok_dana k on k.kode = r.kelompok
          group by 1, 2, 3, 4, 5) x), '[]'::jsonb) end
$$;

CREATE FUNCTION public.id_dosen_login() RETURNS uuid
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  select d.id from public.dosen d where lower(d.email) = public.email_saya() limit 1
$$;

CREATE FUNCTION public.insentif_ajukan(p_judul text, p_ids bigint[], p_catatan text DEFAULT NULL::text) RETURNS bigint
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare v_id bigint; n int;
begin
  if not pengelola_insentif() then raise exception 'Pengajuan ke fakultas dibuat admin prodi atau Kaprodi aktif.'; end if;
  if coalesce(cardinality(p_ids), 0) = 0 then raise exception 'Pilih minimal satu klaim.'; end if;
  select count(*) into n from insentif_publikasi where id = any(p_ids) and status <> 'siap';
  if n > 0 or (select count(*) from insentif_publikasi where id = any(p_ids)) <> cardinality(p_ids) then
    raise exception 'Hanya klaim berstatus siap yang bisa diajukan.'; end if;
  insert into insentif_pengajuan (judul, catatan) values (btrim(p_judul), nullif(btrim(coalesce(p_catatan, '')), '')) returning id into v_id;
  update insentif_publikasi set status = 'diajukan', pengajuan_id = v_id, diperbarui = now(), oleh = me() where id = any(p_ids);
  return v_id;
end $$;

CREATE FUNCTION public.insentif_batal(p_karya uuid) RETURNS void
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare i record;
begin
  select * into i from insentif_publikasi where karya_id = p_karya;
  if i.id is null then return; end if;
  if i.pengklaim_id <> me() and not pengelola_insentif() then raise exception 'Hanya pengklaim yang bisa membatalkan.'; end if;
  if i.status not in ('diklaim', 'dikembalikan') then
    raise exception 'Klaim berstatus % tidak bisa dibatalkan; hubungi admin prodi.', i.status; end if;
  delete from insentif_publikasi where id = i.id;
end $$;

CREATE FUNCTION public.insentif_berkas_kurang(p_karya uuid) RETURNS text[]
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  select coalesce(array_agg(x.j order by x.o), '{}')
    from unnest(array['naskah', 'korespondensi']) with ordinality x(j, o)
   where (x.j = 'naskah' or exists (
           select 1 from karya_penulis p
            where p.karya_id = p_karya and p.korespondensi
              and p.dosen_id = coalesce((select i.pengklaim_id from insentif_publikasi i where i.karya_id = p_karya), me())))
     and not exists (select 1 from karya_bukti b where b.karya_id = p_karya and b.jenis = x.j)
$$;

CREATE FUNCTION public.insentif_formulir_simpan(p_id bigint, p_formulir jsonb) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare k insentif_publikasi; f jsonb;
begin
  select * into k from insentif_publikasi where id = p_id;
  if k.id is null then raise exception 'Klaim tidak ditemukan.'; end if;
  if not ((k.pengklaim_id = me() and k.status in ('diklaim', 'dikembalikan', 'siap'))
          or (pengelola_insentif() and k.status <> 'cair')) then
    raise exception 'Formulir diisi pengklaim sebelum diajukan, atau admin prodi / Kaprodi.';
  end if;
  if p_formulir is null or jsonb_typeof(p_formulir) <> 'object' then raise exception 'Isian formulir tidak sah.'; end if;
  select coalesce(jsonb_object_agg(key, value), '{}'::jsonb) into f from jsonb_each(p_formulir)
   where key in ('jenis', 'kuartil', 'sinta', 'issn', 'institusi_penerbit', 'nama_buku', 'isbn', 'penerbit', 'jumlah_halaman',
                 'hibah', 'nama_hibah', 'prodi_mahasiswa');
  if f ? 'jenis' and not (f ->> 'jenis' in ('buku', 'bab_buku', 'jurnal_int', 'prosiding_int', 'jurnal_nas', 'jurnal_uper')) then
    raise exception 'Jenis publikasi pada formulir tidak dikenal.';
  end if;
  if f ? 'kuartil' and not (f ->> 'kuartil' in ('Q1', 'Q2', 'Q3', 'Q4')) then raise exception 'Kuartil harus Q1-Q4.'; end if;
  if f ? 'sinta' and not (f ->> 'sinta' in ('1', '2', '3', '4', '5', '6')) then raise exception 'Peringkat Sinta harus 1-6.'; end if;
  if f ? 'hibah' and jsonb_typeof(f -> 'hibah') <> 'boolean' then raise exception 'Isian hibah harus ya/tidak.'; end if;
  if f ? 'prodi_mahasiswa' and jsonb_typeof(f -> 'prodi_mahasiswa') <> 'object' then raise exception 'Program studi mahasiswa tidak sah.'; end if;
  if length(f::text) > 8000 then raise exception 'Isian formulir terlalu panjang.'; end if;
  update insentif_publikasi set formulir = f, diperbarui = now(), oleh = me() where id = p_id;
  return f;
end $$;

CREATE FUNCTION public.insentif_hasil(p_ids bigint[], p_status text, p_catatan text DEFAULT NULL::text) RETURNS integer
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare n int;
begin
  if not pengelola_insentif() then raise exception 'Hasil pengajuan dicatat admin prodi atau Kaprodi aktif.'; end if;
  if p_status not in ('disetujui', 'ditolak', 'cair', 'siap') then raise exception 'Status hasil tidak dikenal: %.', p_status; end if;
  -- Asal yang sah: diajukan -> disetujui | ditolak | siap (ditarik dari pengajuan); disetujui -> cair.
  select count(*) into n from insentif_publikasi where id = any(p_ids)
     and not ((status = 'diajukan' and p_status in ('disetujui', 'ditolak', 'siap')) or (status = 'disetujui' and p_status = 'cair'));
  if n > 0 then raise exception 'Ada klaim yang statusnya tidak bisa diubah menjadi %.', p_status; end if;
  update insentif_publikasi set status = p_status, pengajuan_id = case when p_status = 'siap' then null else pengajuan_id end,
         catatan = coalesce(nullif(btrim(coalesce(p_catatan, '')), ''), catatan), diperbarui = now(), oleh = me()
   where id = any(p_ids);
  get diagnostics n = row_count;
  return n;
end $$;

CREATE FUNCTION public.insentif_klaim(p_karya uuid) RETURNS bigint
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare k record; i record; v_id bigint; v_tahun int := extract(year from now() at time zone 'Asia/Jakarta')::int;
begin
  if me() is null then raise exception 'Masuk dulu.'; end if;
  select id, kategori, tahun, status into k from karya where id = p_karya;
  if k.id is null then raise exception 'Publikasi tidak ditemukan.'; end if;
  if not penulis_karya(p_karya) then raise exception 'Hanya penulis publikasi ini yang bisa mengklaim insentif.'; end if;
  if k.kategori <> 'publikasi' then raise exception 'Insentif hanya untuk publikasi.'; end if;
  if k.tahun <> v_tahun then raise exception 'Insentif hanya untuk publikasi terbit tahun % (publikasi ini %).', v_tahun, k.tahun; end if;
  if k.status = 'ditolak' then raise exception 'Publikasi ini ditolak verifikasi; perbaiki dulu.'; end if;
  select * into i from insentif_publikasi where karya_id = p_karya;
  if i.id is not null then
    if i.pengklaim_id <> me() then raise exception 'Publikasi ini sudah diklaim penulis lain (satu klaim per publikasi).'; end if;
    if i.status <> 'dikembalikan' then return i.id; end if;
    update insentif_publikasi set status = 'diklaim', diperbarui = now(), oleh = me() where id = i.id;
    return i.id;
  end if;
  insert into insentif_publikasi (karya_id, pengklaim_id, oleh) values (p_karya, me(), me()) returning id into v_id;
  return v_id;
end $$;

CREATE FUNCTION public.insentif_lampiran_url(p_id bigint) RETURNS jsonb
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare k insentif_publikasi; v_kor boolean; v_ttd text;
begin
  select * into k from insentif_publikasi where id = p_id;
  if not found then raise exception 'Klaim insentif tidak ditemukan.'; end if;
  if not (k.pengklaim_id = me() or pengelola_insentif()) then
    raise exception 'Lampiran insentif diunduh pengklaim, admin prodi, atau Kaprodi aktif.'; end if;
  v_kor := exists (select 1 from karya_penulis p where p.karya_id = k.karya_id and p.dosen_id = k.pengklaim_id and p.korespondensi);
  select s.ttd_url into v_ttd from ttd_spesimen s where s.dosen_id = k.pengklaim_id;
  return coalesce((
    select jsonb_agg(jsonb_build_object('jenis', b.jenis, 'judul', b.judul, 'url', b.url)
                     order by array_position(array['naskah', 'korespondensi'], b.jenis), b.id)
      from karya_bukti b
     where b.karya_id = k.karya_id and (b.jenis = 'naskah' or (v_kor and b.jenis = 'korespondensi'))), '[]'::jsonb)
    || case when v_ttd is null then '[]'::jsonb
            else jsonb_build_array(jsonb_build_object('jenis', 'ttd', 'judul', 'Spesimen tanda tangan pengaju', 'url', v_ttd)) end;
end $$;

CREATE FUNCTION public.insentif_periksa(p_id bigint, p_status text, p_catatan text DEFAULT NULL::text) RETURNS void
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare i record; k record; v_kurang text[];
begin
  if not pengelola_insentif() then raise exception 'Klaim insentif diperiksa admin prodi atau Kaprodi aktif.'; end if;
  select * into i from insentif_publikasi where id = p_id;
  if i.id is null then raise exception 'Klaim tidak ditemukan.'; end if;
  if i.status not in ('diklaim', 'dikembalikan', 'siap') then raise exception 'Klaim berstatus % tidak diperiksa lagi.', i.status; end if;
  if p_status = 'dikembalikan' then
    if coalesce(btrim(p_catatan), '') = '' then raise exception 'Tulis catatan: apa yang perlu diperbaiki dosen.'; end if;
  elsif p_status = 'siap' then
    select status into k from karya where id = i.karya_id;
    if k.status <> 'terverifikasi' then raise exception 'Verifikasi publikasinya dulu (status sekarang: %).', k.status; end if;
    v_kurang := insentif_berkas_kurang(i.karya_id);
    if cardinality(v_kurang) > 0 then raise exception 'Berkas belum lengkap: %.', array_to_string(v_kurang, ', '); end if;
  else raise exception 'Status pemeriksaan harus siap atau dikembalikan.';
  end if;
  update insentif_publikasi set status = p_status, catatan = nullif(btrim(coalesce(p_catatan, '')), ''), diperbarui = now(), oleh = me()
   where id = p_id;
end $$;

CREATE FUNCTION public.is_admin() RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  select exists (select 1 from public.dosen d
    where lower(d.email) = public.email_saya()
      and d.aktif and d.peran = 'admin')
$$;

CREATE FUNCTION public.isi_sha256(p jsonb) RETURNS integer
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $_$
declare
  x jsonb; u text; h text; n integer := 0; m integer;
begin
  if not public.is_admin() then raise exception 'Hanya admin.'; end if;
  for x in select * from jsonb_array_elements(coalesce(p, '[]'::jsonb)) loop
    u := x ->> 'url'; h := x ->> 'sha256';
    if u is null or h is null or h !~ '^[0-9a-f]{64}$' then continue; end if;
    update public.dokumen     set sha256 = h where url = u and sha256 is distinct from h; get diagnostics m = row_count; n := n + m;
    update public.butir_bukti set sha256 = h where url = u and sha256 is distinct from h; get diagnostics m = row_count; n := n + m;
    update public.karya_bukti set sha256 = h where url = u and sha256 is distinct from h; get diagnostics m = row_count; n := n + m;
    update public.lkps_bukti  set sha256 = h where url = u and sha256 is distinct from h; get diagnostics m = row_count; n := n + m;
  end loop;
  return n;
end $_$;

CREATE FUNCTION public.jadwal_berhalangan_rekap(p_ta text, p_semester text, p_dari date DEFAULT NULL::date, p_sampai date DEFAULT NULL::date) RETURNS jsonb
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  select case when public.me() is null then null else jsonb_build_object(
    'mingguan', (select coalesce(jsonb_agg(jsonb_build_object('hari', hari, 'slot_id', slot_id, 'n', n)), '[]'::jsonb) from (
        select b.hari, b.slot_id, count(distinct b.dosen_id) n from dosen_berhalangan b join dosen d on d.id = b.dosen_id and d.aktif
         where b.tahun_akademik = p_ta and b.semester = p_semester group by b.hari, b.slot_id) x),
    'tanggal', (select coalesce(jsonb_agg(jsonb_build_object('tanggal', tanggal, 'slot_id', slot_id, 'n', n)), '[]'::jsonb) from (
        select u.tanggal, u.slot_id, count(distinct u.dosen_id) n from (
            select t.dosen_id, t.tanggal, t.slot_id from dosen_berhalangan_tgl t
             where p_dari is not null and t.tanggal between p_dari and coalesce(p_sampai, p_dari + 60)
            union all
            select r.dosen_id, g.tg::date, s.slot_id
              from dosen_berhalangan_rentang r
              cross join lateral generate_series(greatest(r.mulai, p_dari), least(r.selesai, coalesce(p_sampai, p_dari + 60)), interval '1 day') g(tg)
              left join lateral unnest(r.slot_ids) s(slot_id) on true
             where p_dari is not null and (r.hari is null or extract(isodow from g.tg)::smallint = any(r.hari))) u
          join dosen d on d.id = u.dosen_id and d.aktif
         group by u.tanggal, u.slot_id) y)) end
$$;

CREATE FUNCTION public.jadwal_impor(p_ta text, p_semester text, p_baris jsonb, p_ganti boolean DEFAULT false) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare b jsonb; no int := 0; masuk int := 0; berkunci int := 0; dihapus int := 0; galat text[] := '{}'; ids bigint[] := '{}';
  v_kelas bigint; v_hari smallint; v_mulai time; v_selesai time; ket text;
begin
  if not pengatur_kelas() then raise exception 'Jadwal kuliah disusun admin atau Kaprodi aktif.'; end if;
  if jadwal_periode_sah(p_ta, p_semester) then
    raise exception 'Jadwal % % sudah disahkan Kaprodi. Minta Kaprodi membuka kembali sebelum mengimpor.', p_semester, p_ta; end if;
  if jsonb_typeof(p_baris) <> 'array' then raise exception 'Isi impor harus daftar jadwal.'; end if;
  if jsonb_array_length(p_baris) > 2000 then raise exception 'Paling banyak 2000 baris sekali impor.'; end if;
  for b in select * from jsonb_array_elements(p_baris) loop
    no := no + 1;
    ket := format('Baris %s (kelas %s)', no, b ->> 'kelas_id');
    begin
      v_kelas := (b ->> 'kelas_id')::bigint; v_hari := (b ->> 'hari')::smallint;
      v_mulai := (b ->> 'mulai')::time; v_selesai := (b ->> 'selesai')::time;
    exception when others then galat := galat || format('%s: isian tidak terbaca.', ket); continue;
    end;
    if not exists (select 1 from kelas_kuliah where id = v_kelas and tahun_akademik = p_ta and semester = p_semester) then
      galat := galat || format('%s: kelas tidak ada di %s %s.', ket, p_semester, p_ta); continue; end if;
    if v_hari is null or v_hari not between 1 and 7 or v_mulai is null or v_selesai is null or v_selesai <= v_mulai then
      galat := galat || format('%s: hari 1-7 dan jam selesai sesudah jam mulai.', ket); continue; end if;
    ids := ids || v_kelas;
    if exists (select 1 from jadwal_kuliah where kelas_id = v_kelas and kunci) then berkunci := berkunci + 1; continue; end if;
    insert into jadwal_kuliah (kelas_id, hari, mulai, selesai, oleh) values (v_kelas, v_hari, v_mulai, v_selesai, auth.jwt() ->> 'email')
    on conflict (kelas_id) do update set hari = excluded.hari, mulai = excluded.mulai, selesai = excluded.selesai,
      oleh = excluded.oleh, diperbarui = now();
    masuk := masuk + 1;
  end loop;
  if p_ganti then
    delete from jadwal_kuliah j using kelas_kuliah k
     where k.id = j.kelas_id and k.tahun_akademik = p_ta and k.semester = p_semester and not j.kunci and not (j.kelas_id = any(ids));
    get diagnostics dihapus = row_count;
  end if;
  return jsonb_build_object('masuk', masuk, 'berkunci', berkunci, 'dihapus', dihapus, 'galat', to_jsonb(galat));
end $$;

CREATE FUNCTION public.jadwal_periode_sah(p_ta text, p_semester text) RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  select exists (select 1 from jadwal_kuliah_sah where tahun_akademik = p_ta and semester = p_semester)
$$;

CREATE FUNCTION public.jadwal_sahkan(p_ta text, p_semester text, p_sah boolean) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare n_kelas int; n_tanpa int; bentrok text;
begin
  if not koordinator_aktif('kaprodi') then raise exception 'Jadwal kuliah disahkan Kaprodi aktif.'; end if;
  if not p_sah then
    delete from jadwal_kuliah_sah where tahun_akademik = p_ta and semester = p_semester;
    return jsonb_build_object('sah', false);
  end if;
  select count(*), count(*) filter (where j.kelas_id is null) into n_kelas, n_tanpa
    from kelas_kuliah k left join jadwal_kuliah j on j.kelas_id = k.id where k.tahun_akademik = p_ta and k.semester = p_semester;
  if n_kelas = 0 then raise exception 'Belum ada kelas % %.', p_semester, p_ta; end if;
  if n_tanpa > 0 then raise exception '% dari % kelas % % belum berjadwal.', n_tanpa, n_kelas, p_semester, p_ta; end if;
  select string_agg(distinct format('%s (%s %s dan %s %s)', d.nama, ka.kode_mk, ka.kelas, kb.kode_mk, kb.kelas), '; ') into bentrok
    from jadwal_kuliah a join kelas_kuliah ka on ka.id = a.kelas_id
    join kelas_dosen da on da.kelas_id = a.kelas_id
    join jadwal_kuliah b on b.hari = a.hari and b.kelas_id > a.kelas_id and a.mulai < b.selesai and b.mulai < a.selesai
    join kelas_kuliah kb on kb.id = b.kelas_id and kb.tahun_akademik = ka.tahun_akademik and kb.semester = ka.semester
    join kelas_dosen db on db.kelas_id = b.kelas_id and db.dosen_id = da.dosen_id
    join dosen d on d.id = da.dosen_id
   where ka.tahun_akademik = p_ta and ka.semester = p_semester;
  if bentrok is not null then raise exception 'Dosen bentrok: %.', bentrok; end if;
  insert into jadwal_kuliah_sah (tahun_akademik, semester, sah_oleh) values (p_ta, p_semester, auth.jwt() ->> 'email')
  on conflict (tahun_akademik, semester) do update set sah_oleh = excluded.sah_oleh, sah_pada = now();
  return jsonb_build_object('sah', true, 'kelas', n_kelas);
end $$;

CREATE FUNCTION public.jadwal_simpan(p jsonb) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare v_kelas bigint := nullif(p ->> 'kelas_id', '')::bigint; k kelas_kuliah; j jadwal_kuliah; v_sah boolean;
  v_hari smallint := nullif(p ->> 'hari', '')::smallint; v_mulai time := nullif(p ->> 'mulai', '')::time;
  v_selesai time := nullif(p ->> 'selesai', '')::time; v_ruang text := nullif(btrim(coalesce(p ->> 'ruang', '')), '');
begin
  if not pengatur_kelas() then raise exception 'Jadwal kuliah disusun admin atau Kaprodi aktif.'; end if;
  select * into k from kelas_kuliah where id = v_kelas;
  if not found then raise exception 'Kelas tidak ditemukan.'; end if;
  select * into j from jadwal_kuliah where kelas_id = v_kelas;
  v_sah := jadwal_periode_sah(k.tahun_akademik, k.semester);
  if v_sah and (j.kelas_id is null or v_hari is distinct from j.hari or v_mulai is distinct from j.mulai
                or v_selesai is distinct from j.selesai) then
    raise exception 'Jadwal % % sudah disahkan Kaprodi: hari dan jam terkunci (ruang tetap boleh diisi). Minta Kaprodi membuka kembali.',
      k.semester, k.tahun_akademik;
  end if;
  if v_hari is null then
    delete from jadwal_kuliah where kelas_id = v_kelas;
    return jsonb_build_object('kelas_id', v_kelas, 'hapus', true);
  end if;
  if v_mulai is null or v_selesai is null or v_selesai <= v_mulai then
    raise exception 'Kelas % %: jam selesai harus sesudah jam mulai.', k.kode_mk, k.kelas; end if;
  insert into jadwal_kuliah (kelas_id, hari, mulai, selesai, ruang, kunci, oleh)
  values (v_kelas, v_hari, v_mulai, v_selesai, v_ruang, coalesce((p ->> 'kunci')::boolean, false), auth.jwt() ->> 'email')
  on conflict (kelas_id) do update set hari = excluded.hari, mulai = excluded.mulai, selesai = excluded.selesai, ruang = excluded.ruang,
    kunci = case when p ? 'kunci' then excluded.kunci else jadwal_kuliah.kunci end, oleh = excluded.oleh, diperbarui = now();
  return jsonb_build_object('kelas_id', v_kelas, 'hapus', false);
end $$;

CREATE FUNCTION public.jadwal_ta_jaga_penguji() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare p pengajuan_mahasiswa; v_luar text := nullif(btrim(coalesce(new.penguji_luar, '')), '');
begin
  if new.pengajuan_id is null or me() is null then return new; end if;   -- baris catatan admin; SQL Editor / layanan
  select * into p from pengajuan_mahasiswa where id = new.pengajuan_id;
  if p.id is null or (cardinality(p.ta_penguji) = 0 and p.ta_penguji_luar is null) then return new; end if;   -- sebelum 249
  if coalesce(new.penguji, '{}') = p.ta_penguji and v_luar is not distinct from p.ta_penguji_luar then return new; end if;
  if not koordinator_aktif('koordinator_ta') then
    raise exception 'Penguji ditetapkan Koordinator TA (Daftar mahasiswa TA atau Pengajuan mahasiswa).'; end if;
  if cardinality(coalesce(new.penguji, '{}')) > 2 or (v_luar is not null and length(v_luar) not between 3 and 300) then
    raise exception 'Penguji paling banyak dua (penguji 1 dan penguji 2).'; end if;
  update pengajuan_mahasiswa set ta_penguji = coalesce(new.penguji, '{}'), ta_penguji_luar = v_luar,
         ta_penguji_oleh = (select nama from dosen where id = me()), ta_penguji_waktu = now()
   where id = p.id;
  return new;
end;
$$;

CREATE FUNCTION public.jaga_email_alternatif() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
begin
  new.email_alternatif := nullif(lower(trim(coalesce(new.email_alternatif, ''))), '');
  if new.email_alternatif is not null then
    if new.email_alternatif = lower(new.email) then
      raise exception 'Email alternatif sama dengan email utama.';
    end if;
    if exists (select 1 from public.dosen d where d.id <> new.id
               and (lower(d.email) = new.email_alternatif or lower(d.email_alternatif) = new.email_alternatif)) then
      raise exception 'Email alternatif % sudah dipakai dosen lain.', new.email_alternatif;
    end if;
  end if;
  if exists (select 1 from public.dosen d where d.id <> new.id and lower(d.email_alternatif) = lower(new.email)) then
    raise exception 'Email % sudah menjadi email alternatif dosen lain.', new.email;
  end if;
  return new;
end $$;

CREATE FUNCTION public.jaga_evaluasi_mk() RETURNS trigger
    LANGUAGE plpgsql
    SET search_path TO 'public'
    AS $$
begin
  if public.boleh_mutu() then return new; end if;
  if (new.tahun_akademik, new.semester, new.kode_mk, new.nama_mk, new.dosen_id, new.edom, new.edom_responden)
     is distinct from (old.tahun_akademik, old.semester, old.kode_mk, old.nama_mk, old.dosen_id, old.edom, old.edom_responden) then
    raise exception 'Hanya admin atau GKM yang mengubah mata kuliah, dosen, dan angka EDOM.';
  end if;
  return new;
end $$;

CREATE FUNCTION public.jaga_hanya_baca() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
begin
  if public.hanya_baca() then
    -- Penetapan oleh Dekan aktif (116, 134; keputusan pemilik 2026-11-19/21); tanda tangan SK prodi (201, pemilik 2026-11-28).
    if tg_table_name in ('mk_rps', 'mk_rps_pengesahan', 'mk_padanan_sah', 'surat', 'surat_jejak', 'surat_nomor_urut', 'surat_kabar')
       and public.koordinator_aktif('dekan') then
      if tg_level = 'STATEMENT' then return null; end if;
      return case when tg_op = 'DELETE' then old else new end;
    end if;
    -- catat_aktif (123): pimpinan boleh memperbarui terakhir_aktif miliknya saja.
    if tg_level = 'ROW' and tg_table_name = 'dosen' and tg_op = 'UPDATE'
       and (to_jsonb(new) - 'terakhir_aktif') = (to_jsonb(old) - 'terakhir_aktif') then
      return new;
    end if;
    raise exception 'Akun pimpinan hanya untuk melihat (hanya-baca).' using errcode = '42501';
  end if;
  if tg_level = 'STATEMENT' then return null; end if;
  return case when tg_op = 'DELETE' then old else new end;
end $$;

CREATE FUNCTION public.jaga_hibah_ajuan() RETURNS trigger
    LANGUAGE plpgsql
    SET search_path TO 'public'
    AS $$
begin
  new.dibuat_oleh := old.dibuat_oleh;
  new.dibuat := old.dibuat;
  new.diperbarui := now();
  return new;
end $$;

CREATE FUNCTION public.jaga_kegiatan() RETURNS trigger
    LANGUAGE plpgsql
    SET search_path TO 'public'
    AS $$
begin
  new.dibuat := old.dibuat;
  new.diperbarui := now();
  return new;
end $$;

CREATE FUNCTION public.jaga_mk_rps() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
begin
  if current_setting('rps.fungsi', true) = '1' then return new; end if;   -- rps_ajukan / rps_putuskan / rps_tetapkan
  if tg_op = 'INSERT' then
    new.revisi := 0; new.sah := null; new.sah_pada := null; new.sah_oleh := null; new.sah_atas_nama := null;
    new.tetap_pada := null; new.tetap_oleh := null; new.tetap_atas_nama := null; new.kode_verifikasi := null;
  else
    new.revisi := old.revisi; new.sah := old.sah; new.sah_pada := old.sah_pada; new.sah_oleh := old.sah_oleh; new.sah_atas_nama := old.sah_atas_nama;
    new.tetap_pada := old.tetap_pada; new.tetap_oleh := old.tetap_oleh; new.tetap_atas_nama := old.tetap_atas_nama;
    new.kode_verifikasi := old.kode_verifikasi;
  end if;
  return new;
end $$;

CREATE FUNCTION public.jaga_mk_rps_tinjauan() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
begin
  if current_setting('tinjauan.fungsi', true) = '1' then return new; end if;
  if tg_op = 'INSERT' then
    if public.term_urut(new.tahun_akademik, new.semester) < coalesce((select nilai from pengaturan where kunci = 'tinjauan_rps_mulai'), 0) then
      raise exception 'Tinjauan RPS dimulai dari semester yang ditetapkan admin (pengaturan tinjauan_rps_mulai); semester ini sebelum itu.'; end if;
    if not tinjauan_nilai_ada(new.kurikulum, new.kode_mk, new.tahun_akademik, new.semester) then
      raise exception 'Nilai akhir MK ini untuk semester ini belum ada di ringkasan CPL; tinjauan dibuka setelah nilai akhir keluar.'; end if;
    new.status := 'draf'; new.rps_dasar := null; new.disetujui_pada := null; new.disetujui_oleh := null;
  else
    new.kurikulum := old.kurikulum; new.kode_mk := old.kode_mk; new.tahun_akademik := old.tahun_akademik; new.semester := old.semester;
    new.status := 'draf'; new.rps_dasar := old.rps_dasar; new.disetujui_pada := old.disetujui_pada; new.disetujui_oleh := old.disetujui_oleh;
  end if;
  new.oleh := coalesce(auth.jwt() ->> 'email', new.oleh);
  new.diperbarui := now();
  return new;
end $$;

CREATE FUNCTION public.jaga_rapat() RETURNS trigger
    LANGUAGE plpgsql
    SET search_path TO 'public'
    AS $$
begin
  new.dibuat_oleh := old.dibuat_oleh;
  new.dibuat := old.dibuat;
  new.diperbarui := now();
  return new;
end $$;

CREATE FUNCTION public.jejak_mk_rps() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
begin
  if tg_op = 'UPDATE' and new.data is not distinct from old.data then return new; end if;
  new.oleh := coalesce(auth.jwt() ->> 'email', new.oleh);
  new.diperbarui := now();
  insert into public.mk_rps_riwayat (kurikulum, kode_mk, data, status, oleh) values (new.kurikulum, new.kode_mk, new.data, new.status, new.oleh);
  return new;
end $$;

CREATE FUNCTION public.jejak_mk_struktur() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
begin
  new.oleh := coalesce(auth.jwt() ->> 'email', new.oleh);
  new.diperbarui := now();
  insert into public.mk_struktur_riwayat (kurikulum, kode_mk, data, oleh) values (new.kurikulum, new.kode_mk, new.data, new.oleh);
  return new;
end $$;

CREATE FUNCTION public.jejak_portofolio() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
begin
  new.oleh := coalesce(auth.jwt() ->> 'email', new.oleh);
  new.diunggah := now();
  return new;
end $$;

CREATE FUNCTION public.jenis_pengajuan_saya() RETURNS text[]
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  -- Pemetaan sama dengan boleh_pengajuan (231). Admin ditangani terpisah (semua jenis).
  select array_remove(array[
    case when koordinator_aktif('koordinator_ta') then 'ta' end,
    case when koordinator_aktif('koordinator_kp') then 'kp' end,
    case when koordinator_aktif('pembina_kemahasiswaan') then 'lomba' end,
    case when koordinator_aktif('pembina_kemahasiswaan') then 'luaran' end,
    case when koordinator_aktif('pembina_kemahasiswaan') then 'kabar' end,
    case when koordinator_aktif('kaprodi') then 'cuti' end,
    case when koordinator_aktif('kaprodi') then 'undur_diri' end], null)
$$;

CREATE FUNCTION public.jumlah_rujukan(u text) RETURNS integer
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare n integer;
begin
  if public.me() is null then raise exception 'Belum masuk.'; end if;
  select (select count(*) from public.dokumen     where url = u)
       + (select count(*) from public.butir_bukti where url = u)
       + (select count(*) from public.karya_bukti where url = u)
       + (select count(*) from public.lkps_bukti  where url = u)
       + (select count(*) from public.karya       where bukti_url = u)
    into n;
  return n;
end $$;

CREATE FUNCTION public.jurnal_tulis(p_kelas bigint) RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  select public.is_admin() or public.koordinator_aktif('kaprodi')
      or exists (select 1 from public.kelas_kuliah k where k.id = p_kelas and public.mengajar_kelas(k.tahun_akademik, k.semester, k.kode_mk, k.kelas))
$$;

CREATE FUNCTION public.keamanan_antrean(p_kunci text) RETURNS jsonb
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
begin
  if not mhs_kunci_sah(p_kunci) then raise exception 'Kunci layanan salah.'; end if;
  return jsonb_build_object(
    'peringatan', (select coalesce(jsonb_agg(jsonb_build_object('id', id, 'waktu', waktu, 'jenis', jenis, 'oleh', oleh, 'rinci', rinci)
                     order by id), '[]'::jsonb) from (select * from peringatan_keamanan where dikirim is null order by id limit 100) q),
    'admin', (select coalesce(jsonb_agg(distinct lower(d.email)), '[]'::jsonb) from dosen d
               where d.peran = 'admin' and coalesce(d.email, '') like '%@%'));
end;
$$;

CREATE FUNCTION public.keamanan_tandai(p_kunci text, p_ids bigint[]) RETURNS integer
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare n int;
begin
  if not mhs_kunci_sah(p_kunci) then raise exception 'Kunci layanan salah.'; end if;
  update peringatan_keamanan set dikirim = now() where id = any(p_ids) and dikirim is null;
  get diagnostics n = row_count;
  return n;
end;
$$;

CREATE FUNCTION public.kegiatan_hapus_draf() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
begin
  if old.rapat_id is not null and rapat_draf_kosong(old.rapat_id) then delete from rapat where id = old.rapat_id; end if;
  return old;
end $$;

CREATE FUNCTION public.kegiatan_rapat_sinkron(p_id bigint, p_ket_lama text DEFAULT NULL::text) RETURNS bigint
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare k kegiatan; r rapat; v_id bigint; v_tugas boolean;
begin
  if not is_admin() then raise exception 'Hanya admin prodi yang mengatur kegiatan.'; end if;
  select * into k from kegiatan where id = p_id;
  if k.id is null then raise exception 'Kegiatan tidak ditemukan.'; end if;
  if k.rapat_id is not null then select * into r from rapat where id = k.rapat_id; end if;

  if k.jenis <> 'rapat_prodi' then   -- bukan lagi rapat prodi: draf kosong dihapus, tautan dilepas
    if r.id is not null and rapat_draf_kosong(r.id) then delete from rapat where id = r.id; end if;
    if k.rapat_id is not null then update kegiatan set rapat_id = null where id = k.id; end if;
    return null;
  end if;

  if r.id is null then
    insert into rapat (judul, jenis, tanggal, mulai, selesai, tempat, agenda, status, dibuat_oleh, oleh)
    values (k.judul, 'rapat_prodi', k.mulai, k.jam_mulai, k.jam_selesai, k.tempat, k.keterangan, 'draf', me(), k.oleh)
    returning id into v_id;
    update kegiatan set rapat_id = v_id where id = k.id;
  elsif r.status = 'draf' then
    v_id := r.id;
    update rapat set judul = k.judul, tanggal = k.mulai, mulai = k.jam_mulai, selesai = k.jam_selesai, tempat = k.tempat,
      agenda = case when coalesce(trim(r.agenda), '') = '' or r.agenda is not distinct from p_ket_lama then k.keterangan else r.agenda end
     where id = v_id;
  else
    return r.id;   -- final: tidak disentuh
  end if;

  -- Peserta dosen yang dicatat ditulis ulang; tamu dan daftar hadir daring tetap.
  v_tugas := exists (select 1 from kegiatan_dosen kd where kd.kegiatan_id = k.id);
  delete from rapat_peserta where rapat_id = v_id and cara = 'dicatat' and dosen_id is not null;
  insert into rapat_peserta (rapat_id, dosen_id, nama, cara)
  select v_id, d.id, d.nama, 'dicatat' from dosen d
   where (case when v_tugas then d.id in (select kd.dosen_id from kegiatan_dosen kd where kd.kegiatan_id = k.id)
               else d.dtps and coalesce(d.aktif, true) end)
     and not exists (select 1 from rapat_peserta p where p.rapat_id = v_id and p.dosen_id = d.id);
  return v_id;
end;
$$;

CREATE FUNCTION public.kelas_batal_rapikan() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare k record; s record;
begin
  new.oleh := coalesce(auth.jwt() ->> 'email', new.oleh);
  new.diperbarui := now();
  new.alasan := btrim(new.alasan);
  if tg_op = 'UPDATE' then new.kelas_id := old.kelas_id; end if;
  select tahun_akademik, semester into k from kelas_kuliah where id = new.kelas_id;
  if k.tahun_akademik is not null then
    select * into s from semester_tanggal(new.tanggal);
    if (s.ta, s.sm) is distinct from (k.tahun_akademik, k.semester) then
      raise exception 'Tanggal batal di luar semester % %.', k.semester, k.tahun_akademik; end if;
    if new.pengganti is not null then
      select * into s from semester_tanggal(new.pengganti);
      if (s.ta, s.sm) is distinct from (k.tahun_akademik, k.semester) then
        raise exception 'Tanggal pengganti di luar semester % %.', k.semester, k.tahun_akademik; end if;
    end if;
  end if;
  return new;
end;
$$;

CREATE FUNCTION public.kelas_impor(p_ta text, p_semester text, p_baris jsonb, p_ganti boolean DEFAULT false) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare b jsonb; s text; v_dosen jsonb; v_id uuid; masuk int := 0; dihapus int := 0; galat text[] := '{}'; kunci text[] := '{}';
  no int := 0; ket text;
begin
  if not pengatur_kelas() then raise exception 'Kelas disusun admin atau Kaprodi aktif.'; end if;
  if jsonb_typeof(p_baris) <> 'array' then raise exception 'Isi impor harus daftar kelas.'; end if;
  if jsonb_array_length(p_baris) > 1000 then raise exception 'Paling banyak 1000 kelas sekali impor.'; end if;
  for b in select * from jsonb_array_elements(p_baris) loop
    no := no + 1;
    ket := format('Baris %s (%s %s)', no, b ->> 'kode_mk', b ->> 'kelas');
    if not exists (select 1 from ref_mata_kuliah where kurikulum = b ->> 'kurikulum' and kode = b ->> 'kode_mk') then
      galat := galat || format('%s: MK tidak ada di %s.', ket, b ->> 'kurikulum'); continue; end if;
    v_dosen := '[]'::jsonb;
    for s in select jsonb_array_elements_text(coalesce(b -> 'dosen', '[]'::jsonb)) loop
      select id into v_id from dosen where (nidn = btrim(s) or lower(email) = lower(btrim(s))) and aktif limit 1;
      if v_id is null then galat := galat || format('%s: dosen "%s" tidak terdaftar/aktif.', ket, s); v_dosen := null; exit; end if;
      v_dosen := v_dosen || jsonb_build_array(jsonb_build_object('dosen_id', v_id,
                   'peran', case when jsonb_array_length(v_dosen) = 0 then 'koordinator' else 'anggota' end));
    end loop;
    if v_dosen is null then continue; end if;
    begin
      perform kelas_simpan(b || jsonb_build_object('tahun_akademik', p_ta, 'semester', p_semester, 'dosen', v_dosen, 'id', null));
      masuk := masuk + 1;
      kunci := kunci || (b ->> 'kurikulum' || '|' || (b ->> 'kode_mk') || '|' || btrim(b ->> 'kelas'));
    exception when others then galat := galat || format('%s: %s', ket, sqlerrm);
    end;
  end loop;
  if p_ganti then
    delete from kelas_kuliah k where k.tahun_akademik = p_ta and k.semester = p_semester
      and not (k.kurikulum || '|' || k.kode_mk || '|' || k.kelas = any(kunci));
    get diagnostics dihapus = row_count;
  end if;
  return jsonb_build_object('masuk', masuk, 'dihapus', dihapus, 'galat', to_jsonb(galat));
end $$;

CREATE FUNCTION public.kelas_ke_cpl(p_ta text, p_semester text) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare
  r record; n int := 0; bentrok text[] := '{}'; tanpa text[] := '{}'; ganti text[] := '{}';
  v_email text; v_nama text; v_sebab text;
begin
  if not pengatur_kelas() then raise exception 'Kelas disusun admin atau Kaprodi aktif.'; end if;
  for r in
    select k.kode_mk, k.kelas, min(m.nama) as nama, count(*) as n, min(k.id) as kelas_id, min(k.kurikulum) as kurikulum
      from kelas_kuliah k
      join ref_mata_kuliah m on m.kurikulum = k.kurikulum and m.kode = k.kode_mk
     where k.tahun_akademik = p_ta and k.semester = p_semester
     group by k.kode_mk, k.kelas
  loop
    if r.n > 1 then bentrok := bentrok || (r.kode_mk || ' ' || r.kelas); continue; end if;
    v_email := null; v_nama := null; v_sebab := null;
    -- Koordinator kelas yang bisa masuk (perilaku 136).
    select lower(d.email) into v_email
      from kelas_dosen kd join dosen d on d.id = kd.dosen_id
     where kd.kelas_id = r.kelas_id and kd.peran = 'koordinator'
       and d.email is not null and coalesce(d.aktif, true) and d.boleh_masuk
     limit 1;
    if v_email is null then
      if not exists (select 1 from kelas_dosen where kelas_id = r.kelas_id) then
        tanpa := tanpa || (r.kode_mk || ' ' || r.kelas); continue;
      end if;
      -- 1. Anggota DTPS kelas.
      select lower(d.email), coalesce(d.nama_gelar, d.nama) into v_email, v_nama
        from kelas_dosen kd join dosen d on d.id = kd.dosen_id
       where kd.kelas_id = r.kelas_id and coalesce(d.dtps, false)
         and d.email is not null and coalesce(d.aktif, true) and d.boleh_masuk
       order by kd.urutan nulls last, d.nama
       limit 1;
      v_sebab := 'anggota DTPS kelas';
      -- 2. Koordinator MK.
      if v_email is null then
        select lower(d.email), coalesce(d.nama_gelar, d.nama) into v_email, v_nama
          from ref_mata_kuliah m join dosen d on d.nidn = m.koordinator_nidn
         where m.kurikulum = r.kurikulum and m.kode = r.kode_mk
           and d.email is not null and coalesce(d.aktif, true) and d.boleh_masuk;
        v_sebab := 'koordinator MK';
      end if;
      -- 3. Admin prodi.
      if v_email is null then
        select lower(d.email), coalesce(d.nama_gelar, d.nama) into v_email, v_nama
          from dosen d
         where d.peran = 'admin' and d.aktif and d.email is not null
         order by (d.id = me()) desc, d.nama
         limit 1;
        v_sebab := 'admin prodi';
      end if;
      if v_email is null then tanpa := tanpa || (r.kode_mk || ' ' || r.kelas); continue; end if;
      ganti := ganti || (r.kode_mk || ' ' || r.kelas || ': ' || v_nama || ' (' || v_sebab || ')');
    end if;
    insert into cpl_kelas (tahun_akademik, semester, kode_mk, nama_mk, kelas, dosen_email, oleh)
    values (p_ta, p_semester, r.kode_mk, left(r.nama, 150), r.kelas, v_email, auth.jwt() ->> 'email')
    on conflict (tahun_akademik, semester, kode_mk, kelas) do update
      set nama_mk = excluded.nama_mk, dosen_email = excluded.dosen_email, oleh = excluded.oleh;
    n := n + 1;
  end loop;
  return jsonb_build_object('disalin', n, 'bentrok_kurikulum', to_jsonb(bentrok), 'tanpa_koordinator', to_jsonb(tanpa),
    'pengganti', to_jsonb(ganti));
end $$;

CREATE FUNCTION public.kelas_pertemuan_rapikan() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare k record; s record;
begin
  new.oleh := coalesce(auth.jwt() ->> 'email', new.oleh);
  new.diperbarui := now();
  new.materi := btrim(new.materi);
  new.pengajar := nullif(btrim(coalesce(new.pengajar, '')), '');
  new.catatan := nullif(btrim(coalesce(new.catatan, '')), '');
  if new.dosen_id is not null then
    if not exists (select 1 from kelas_dosen kd where kd.kelas_id = new.kelas_id and kd.dosen_id = new.dosen_id) then
      raise exception 'Pengajar pertemuan harus dosen kelas ini (Penyusunan kelas), atau tulis nama pengajar dari luar.'; end if;
    new.pengajar := null;
  end if;
  if tg_op = 'UPDATE' then new.kelas_id := old.kelas_id; end if;
  -- 211: tanggal di semester kelas dan tidak sesudah hari ini (WIB).
  if tg_op = 'INSERT' or new.tanggal is distinct from old.tanggal then
    if new.tanggal > (now() at time zone 'Asia/Jakarta')::date then raise exception 'Tanggal belum lewat.'; end if;
    select tahun_akademik, semester into k from kelas_kuliah where id = new.kelas_id;
    select * into s from semester_tanggal(new.tanggal);
    if k.tahun_akademik is not null and (s.ta, s.sm) is distinct from (k.tahun_akademik, k.semester) then
      raise exception 'Tanggal di luar semester % % (tanggal itu termasuk semester % %).', k.semester, k.tahun_akademik, s.sm, s.ta;
    end if;
  end if;
  return new;
end;
$$;

CREATE FUNCTION public.kelas_simpan(p jsonb) RETURNS bigint
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare v_id bigint := nullif(p ->> 'id', '')::bigint; d jsonb; n_koor int; i int := 0; v_unit text; n_dosen int;
begin
  if not pengatur_kelas() then raise exception 'Kelas disusun admin atau Kaprodi aktif.'; end if;
  if jsonb_typeof(coalesce(p -> 'dosen', 'null')) <> 'array' then
    raise exception 'Kelas % %: daftar dosen harus berupa daftar.', p ->> 'kode_mk', p ->> 'kelas'; end if;
  select unit_penyelenggara into v_unit from ref_mata_kuliah where kurikulum = p ->> 'kurikulum' and kode = p ->> 'kode_mk';
  n_dosen := jsonb_array_length(p -> 'dosen');
  if n_dosen = 0 and coalesce(v_unit, 'prodi') not in ('universitas', 'fakultas') then
    raise exception 'Kelas % %: pilih minimal satu dosen.', p ->> 'kode_mk', p ->> 'kelas'; end if;
  if n_dosen > 0 then
    select count(*) into n_koor from jsonb_array_elements(p -> 'dosen') x where x ->> 'peran' = 'koordinator';
    if n_koor <> 1 then raise exception 'Kelas % %: tetapkan tepat satu koordinator kelas.', p ->> 'kode_mk', p ->> 'kelas'; end if;
  end if;
  if v_id is null then
    insert into kelas_kuliah (tahun_akademik, semester, kurikulum, kode_mk, kelas, kapasitas, angkatan, catatan, oleh)
    values (p ->> 'tahun_akademik', p ->> 'semester', p ->> 'kurikulum', p ->> 'kode_mk', btrim(p ->> 'kelas'),
            nullif(p ->> 'kapasitas', '')::int, nullif(btrim(coalesce(p ->> 'angkatan', '')), ''),
            nullif(btrim(coalesce(p ->> 'catatan', '')), ''), auth.jwt() ->> 'email')
    on conflict (tahun_akademik, semester, kurikulum, kode_mk, kelas) do update
      set kapasitas = excluded.kapasitas, angkatan = excluded.angkatan, catatan = excluded.catatan, oleh = excluded.oleh, diperbarui = now()
    returning id into v_id;
  else
    update kelas_kuliah set kelas = btrim(p ->> 'kelas'), kapasitas = nullif(p ->> 'kapasitas', '')::int,
           angkatan = nullif(btrim(coalesce(p ->> 'angkatan', '')), ''), catatan = nullif(btrim(coalesce(p ->> 'catatan', '')), ''),
           oleh = auth.jwt() ->> 'email', diperbarui = now()
     where id = v_id;
    if not found then raise exception 'Kelas tidak ditemukan.'; end if;
  end if;
  delete from kelas_dosen where kelas_id = v_id;
  for d in select * from jsonb_array_elements(p -> 'dosen') loop
    if not exists (select 1 from dosen where id = (d ->> 'dosen_id')::uuid) then raise exception 'Dosen tidak dikenal.'; end if;
    insert into kelas_dosen (kelas_id, dosen_id, peran, pertemuan, urutan)
    values (v_id, (d ->> 'dosen_id')::uuid, coalesce(d ->> 'peran', 'anggota'), nullif(d ->> 'pertemuan', '')::int, i)
    on conflict (kelas_id, dosen_id) do nothing;
    i := i + 1;
  end loop;
  return v_id;
end $$;

CREATE FUNCTION public.kepala_lab_dari(p_lab bigint) RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  select exists (select 1 from koordinator k where k.dosen_id = me() and k.jabatan = 'kepala_lab' and k.laboratorium_id = p_lab
                   and k.mulai <= current_date and (k.selesai is null or k.selesai >= current_date))
$$;

CREATE FUNCTION public.kirim_masukan_mahasiswa(p_jenis text, p_isi text, p_nama text DEFAULT NULL::text, p_email text DEFAULT NULL::text, p_jebakan text DEFAULT NULL::text, p_kategori text DEFAULT NULL::text) RETURNS text
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $_$
declare
  v_isi   text := btrim(coalesce(p_isi, ''));
  v_nama  text := nullif(btrim(coalesce(p_nama, '')), '');
  v_email text := nullif(lower(btrim(coalesce(p_email, ''))), '');
  v_kat   text := nullif(btrim(coalesce(p_kategori, '')), '');
  v_kode  text;
begin
  -- Kolom jebakan tidak terlihat oleh manusia; bila terisi, pura-pura berhasil (kode palsu, tidak tersimpan).
  if coalesce(btrim(p_jebakan), '') <> '' then return public.masukan_kode(); end if;
  if p_jenis not in ('tanya', 'masukan', 'pengaduan') then raise exception 'Jenis kiriman tidak dikenal.'; end if;
  if v_kat is not null and v_kat not in ('perkuliahan', 'fasilitas', 'layanan', 'perilaku', 'lain') then
    raise exception 'Kategori tidak dikenal.';
  end if;
  if p_jenis = 'pengaduan' and v_kat is null then v_kat := 'lain'; end if;
  if p_jenis = 'tanya' then v_kat := null; end if;
  if length(v_isi) < 10 then raise exception 'Isi terlalu pendek (minimal 10 huruf).'; end if;
  if length(v_isi) > 3000 then raise exception 'Isi terlalu panjang (maksimal 3000 huruf).'; end if;
  if v_nama is not null and length(v_nama) > 120 then raise exception 'Nama terlalu panjang.'; end if;
  if v_email is not null and (length(v_email) > 200 or v_email !~ '^[^@\s]+@[^@\s]+\.[^@\s]+$') then
    raise exception 'Alamat email tidak sah.';
  end if;
  if exists (select 1 from masukan_mahasiswa m
              where m.isi = v_isi and m.dikirim > now() - interval '24 hours') then
    raise exception 'Kiriman yang sama sudah diterima.';
  end if;
  if (select count(*) from masukan_mahasiswa m where m.dikirim > now() - interval '1 hour') >= 60 then
    raise exception 'Terlalu banyak kiriman saat ini. Coba lagi satu jam lagi.';
  end if;
  insert into masukan_mahasiswa (jenis, isi, nama, email, kategori) values (p_jenis, v_isi, v_nama, v_email, v_kat)
    returning kode into v_kode;
  return v_kode;
end;
$_$;

CREATE FUNCTION public.km_tandai_sipil() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
begin
  new.sipil := exists (select 1 from mahasiswa m where m.nim = nim_baku(new.nim));
  return new;
end;
$$;

CREATE FUNCTION public.kohort_dari_data(p_dari integer DEFAULT 2019) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare v_hasil jsonb; v_luar int;
begin
  if not boleh_tabel('lkps_kohort_lulusan') then raise exception 'Kohort lulusan diisi admin.'; end if;
  if p_dari is null or p_dari < 2000 or p_dari > 2100 then raise exception 'Angkatan awal tidak sah.'; end if;

  create temporary table _kohort on commit drop as
  with l as (
    select m.angkatan as thm,
           case when substr(m.lulus_periode, 6, 2)::int >= 7
                then 2 * (substr(m.lulus_periode, 1, 4)::int - m.angkatan)
                else 2 * (substr(m.lulus_periode, 1, 4)::int - 1 - m.angkatan) + 1 end as sem
      from mahasiswa m
     where m.lulus_periode is not null and m.angkatan is not null and m.angkatan >= p_dari),
  p as (
    select thm,
           count(*) filter (where sem between 1 and 9)::int   as a,
           count(*) filter (where sem between 10 and 11)::int as b,
           count(*) filter (where sem between 12 and 13)::int as c,
           count(*) filter (where sem between 14 and 16)::int as d,
           count(*) filter (where sem < 1 or sem > 16)::int   as luar
      from l group by thm),
  mk as (
    select m.angkatan as thm, count(distinct s.nim)::int as n
      from mahasiswa_semester s join mahasiswa m on m.nim = s.nim
     where m.angkatan >= p_dari and s.ts = m.angkatan + 1 and s.semester = 'Ganjil'
     group by 1),
  th as (select thm from p union select thm from mk)
  select th.thm, mk.n as masuk, coalesce(p.a, 0) as a, coalesce(p.b, 0) as b, coalesce(p.c, 0) as c,
         coalesce(p.d, 0) as d, coalesce(p.luar, 0) as luar
    from th left join p on p.thm = th.thm left join mk on mk.thm = th.thm;

  insert into lkps_kohort_lulusan (tahun_masuk, jumlah_masuk, lulus_3_5_sd_4_5, lulus_4_5_sd_5_5, lulus_5_5_sd_6_5,
                                   lulus_6_5_sd_8, oleh)
  select k.thm, k.masuk, k.a, k.b, k.c, k.d,
         'otomatis: daftar yudisium' || case when k.masuk is not null then ' + SIAKAD semester pertama' else '' end
    from _kohort k
  on conflict (tahun_masuk) do update set
    jumlah_masuk     = coalesce(excluded.jumlah_masuk, lkps_kohort_lulusan.jumlah_masuk),
    lulus_3_5_sd_4_5 = excluded.lulus_3_5_sd_4_5, lulus_4_5_sd_5_5 = excluded.lulus_4_5_sd_5_5,
    lulus_5_5_sd_6_5 = excluded.lulus_5_5_sd_6_5, lulus_6_5_sd_8 = excluded.lulus_6_5_sd_8,
    oleh = excluded.oleh, diperbarui = now();

  select coalesce(sum(luar), 0) into v_luar from _kohort;
  select jsonb_build_object('dari', p_dari, 'angkatan', coalesce(jsonb_agg(jsonb_build_object(
           'tahun_masuk', k.thm, 'jumlah_masuk', coalesce(k.masuk, kl.jumlah_masuk),
           'masuk_dari_siakad', k.masuk is not null,
           'lulus', k.a + k.b + k.c + k.d, 'pita', jsonb_build_array(k.a, k.b, k.c, k.d)) order by k.thm), '[]'::jsonb),
         'di_luar_pita', v_luar)
    into v_hasil
    from _kohort k left join lkps_kohort_lulusan kl on kl.tahun_masuk = k.thm;
  return v_hasil;
end;
$$;

CREATE FUNCTION public.koordinator_aktif(p_jabatan text) RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  select exists (select 1 from koordinator k where k.dosen_id = me() and k.jabatan = p_jabatan
                   and k.mulai <= current_date and (k.selesai is null or k.selesai >= current_date))
$$;

CREATE FUNCTION public.koordinator_mk_saya(p_kurikulum text, p_kode text) RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  select public.me() is not null and exists (
    select 1 from public.ref_mata_kuliah m join public.dosen d on d.id = public.me()
     where m.kurikulum = p_kurikulum and m.kode = p_kode and m.koordinator_nidn is not null and d.nidn = m.koordinator_nidn)
$$;

CREATE FUNCTION public.kp_acuan_semester(p_data jsonb) RETURNS date
    LANGUAGE sql IMMUTABLE
    SET search_path TO 'public'
    AS $_$
  select case
    when coalesce(p_data ->> 'sks_ta', '') !~ '^\d{4}/\d{4}$' then null
    when p_data ->> 'sks_semester' = 'Ganjil' then make_date(left(p_data ->> 'sks_ta', 4)::int, 9, 1)
    when p_data ->> 'sks_semester' = 'Genap' then make_date(right(p_data ->> 'sks_ta', 4)::int, 3, 1)
  end
$_$;

CREATE FUNCTION public.kp_aspek(p_pihak text) RETURNS text[]
    LANGUAGE sql IMMUTABLE
    SET search_path TO 'public'
    AS $$
  select case p_pihak when 'instansi' then array['b2', 'c2', 'c3', 'd1', 'd5', 'f2']
                      when 'prodi'    then array['b2', 'c1', 'c2', 'd1', 'd5', 'f1'] end
$$;

CREATE FUNCTION public.kp_atur_bimbingan_minimal(p_n integer) RETURNS integer
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
begin
  if not boleh_pengajuan('kp') then raise exception 'Syarat bimbingan KP diatur koordinator KP atau admin.'; end if;
  if p_n is null or p_n < 0 or p_n > 50 then raise exception 'Minimal bimbingan 0 sampai 50.'; end if;
  insert into pengaturan (kunci, nilai, keterangan)
  values ('kp_bimbingan_minimal', p_n, 'Minimal bimbingan KP terkonfirmasi sebelum lapor selesai/daftar seminar KP (0 = tanpa syarat)')
  on conflict (kunci) do update set nilai = excluded.nilai;
  return p_n;
end;
$$;

CREATE FUNCTION public.kp_atur_kuota(p_ts integer, p_dosen uuid, p_kuota integer) RETURNS text
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
begin
  if not boleh_pengajuan('kp') then raise exception 'Kuota diatur koordinator KP atau admin.'; end if;
  if p_ts is null or p_ts < 2000 or p_ts > 2100 then raise exception 'TS tidak sah.'; end if;
  if p_kuota is not null and (p_kuota < 0 or p_kuota > 100) then raise exception 'Kuota 0 sampai 100.'; end if;
  delete from kp_kuota where ts = p_ts and dosen_id is not distinct from p_dosen;
  if p_kuota is not null then insert into kp_kuota (ts, dosen_id, kuota) values (p_ts, p_dosen, p_kuota); end if;
  return 'ok';
end;
$$;

CREATE FUNCTION public.kp_atur_semester_sks(p_id bigint, p_ta text, p_semester text, p_alasan text) RETURNS text
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $_$
declare
  p pengajuan_mahasiswa; v_oleh text; v_lama text; v_baru text;
  v_ta text := nullif(btrim(coalesce(p_ta, '')), '');
  v_alasan text := btrim(regexp_replace(coalesce(p_alasan, ''), '\s+', ' ', 'g'));
begin
  if not boleh_pengajuan('kp') then raise exception 'Semester SKS KP diatur koordinator KP atau admin.'; end if;
  select * into p from pengajuan_mahasiswa where id = p_id for update;
  if p.id is null or p.jenis <> 'kp' then raise exception 'Pengajuan KP tidak ditemukan.'; end if;
  if p.status in ('draf', 'ditolak', 'dibatalkan') then raise exception 'Pengajuan draf, ditolak, atau dibatalkan tidak bisa diubah.'; end if;
  if v_ta is not null then
    if v_ta !~ '^\d{4}/\d{4}$' or right(v_ta, 4)::int <> left(v_ta, 4)::int + 1 then
      raise exception 'Tahun akademik ditulis seperti 2026/2027.'; end if;
    if coalesce(p_semester, '') not in ('Ganjil', 'Genap') then raise exception 'Pilih semester Ganjil atau Genap.'; end if;
  end if;
  if length(v_alasan) < 5 or length(v_alasan) > 300 then raise exception 'Tulis alasan (5 sampai 300 huruf).'; end if;
  v_lama := coalesce(nullif(concat_ws(' ', p.data ->> 'sks_semester', p.data ->> 'sks_ta'), ''), 'mengikuti tanggal mulai');
  v_baru := case when v_ta is null then 'mengikuti tanggal mulai' else p_semester || ' ' || v_ta end;
  if v_lama = v_baru then return 'tetap'; end if;
  update pengajuan_mahasiswa set diperbarui = now(),
         data = case when v_ta is null then data - 'sks_ta' - 'sks_semester'
                     else data || jsonb_build_object('sks_ta', v_ta, 'sks_semester', p_semester) end
   where id = p.id;
  select nama into v_oleh from dosen where id = me();
  insert into pengajuan_riwayat (pengajuan_id, status, oleh, catatan, tahap)
  values (p.id, p.status, coalesce(v_oleh, 'prodi') || ' (koordinator KP/admin)',
          'Semester SKS KP: ' || v_lama || ' -> ' || v_baru || '. Alasan: ' || v_alasan, p.tahap);
  return 'diubah';
end;
$_$;

CREATE FUNCTION public.kp_bakukan_instansi(p_id bigint, p_baru text, p_semua boolean DEFAULT false) RETURNS integer
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare v_baru text := regexp_replace(btrim(coalesce(p_baru, '')), '\s+', ' ', 'g'); v_lama text; n int := 0; r record;
begin
  if not boleh_pengajuan('kp') then raise exception 'Membakukan nama instansi khusus koordinator KP atau admin prodi.'; end if;
  if length(v_baru) < 2 or length(v_baru) > 300 then raise exception 'Nama instansi 2-300 karakter.'; end if;
  select data ->> 'instansi' into v_lama from pengajuan_mahasiswa where id = p_id and jenis = 'kp';
  if not found then raise exception 'Pengajuan KP tidak ditemukan.'; end if;
  for r in select id, data from pengajuan_mahasiswa
            where jenis = 'kp' and status <> 'draf'
              and (id = p_id or (coalesce(p_semua, false) and nama_instansi_kunci(data ->> 'instansi') = nama_instansi_kunci(v_lama)))
              and (data ->> 'instansi') is distinct from v_baru loop
    update pengajuan_mahasiswa
       set data = jsonb_set(case when r.data ? 'instansi_asli' then r.data
                                 else r.data || jsonb_build_object('instansi_asli', coalesce(r.data ->> 'instansi', '')) end,
                            '{instansi}', to_jsonb(v_baru)),
           diperbarui = now()
     where id = r.id;
    n := n + 1;
  end loop;
  return n;
end;
$$;

CREATE FUNCTION public.kp_beban(p_ts integer) RETURNS TABLE(dosen_id uuid, nama text, kuota integer, kuota_sendiri boolean, beban integer)
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  select d.id, d.nama,
         coalesce(k.kuota, b.kuota), k.kuota is not null,
         (select count(*)::int from pengajuan_mahasiswa p
           where p.jenis = 'kp' and p.pembimbing_id = d.id and p.status not in ('draf', 'ditolak')
             and ts_dari(kp_tanggal_acuan(p)) = p_ts)
    from pembimbing_pilihan() d
    left join kp_kuota k on k.ts = p_ts and k.dosen_id = d.id
    left join kp_kuota b on b.ts = p_ts and b.dosen_id is null
   where me() is not null and d.dtps
   order by d.nama
$$;

CREATE FUNCTION public.kp_bimbingan_boleh(p_pengajuan bigint) RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  select boleh_pengajuan('kp')
      or exists (select 1 from pengajuan_mahasiswa o where o.id = p_pengajuan and o.jenis = 'kp' and o.pembimbing_id = me())
$$;

CREATE FUNCTION public.kp_bimbingan_konfirmasi(p_ids bigint[], p_setuju boolean, p_catatan text DEFAULT NULL::text) RETURNS integer
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare b kp_bimbingan; v_nama text; v_n int := 0; v_catatan text := nullif(btrim(coalesce(p_catatan, '')), ''); v_pb boolean;
begin
  select nama into v_nama from dosen where id = me();
  if v_nama is null then raise exception 'Masuk sebagai dosen terdaftar dulu.'; end if;
  if p_setuju is null then raise exception 'Pilih konfirmasi atau kembalikan.'; end if;
  if not p_setuju and length(coalesce(v_catatan, '')) < 3 then raise exception 'Tulis alasan mengembalikan (minimal 3 huruf).'; end if;
  if length(coalesce(v_catatan, '')) > 1000 then raise exception 'Catatan paling banyak 1000 huruf.'; end if;
  for b in select * from kp_bimbingan where id = any(coalesce(p_ids, '{}')) order by id for update loop
    v_pb := exists (select 1 from pengajuan_mahasiswa o where o.id = b.pengajuan_id and o.jenis = 'kp' and o.pembimbing_id = me());
    if not v_pb and not pengganti_pembimbing_boleh('koordinator_kp', b.diajukan) then
      raise exception 'Catatan bimbingan KP dikonfirmasi dosen pembimbingnya. Koordinator KP dapat menggantikan mulai % (7 hari menunggu).',
        to_char((b.diajukan + interval '7 days') at time zone 'Asia/Jakarta', 'DD-MM-YYYY HH24:MI'); end if;
    update kp_bimbingan set status = case when p_setuju then 'dikonfirmasi' else 'dikembalikan' end,
           catatan_pembimbing = v_catatan,
           konfirmasi_oleh = v_nama || case when v_pb then '' else ' (Koordinator KP, pengganti pembimbing)' end,
           konfirmasi_pada = now(), diperbarui = now()
     where id = b.id;
    v_n := v_n + 1;
  end loop;
  if v_n = 0 then raise exception 'Pilih catatan bimbingan dulu.'; end if;
  return v_n;
end;
$$;

CREATE FUNCTION public.kp_bimbingan_menunggu() RETURNS TABLE(pengajuan_id bigint, nim text, nama text, n integer, tertua timestamp with time zone)
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  select o.id, o.nim, o.nama, count(*)::int, min(b.diajukan)
    from kp_bimbingan b join pengajuan_mahasiswa o on o.id = b.pengajuan_id
   where b.status = 'menunggu' and not ta_bimbingan_sah(b.status, b.diajukan) and o.pembimbing_id = me()
   group by o.id, o.nim, o.nama order by 5
$$;

CREATE FUNCTION public.kp_dispensasi_putuskan(p_id bigint, p_setuju boolean, p_catatan text) RETURNS text
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare d kp_dispensasi; p pengajuan_mahasiswa; v_nama text; v_nip text; v_cat text := nullif(btrim(coalesce(p_catatan, '')), '');
begin
  if not koordinator_aktif('koordinator_kp') then
    raise exception 'Dispensasi KP disetujui Koordinator KP yang sedang menjabat (tidak bisa atas nama).'; end if;
  select * into d from kp_dispensasi where id = p_id for update;
  if d.id is null then raise exception 'Dispensasi tidak ditemukan.'; end if;
  if d.status <> 'menunggu' then raise exception 'Dispensasi ini tidak sedang menunggu persetujuan.'; end if;
  if p_setuju is null then raise exception 'Pilih setujui atau kembalikan.'; end if;
  if not p_setuju and length(coalesce(v_cat, '')) < 3 then raise exception 'Tulis alasan mengembalikan (minimal 3 huruf).'; end if;
  if length(coalesce(v_cat, '')) > 1000 then raise exception 'Catatan paling banyak 1000 huruf.'; end if;
  select * into p from pengajuan_mahasiswa where id = d.pengajuan_id;
  select coalesce(nullif(nama_gelar, ''), nama), nip into v_nama, v_nip from dosen where id = me();
  if p_setuju then
    update kp_dispensasi set status = 'disetujui', catatan = v_cat, diputuskan = now(), diperbarui = now(),
           kode_verifikasi = coalesce(kode_verifikasi, gen_random_uuid()),
           sah = jsonb_build_object('nama', v_nama, 'nip', v_nip, 'jabatan', 'Koordinator Kerja Praktik', 'waktu', now())
     where id = d.id;
  else
    update kp_dispensasi set status = 'dikembalikan', catatan = v_cat, diputuskan = now(), diperbarui = now() where id = d.id;
  end if;
  insert into pengajuan_riwayat (pengajuan_id, status, oleh, catatan, tahap)
  values (p.id, p.status, coalesce(v_nama, 'prodi') || ' (koordinator KP)', case when p_setuju then 'Dispensasi KP disetujui.'
    else 'Dispensasi KP dikembalikan: ' || v_cat end || case when p_setuju and v_cat is not null then ' ' || v_cat else '' end, p.tahap);
  return case when p_setuju then 'disetujui' else 'dikembalikan' end;
end;
$$;

CREATE FUNCTION public.kp_dispensasi_tembusan() RETURNS TABLE(id bigint, nama text, nim text, mulai date, selesai date, peran text, matkul text, kode_verifikasi uuid)
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  select x.id, o.nama, o.nim, x.mulai, x.selesai,
         case when o.pembimbing_id = me() then 'pembimbing' else 'pengampu' end,
         (select string_agg(e ->> 'nama_mk' || coalesce(' ' || (e ->> 'kelas'), ''), '; ')
            from jsonb_array_elements(x.matkul) e
           where o.pembimbing_id = me() or (e -> 'dosen_ids') ? me()::text),
         x.kode_verifikasi
    from kp_dispensasi x join pengajuan_mahasiswa o on o.id = x.pengajuan_id
   where x.status = 'disetujui' and x.selesai >= (now() at time zone 'Asia/Jakarta')::date
     and (o.pembimbing_id = me() or exists (select 1 from jsonb_array_elements(x.matkul) e where (e -> 'dosen_ids') ? me()::text))
   order by x.mulai
$$;

CREATE FUNCTION public.kp_final_putuskan(p_id bigint, p_setuju boolean, p_catatan text) RETURNS text
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare p pengajuan_mahasiswa := kp_seminar_cari(p_id); s kp_seminar; v_nama text;
        v_cat text := nullif(btrim(coalesce(p_catatan, '')), '');
begin
  select * into s from kp_seminar where pengajuan_id = p.id for update;
  if s.final_status is distinct from 'menunggu' then raise exception 'Belum ada laporan final yang menunggu diperiksa.'; end if;
  if p_setuju is null then raise exception 'Pilih setujui atau minta revisi.'; end if;
  if not p_setuju and length(coalesce(v_cat, '')) < 3 then raise exception 'Tulis bagian yang perlu direvisi.'; end if;
  if length(coalesce(v_cat, '')) > 1000 then raise exception 'Catatan paling banyak 1000 huruf.'; end if;
  select nama into v_nama from dosen where id = me();
  update kp_seminar set final_status = case when p_setuju then 'disetujui' else 'revisi' end, final_catatan = v_cat,
         diperbarui = now(), oleh = v_nama where pengajuan_id = p.id;
  insert into pengajuan_riwayat (pengajuan_id, status, oleh, catatan, tahap)
  values (p.id, p.status, coalesce(v_nama, 'prodi'), case when p_setuju then 'Laporan KP final disetujui.' else 'Laporan KP final perlu revisi: ' || v_cat end
    || case when p_setuju and v_cat is not null then ' ' || v_cat else '' end, p.tahap);
  return case when p_setuju then 'disetujui' else 'revisi' end;
end;
$$;

CREATE FUNCTION public.kp_geser_libur(p_tgl date) RETURNS date
    LANGUAGE sql IMMUTABLE
    SET search_path TO 'public'
    AS $$
  select case when p_tgl is null then null
              when extract(month from p_tgl) between 6 and 8 then make_date(extract(year from p_tgl)::int, 9, 1)
              when extract(month from p_tgl) in (1, 2) then make_date(extract(year from p_tgl)::int, 3, 1)
              else p_tgl end
$$;

CREATE FUNCTION public.kp_instansi_keputusan_rapikan() RETURNS trigger
    LANGUAGE plpgsql
    SET search_path TO 'public'
    AS $$
begin
  new.nama := regexp_replace(btrim(new.nama), '\s+', ' ', 'g');
  new.kunci := nama_instansi_kunci(new.nama);
  new.oleh := coalesce(nullif(auth.jwt() ->> 'email', ''), new.oleh);
  new.diperbarui := now();
  return new;
end;
$$;

CREATE FUNCTION public.kp_nilai_akhir(p_pengajuan bigint) RETURNS numeric
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare s kp_seminar; v_b numeric;
begin
  if not kp_bimbingan_boleh(p_pengajuan) then return null; end if;
  select * into s from kp_seminar where pengajuan_id = p_pengajuan;
  if s.pengajuan_id is null or not kp_nilai_lengkap(s.nilai_instansi, kp_aspek('instansi'))
     or not kp_nilai_lengkap(s.nilai_prodi, kp_aspek('prodi')) then return null; end if;
  select coalesce(nilai, 70) into v_b from pengaturan where kunci = 'kp_bobot_instansi';
  v_b := coalesce(v_b, 70);
  return round(v_b / 100 * kp_rerata(s.nilai_instansi) + (100 - v_b) / 100 * kp_rerata(s.nilai_prodi), 2);
end;
$$;

CREATE FUNCTION public.kp_nilai_lengkap(p_nilai jsonb, p_kunci text[]) RETURNS boolean
    LANGUAGE sql IMMUTABLE
    SET search_path TO 'public'
    AS $$
  select p_nilai is not null and jsonb_typeof(p_nilai) = 'object'
     and (select count(*) from jsonb_object_keys(p_nilai)) = cardinality(p_kunci)
     and not exists (select 1 from unnest(p_kunci) k
                      where case when jsonb_typeof(p_nilai -> k) is distinct from 'number' then true   -- tanpa cast bila bukan angka
                                 else (p_nilai ->> k)::numeric < 1 or (p_nilai ->> k)::numeric > 100
                                   or round((p_nilai ->> k)::numeric, 2) <> (p_nilai ->> k)::numeric end)
$$;

CREATE FUNCTION public.kp_pelaksanaan_mitra() RETURNS TABLE(kerjasama_id bigint, tahun integer, kp integer, magang integer)
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  select k.id, t.tahun,
         (count(*) filter (where coalesce(p.data ->> 'program', 'kp') <> 'magang'))::int,
         (count(*) filter (where p.data ->> 'program' = 'magang'))::int
    from lkps_kerjasama k
    join pengajuan_mahasiswa p on p.jenis = 'kp' and p.tahap = 'selesai' and p.status = 'disetujui'
                              and nama_instansi_kunci(p.data ->> 'instansi') = nama_instansi_kunci(k.mitra)
    cross join lateral (select coalesce(
        (regexp_match(coalesce(p.data_selesai ->> 'tanggal_mulai', ''), '^(\d{4})'))[1],
        (regexp_match(coalesce(p.data ->> 'rencana_mulai', ''), '^(\d{4})'))[1],
        to_char(p.dibuat, 'YYYY'))::int as tahun) t
   where me() is not null
   group by k.id, t.tahun
   order by k.id, t.tahun
$$;

CREATE FUNCTION public.kp_periksa_bimbingan() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare h jsonb;
begin
  if new.jenis = 'kp' and new.tahap = 'selesai' and new.status in ('pembimbing', 'admin')
     and (coalesce(old.tahap, 'pengajuan') <> 'selesai' or old.status = 'dikembalikan') then
    h := kp_syarat_bimbingan_hitung(new.id);
    if not (h ->> 'cukup')::boolean then
      raise exception 'Bimbingan KP terkonfirmasi baru % dari minimal %. Catat bimbingan Anda di bagian Catatan bimbingan KP dan minta dosen pembimbing mengonfirmasinya (catatan yang 14 hari tidak ditanggapi terkonfirmasi otomatis).',
        h ->> 'terhitung', h ->> 'minimal';
    end if;
  end if;
  return new;
end;
$$;

CREATE FUNCTION public.kp_periksa_seminar() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare s kp_seminar;
begin
  if new.jenis = 'kp' and new.tahap = 'selesai' and new.status = 'disetujui' and old.status is distinct from 'disetujui'
     and coalesce(new.data ->> 'susulan', '') <> 'selesai' then
    select * into s from kp_seminar where pengajuan_id = new.id;
    if coalesce(s.dikecualikan, false) then return new; end if;
    if s.pengajuan_id is null or s.tanggal is null then raise exception 'KP belum bisa disahkan: seminar KP belum dijadwalkan.'; end if;
    if not s.terlaksana then raise exception 'KP belum bisa disahkan: hasil seminar (berita acara) belum diisi.'; end if;
    if not kp_nilai_lengkap(s.nilai_prodi, kp_aspek('prodi')) then raise exception 'KP belum bisa disahkan: nilai pembimbing prodi belum lengkap.'; end if;
    if not kp_nilai_lengkap(s.nilai_instansi, kp_aspek('instansi')) then raise exception 'KP belum bisa disahkan: nilai pembimbing instansi belum diketik.'; end if;
    if s.final_status <> 'disetujui' then raise exception 'KP belum bisa disahkan: laporan KP final belum disetujui pembimbing.'; end if;
  end if;
  return new;
end;
$$;

CREATE FUNCTION public.kp_rekap_baris() RETURNS TABLE(id bigint, instansi text, program text, status text, tahap text, mulai text, dibuat timestamp with time zone, pembimbing_id uuid, jawaban text)
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  select p.id, p.data ->> 'instansi', coalesce(nullif(p.data ->> 'program', ''), 'kp'), p.status, p.tahap,
         coalesce(kp_acuan_semester(p.data)::text,
                  nullif(p.data_selesai ->> 'tanggal_mulai', ''), nullif(p.data ->> 'tanggal_mulai', ''), nullif(p.data ->> 'rencana_mulai', '')),
         p.dibuat, p.pembimbing_id, nullif(p.data ->> 'jawaban_instansi', '')
    from pengajuan_mahasiswa p
   where p.jenis = 'kp' and p.status <> 'draf' and me() is not null
   order by p.id
$$;

CREATE FUNCTION public.kp_rerata(p_nilai jsonb) RETURNS numeric
    LANGUAGE sql IMMUTABLE
    SET search_path TO 'public'
    AS $$
  select avg(v::numeric) from jsonb_each_text(p_nilai) as e(k, v)
$$;

CREATE FUNCTION public.kp_seminar_cari(p_id bigint) RETURNS public.pengajuan_mahasiswa
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare p pengajuan_mahasiswa;
begin
  select * into p from pengajuan_mahasiswa where id = p_id;
  if p.id is null or p.jenis <> 'kp' then raise exception 'Pengajuan KP tidak ditemukan.'; end if;
  if not kp_bimbingan_boleh(p.id) then raise exception 'Seminar KP diatur dosen pembimbingnya, koordinator KP, atau admin.'; end if;
  if p.tahap <> 'selesai' or p.status <> 'admin' then
    raise exception 'Seminar KP diatur setelah laporan selesai (daftar seminar) disetujui pembimbing dan sebelum KP disahkan.'; end if;
  if coalesce(p.data ->> 'susulan', '') = 'selesai' or exists (select 1 from kp_seminar s where s.pengajuan_id = p.id and s.dikecualikan) then
    raise exception 'KP ini tidak memakai seminar di situs (KP susulan atau lapor selesai sebelum seminar di situs).'; end if;
  return p;
end;
$$;

CREATE FUNCTION public.kp_seminar_hasil(p_id bigint, p_berita_acara text, p_nilai_prodi jsonb, p_nilai_instansi jsonb) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare p pengajuan_mahasiswa := kp_seminar_cari(p_id); s kp_seminar; v_nama text;
        v_ba text := nullif(btrim(coalesce(p_berita_acara, '')), '');
begin
  select * into s from kp_seminar where pengajuan_id = p.id for update;
  if s.pengajuan_id is null or s.tanggal is null then raise exception 'Jadwalkan seminar KP dulu.'; end if;
  if s.tanggal > (now() at time zone 'Asia/Jakarta')::date then raise exception 'Hasil seminar diisi pada atau setelah tanggal seminar.'; end if;
  if coalesce(v_ba, s.berita_acara) is null or length(coalesce(v_ba, s.berita_acara)) < 5 then
    raise exception 'Tulis berita acara seminar (catatan pelaksanaan dan perbaikan laporan).'; end if;
  if length(coalesce(v_ba, '')) > 3000 then raise exception 'Berita acara paling banyak 3000 huruf.'; end if;
  if p_nilai_prodi is not null and not kp_nilai_lengkap(p_nilai_prodi, kp_aspek('prodi')) then
    raise exception 'Nilai pembimbing prodi: isi keenam aspek (b-2, c-1, c-2, d-1, d-5, f-1) dengan angka 1–100.'; end if;
  if p_nilai_instansi is not null and not kp_nilai_lengkap(p_nilai_instansi, kp_aspek('instansi')) then
    raise exception 'Nilai pembimbing instansi: isi keenam aspek (b-2, c-2, c-3, d-1, d-5, f-2) dengan angka 1–100 dari lembar instansi.'; end if;
  select nama into v_nama from dosen where id = me();
  update kp_seminar set terlaksana = true, berita_acara = coalesce(v_ba, berita_acara),
         nilai_prodi = coalesce(p_nilai_prodi, nilai_prodi), nilai_instansi = coalesce(p_nilai_instansi, nilai_instansi),
         diperbarui = now(), oleh = v_nama
   where pengajuan_id = p.id;
  if not s.terlaksana then
    insert into pengajuan_riwayat (pengajuan_id, status, oleh, catatan, tahap)
    values (p.id, p.status, coalesce(v_nama, 'prodi'), 'Seminar KP terlaksana. Berita acara: ' || coalesce(v_ba, s.berita_acara), p.tahap);
  end if;
  return jsonb_build_object('nilai_akhir', kp_nilai_akhir(p.id));
end;
$$;

CREATE FUNCTION public.kp_seminar_jadwal(p_id bigint, p_tanggal date, p_mulai time without time zone, p_selesai time without time zone, p_ruang text, p_tautan text) RETURNS text
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $_$
declare p pengajuan_mahasiswa := kp_seminar_cari(p_id); s kp_seminar; v_nama text;
        v_ruang text := nullif(btrim(coalesce(p_ruang, '')), ''); v_tautan text := nullif(btrim(coalesce(p_tautan, '')), '');
begin
  select * into s from kp_seminar where pengajuan_id = p.id for update;
  if s.terlaksana then raise exception 'Seminar sudah terlaksana; jadwal tidak bisa diubah.'; end if;
  if p_tanggal is null or p_mulai is null or p_selesai is null then raise exception 'Isi tanggal, jam mulai, dan jam selesai seminar.'; end if;
  if p_selesai <= p_mulai then raise exception 'Jam selesai harus setelah jam mulai.'; end if;
  if v_ruang is null and v_tautan is null then raise exception 'Isi ruang atau tautan daring seminar.'; end if;
  if length(coalesce(v_ruang, '')) > 200 then raise exception 'Ruang paling banyak 200 huruf.'; end if;
  if v_tautan is not null and v_tautan !~ '^https://\S+$' then raise exception 'Tautan daring harus diawali https://'; end if;
  select nama into v_nama from dosen where id = me();
  insert into kp_seminar (pengajuan_id, tanggal, jam_mulai, jam_selesai, ruang, tautan_daring, diperbarui, oleh)
  values (p.id, p_tanggal, p_mulai, p_selesai, v_ruang, v_tautan, now(), v_nama)
  on conflict (pengajuan_id) do update set tanggal = excluded.tanggal, jam_mulai = excluded.jam_mulai, jam_selesai = excluded.jam_selesai,
    ruang = excluded.ruang, tautan_daring = excluded.tautan_daring, diperbarui = now(), oleh = excluded.oleh;
  insert into pengajuan_riwayat (pengajuan_id, status, oleh, catatan, tahap)
  values (p.id, p.status, coalesce(v_nama, 'prodi'), 'Seminar KP dijadwalkan: ' || to_char(p_tanggal, 'DD-MM-YYYY') || ' '
    || to_char(p_mulai, 'HH24.MI') || '–' || to_char(p_selesai, 'HH24.MI') || coalesce(', ' || v_ruang, '') || case when v_tautan is not null then ' (daring)' else '' end, p.tahap);
  return 'dijadwalkan';
end;
$_$;

CREATE FUNCTION public.kp_syarat_bimbingan_hitung(p_pengajuan bigint) RETURNS jsonb
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare p pengajuan_mahasiswa; v_min int; v_n int;
begin
  select * into p from pengajuan_mahasiswa where id = p_pengajuan;
  select coalesce(nilai, 0)::int into v_min from pengaturan where kunci = 'kp_bimbingan_minimal';
  v_min := coalesce(v_min, 0);
  select count(*) into v_n from kp_bimbingan b where b.pengajuan_id = p_pengajuan and ta_bimbingan_sah(b.status, b.diajukan);
  return jsonb_build_object('minimal', v_min, 'terhitung', v_n,
    'diperiksa', p.id is not null and p.pembimbing_id is not null and coalesce(p.data ->> 'susulan', '') <> 'selesai',
    'cukup', v_n >= v_min or p.pembimbing_id is null or coalesce(p.data ->> 'susulan', '') = 'selesai');
end;
$$;

CREATE FUNCTION public.kp_tanggal_acuan(p public.pengajuan_mahasiswa) RETURNS date
    LANGUAGE sql STABLE
    SET search_path TO 'public'
    AS $_$
  select coalesce(
    kp_acuan_semester(p.data),
    kp_geser_libur(coalesce(   -- 225
      case when coalesce(p.data_selesai ->> 'tanggal_mulai', '') ~ '^\d{4}-\d{2}-\d{2}$' then (p.data_selesai ->> 'tanggal_mulai')::date end,
      case when coalesce(p.data ->> 'tanggal_mulai', '') ~ '^\d{4}-\d{2}-\d{2}$' then (p.data ->> 'tanggal_mulai')::date end,
      case when coalesce(p.data ->> 'rencana_mulai', '') ~ '^\d{4}-\d{2}-\d{2}$' then (p.data ->> 'rencana_mulai')::date end)),
    (p.dibuat at time zone 'Asia/Jakarta')::date)
$_$;

CREATE FUNCTION public.kp_tetapkan_pembimbing(p_id bigint, p_dosen uuid) RETURNS text
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare p pengajuan_mahasiswa; v_lama text; v_baru text; v_oleh text;
begin
  if not boleh_pengajuan('kp') then raise exception 'Pembimbing KP ditetapkan koordinator KP atau admin.'; end if;
  select * into p from pengajuan_mahasiswa where id = p_id for update;
  if p.id is null or p.jenis <> 'kp' then raise exception 'Pengajuan KP tidak ditemukan.'; end if;
  if p.status in ('draf', 'ditolak') or (p.tahap = 'selesai' and p.status = 'disetujui') then
    raise exception 'Pembimbing hanya bisa ditetapkan pada KP yang sedang diproses.'; end if;
  if not exists (select 1 from pembimbing_pilihan() x where x.id = p_dosen) then raise exception 'Pilih dosen dari daftar.'; end if;
  if p.pembimbing_id = p_dosen then return 'tetap'; end if;
  select nama into v_lama from dosen where id = p.pembimbing_id;
  select nama into v_baru from dosen where id = p_dosen;
  select nama into v_oleh from dosen where id = me();
  update pengajuan_mahasiswa set pembimbing_id = p_dosen, diperbarui = now() where id = p.id;
  insert into pengajuan_riwayat (pengajuan_id, status, oleh, catatan, tahap)
  values (p.id, p.status, coalesce(v_oleh, 'prodi') || ' (koordinator/admin)',
          'Dosen pembimbing ditetapkan: ' || v_baru || coalesce(' (sebelumnya ' || v_lama || ')', ''), p.tahap);
  return 'diganti';
end;
$$;

CREATE FUNCTION public.kp_tolak_boleh(p_pengajuan bigint) RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  select boleh_pengajuan('kp') or exists (select 1 from pengajuan_mahasiswa p where p.id = p_pengajuan and p.pembimbing_id = me())
$$;

CREATE FUNCTION public.kp_tolak_rekap() RETURNS TABLE(instansi text, n integer, terakhir timestamp with time zone)
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  select min(t.instansi), count(*)::int, max(t.dibuat)
    from kp_tolak_instansi t
   where me() is not null
   group by nama_instansi_kunci(t.instansi)
   order by count(*) desc, min(t.instansi)
$$;

CREATE FUNCTION public.kunjungan_publik_rekap(p_hari integer DEFAULT 90) RETURNS jsonb
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare v_dari date := (now() at time zone 'Asia/Jakarta')::date - greatest(1, least(coalesce(p_hari, 90), 400));
begin
  if not is_admin() then raise exception 'Rekap kunjungan hanya untuk admin.'; end if;
  return jsonb_build_object('dari', v_dari, 'mulai_catat', (select min(tanggal) from kunjungan_publik),
    'baris', (select coalesce(jsonb_agg(jsonb_build_object('t', tanggal, 'h', halaman, 'r', rujukan, 'p', peristiwa, 'n', n)
                                         order by tanggal, halaman), '[]'::jsonb)
                from kunjungan_publik where tanggal >= v_dari));
end $$;

CREATE FUNCTION public.lab_alat_pinjam_publik() RETURNS jsonb
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  select coalesce(jsonb_agg(jsonb_build_object('id', a.id, 'nama', a.nama, 'merek_tipe', a.merek_tipe, 'jumlah', a.jumlah,
           'laboratorium_id', a.laboratorium_id, 'laboratorium', l.nama,
           'terpakai_hari_ini', lab_alat_terpakai(a.id, (now() at time zone 'Asia/Jakarta')::date, (now() at time zone 'Asia/Jakarta')::date))
           order by l.nama, a.nama), '[]'::jsonb)
    from lab_alat a join laboratorium l on l.id = a.laboratorium_id
   where a.boleh_dipinjam and a.kondisi = 'baik' and a.jumlah > 0
$$;

CREATE FUNCTION public.lab_alat_terpakai(p_alat bigint, p_dari date, p_sampai date, p_kecuali bigint DEFAULT NULL::bigint) RETURNS integer
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  select coalesce(sum(p.jumlah), 0)::int from lab_pinjam p
   where p.alat_id = p_alat and p.status in ('disetujui', 'dipinjam') and p.id is distinct from p_kecuali
     and p.tanggal_pinjam <= p_sampai and coalesce(p.kembali_pada, p.rencana_kembali, p.tanggal_pinjam) >= p_dari
$$;

CREATE FUNCTION public.lab_baca_pribadi(p_lab bigint) RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  select public.lab_kelola(p_lab) or public.koordinator_aktif('gkm')
      or exists (select 1 from public.dosen d where d.id = public.me() and d.peran = 'pimpinan')
$$;

CREATE FUNCTION public.lab_dari_alat(p_alat bigint) RETURNS bigint
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  select laboratorium_id from public.lab_alat where id = p_alat
$$;

CREATE FUNCTION public.lab_kelola(p_lab bigint) RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  select public.is_admin() or public.koordinator_aktif('kaprodi') or public.kepala_lab_dari(p_lab)
$$;

CREATE FUNCTION public.lab_klien_rapikan() RETURNS trigger
    LANGUAGE plpgsql
    SET search_path TO 'public'
    AS $$
begin
  new.instansi := btrim(new.instansi);
  new.pekerjaan := btrim(new.pekerjaan);
  new.keterangan := nullif(btrim(new.keterangan), '');
  new.oleh := coalesce(auth.jwt() ->> 'email', new.oleh);
  new.diperbarui := now();
  return new;
end $$;

CREATE FUNCTION public.lab_layanan_kelola(p_lab bigint) RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  select public.is_admin() or public.kepala_lab_dari(p_lab)
$$;

CREATE FUNCTION public.lab_layanan_publik() RETURNS jsonb
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  select coalesce(jsonb_agg(jsonb_build_object('id', l.id, 'nama', l.nama, 'layanan',
           (select jsonb_agg(jsonb_build_object('id', s.id, 'nama', s.nama, 'satuan', s.satuan, 'tarif', s.tarif)
                             order by s.urutan, s.nama)
              from lab_layanan s where s.laboratorium_id = l.id and s.tampil))
         order by l.urutan, l.nama), '[]'::jsonb)
    from laboratorium l
   where l.tampil and exists (select 1 from lab_layanan s where s.laboratorium_id = l.id and s.tampil)
$$;

CREATE FUNCTION public.lab_layanan_rapikan() RETURNS trigger
    LANGUAGE plpgsql
    SET search_path TO 'public'
    AS $$
begin
  new.nama := btrim(new.nama);
  new.metode := nullif(btrim(new.metode), '');
  new.satuan := nullif(btrim(new.satuan), '');
  new.lama_kerja := nullif(btrim(new.lama_kerja), '');
  new.syarat_contoh := nullif(btrim(new.syarat_contoh), '');
  new.keterangan := nullif(btrim(new.keterangan), '');
  new.oleh := coalesce(auth.jwt() ->> 'email', new.oleh);
  new.diperbarui := now();
  return new;
end $$;

CREATE FUNCTION public.lab_perawatan_ke_alat() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
begin
  if new.jenis = 'kalibrasi' then
    update lab_alat set kalibrasi_terakhir = greatest(coalesce(kalibrasi_terakhir, new.tanggal), new.tanggal), diperbarui = now()
     where id = new.alat_id;
  end if;
  if new.kondisi_sesudah is not null then
    update lab_alat set kondisi = new.kondisi_sesudah, diperbarui = now() where id = new.alat_id;
  end if;
  return new;
end;
$$;

CREATE FUNCTION public.lab_permintaan_antrean(p_kunci text, p_menit integer DEFAULT 240) RETURNS jsonb
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
begin
  if not mhs_kunci_sah(p_kunci) then raise exception 'Kunci layanan salah.'; end if;
  return (select coalesce(jsonb_agg(q.x order by q.id), '[]'::jsonb) from (
    select p.id, jsonb_build_object('id', p.id, 'kode', p.kode, 'laboratorium', l.nama, 'layanan', p.layanan_nama,
             'nama', p.nama, 'instansi', p.instansi, 'email', p.email, 'telepon', p.telepon, 'jumlah_contoh', p.jumlah_contoh,
             'rincian', p.rincian, 'rencana_tanggal', p.rencana_tanggal, 'diajukan_pada', p.diajukan_pada,
             'penerima', coalesce(s.sisa, '[]'::jsonb),
             'dilihat', jsonb_array_length(c.calon) > 0 and s.sisa is null) as x
      from lab_permintaan p join laboratorium l on l.id = p.laboratorium_id
      cross join lateral (select coalesce(
               (select jsonb_agg(distinct lower(d.email)) from koordinator k join dosen d on d.id = k.dosen_id
                 where k.jabatan = 'kepala_lab' and k.laboratorium_id = p.laboratorium_id and d.aktif and d.email is not null
                   and k.mulai <= current_date and (k.selesai is null or k.selesai >= current_date)),
               (select jsonb_agg(distinct lower(d.email)) from dosen d where d.peran = 'admin' and d.aktif and d.email is not null),
               '[]'::jsonb) as calon) c
      cross join lateral (select jsonb_agg(e) as sisa from jsonb_array_elements_text(c.calon) e
               where not exists (select 1 from dosen d where lower(d.email) = e and d.terakhir_aktif >= p.diajukan_pada)) s
     where p.status = 'baru' and p.dikabari_pada is null and p.diajukan_pada > now() - interval '14 days'
       and p.diajukan_pada <= now() - make_interval(mins => greatest(coalesce(p_menit, 240), 0))
     order by p.id limit 50) q);
end $$;

CREATE FUNCTION public.lab_permintaan_rapikan() RETURNS trigger
    LANGUAGE plpgsql
    SET search_path TO 'public'
    AS $$
begin
  if tg_op = 'UPDATE' then
    new.kode := old.kode; new.diajukan_pada := old.diajukan_pada; new.laboratorium_id := old.laboratorium_id;
    new.layanan_nama := old.layanan_nama; new.nama := old.nama; new.instansi := old.instansi; new.email := old.email;
    new.telepon := old.telepon; new.jumlah_contoh := old.jumlah_contoh; new.rincian := old.rincian;
    new.rencana_tanggal := old.rencana_tanggal;
    if new.status is distinct from old.status then
      new.diubah_pada := now();
      new.selesai_pada := case when new.status = 'selesai' then now() end;
    end if;
    new.oleh := coalesce(auth.jwt() ->> 'email', new.oleh);
  end if;
  new.catatan := nullif(btrim(new.catatan), '');
  return new;
end $$;

CREATE FUNCTION public.lab_permintaan_tandai(p_kunci text, p_id bigint) RETURNS void
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
begin
  if not mhs_kunci_sah(p_kunci) then raise exception 'Kunci layanan salah.'; end if;
  update lab_permintaan set dikabari_pada = now() where id = p_id and dikabari_pada is null;
end $$;

CREATE FUNCTION public.lab_pinjam_status() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare v_stok int; v_pakai int;
begin
  if tg_op = 'UPDATE' then
    new.kode := old.kode; new.diajukan_pada := old.diajukan_pada;
    if old.status = 'diajukan' and new.status <> 'diajukan' then new.diputuskan_pada := now(); end if;
  end if;
  -- Pinjaman yang dicatat kepala lab sudah lengkap dengan tanggal kembali = selesai.
  if tg_op = 'INSERT' and new.status = 'dipinjam' and new.kembali_pada is not null then new.status := 'kembali'; end if;
  if new.status = 'kembali' and new.kembali_pada is null then new.kembali_pada := (now() at time zone 'Asia/Jakarta')::date; end if;
  -- Ketersediaan; baris bertanggal tidak sah dibiarkan ke pemeriksaan tabel (pesan tanggal lebih jelas).
  if new.status in ('disetujui', 'dipinjam') and (tg_op = 'INSERT' or old.status not in ('disetujui', 'dipinjam'))
     and (new.rencana_kembali is null or new.rencana_kembali >= new.tanggal_pinjam)
     and (new.kembali_pada is null or new.kembali_pada >= new.tanggal_pinjam) then
    select jumlah into v_stok from lab_alat where id = new.alat_id;
    v_pakai := lab_alat_terpakai(new.alat_id, new.tanggal_pinjam, coalesce(new.rencana_kembali, new.tanggal_pinjam), new.id);
    if v_pakai + new.jumlah > coalesce(v_stok, 0) then
      raise exception 'Jumlah tidak tersedia: % unit, terpakai % pada tanggal itu, diminta %.', coalesce(v_stok, 0), v_pakai, new.jumlah;
    end if;
  end if;
  return new;
end;
$$;

CREATE FUNCTION public.lab_rapikan() RETURNS trigger
    LANGUAGE plpgsql
    SET search_path TO 'public'
    AS $_$
begin
  new.oleh := coalesce(auth.jwt() ->> 'email', new.oleh);
  if tg_table_name in ('lab_alat', 'lab_induksi_k3', 'lab_pinjam') then new.diperbarui := now(); end if;
  if tg_table_name = 'lab_induksi_k3' then
    new.peserta_nim := (select coalesce(array_agg(distinct btrim(x) order by btrim(x)), '{}') from unnest(new.peserta_nim) x
                         where btrim(x) ~ '^[0-9]{6,15}$');
  end if;
  return new;
end;
$_$;

CREATE FUNCTION public.lab_sertifikat_rapikan() RETURNS trigger
    LANGUAGE plpgsql
    SET search_path TO 'public'
    AS $$
begin
  new.nama := btrim(new.nama);
  new.penerbit := nullif(btrim(new.penerbit), '');
  new.nomor := nullif(btrim(new.nomor), '');
  new.ruang_lingkup := nullif(btrim(new.ruang_lingkup), '');
  new.tautan := nullif(btrim(new.tautan), '');
  new.oleh := coalesce(auth.jwt() ->> 'email', new.oleh);
  new.diperbarui := now();
  return new;
end $$;

CREATE FUNCTION public.lacak_lamaran(p_kode text) RETURNS jsonb
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  select jsonb_build_object('judul', r.judul, 'status', l.status, 'dikirim', (l.dikirim at time zone 'Asia/Jakarta')::date,
           'diputuskan', (l.diputuskan at time zone 'Asia/Jakarta')::date)
    from asisten_lamaran l join asisten_rekrutmen r on r.id = l.rekrutmen_id
   where l.kode = upper(btrim(coalesce(p_kode, '')))
$$;

CREATE FUNCTION public.lacak_masukan(p_kode text) RETURNS jsonb
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  select jsonb_build_object('jenis', m.jenis, 'kategori', m.kategori, 'status', m.status,
           'dikirim', (m.dikirim at time zone 'Asia/Jakarta')::date, 'selesai_pada', (m.selesai_pada at time zone 'Asia/Jakarta')::date,
           'tindak_publik', m.tindak_publik)
    from masukan_mahasiswa m
   where m.kode = upper(btrim(coalesce(p_kode, ''))) and length(btrim(coalesce(p_kode, ''))) = 10;
$$;

CREATE FUNCTION public.lacak_permintaan_uji(p_kode text) RETURNS jsonb
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  select jsonb_build_object('laboratorium', l.nama, 'layanan', p.layanan_nama, 'status', p.status, 'catatan', p.catatan,
           'diajukan_pada', p.diajukan_pada, 'diubah_pada', p.diubah_pada)
    from lab_permintaan p join laboratorium l on l.id = p.laboratorium_id
   where p.kode = upper(btrim(coalesce(p_kode, '')))
$$;

CREATE FUNCTION public.lacak_pinjam(p_kode text) RETURNS jsonb
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  select jsonb_build_object('alat', a.nama, 'laboratorium', l.nama, 'jumlah', p.jumlah, 'status', p.status, 'tanggal_pinjam', p.tanggal_pinjam,
           'rencana_kembali', p.rencana_kembali, 'catatan', case when p.status = 'ditolak' then p.catatan end)
    from lab_pinjam p join lab_alat a on a.id = p.alat_id join laboratorium l on l.id = a.laboratorium_id
   where p.kode = upper(btrim(coalesce(p_kode, '')))
$$;

CREATE FUNCTION public.lamar_asisten(p_rekrutmen bigint, p_nim text, p_nama text, p_email text, p_ipk numeric, p_nilai_mk text, p_motivasi text, p_pengalaman text DEFAULT NULL::text, p_jebakan text DEFAULT NULL::text) RETURNS text
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $_$
declare r asisten_rekrutmen; v_nim text := btrim(coalesce(p_nim, '')); v_email text := lower(btrim(coalesce(p_email, '')));
  v_mot text := btrim(coalesce(p_motivasi, '')); v_kode text;
begin
  if coalesce(btrim(p_jebakan), '') <> '' then return public.masukan_kode(); end if;
  select * into r from asisten_rekrutmen where id = p_rekrutmen;
  if r.id is null or r.status <> 'buka' or (now() at time zone 'Asia/Jakarta')::date not between r.buka and r.tutup then
    raise exception 'Rekrutmen ini tidak sedang dibuka.'; end if;
  if v_nim !~ '^[0-9]{6,15}$' then raise exception 'NIM tidak sah.'; end if;
  if length(btrim(coalesce(p_nama, ''))) < 2 then raise exception 'Tulis nama lengkap.'; end if;
  if v_email !~ '^[^@\s]+@[^@\s]+\.[^@\s]+$' then raise exception 'Alamat email tidak sah.'; end if;
  if p_ipk is not null and (p_ipk < 0 or p_ipk > 4) then raise exception 'IPK 0,00–4,00.'; end if;
  if r.ipk_min is not null and (p_ipk is null or p_ipk < r.ipk_min) then
    raise exception 'IPK minimal untuk rekrutmen ini %.', to_char(r.ipk_min, 'FM0.00'); end if;
  if length(v_mot) < 20 then raise exception 'Tulis motivasi minimal 20 huruf.'; end if;
  if exists (select 1 from asisten_lamaran l where l.rekrutmen_id = r.id and l.nim = v_nim) then
    raise exception 'NIM ini sudah melamar rekrutmen ini.'; end if;
  if (select count(*) from asisten_lamaran l where l.dikirim > now() - interval '1 hour') >= 60 then
    raise exception 'Terlalu banyak lamaran saat ini. Coba lagi satu jam lagi.'; end if;
  insert into asisten_lamaran (rekrutmen_id, nim, nama, email, ipk, nilai_mk, motivasi, pengalaman, kode)
  values (r.id, v_nim, left(btrim(p_nama), 120), v_email, p_ipk, left(nullif(btrim(coalesce(p_nilai_mk, '')), ''), 20), left(v_mot, 2000),
          left(nullif(btrim(coalesce(p_pengalaman, '')), ''), 2000), public.masukan_kode())
  returning kode into v_kode;
  return v_kode;
end;
$_$;

CREATE FUNCTION public.laporan_bimbingan_semester(p_ta text, p_sm text) RETURNS jsonb
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare v jsonb;
begin
  if not (is_admin() or koordinator_aktif('kaprodi') or koordinator_aktif('gkm') or lihat_semua_hibah()) then
    raise exception 'Rekap bimbingan semester untuk admin, Kaprodi, GKM, atau pimpinan.'; end if;
  with jad as (
    select j.* from jadwal_ta j cross join lateral semester_tanggal(j.tanggal) s
     where s.ta = p_ta and s.sm = p_sm and j.status <> 'batal'),
  sah as (
    select r.pengajuan_id, r.tahap, min(r.waktu) as waktu from pengajuan_riwayat r where r.status = 'disetujui' group by 1, 2),
  sah_sm as (
    select x.*, p.jenis, p.pembimbing_id, p.data ->> 'tahap_ta' as tahap_ta
      from sah x join pengajuan_mahasiswa p on p.id = x.pengajuan_id
      cross join lateral semester_tanggal((x.waktu at time zone 'Asia/Jakarta')::date) s
     where s.ta = p_ta and s.sm = p_sm)
  select jsonb_build_object(
    'ta', p_ta, 'sm', p_sm,
    'ta_tahap', coalesce((select jsonb_object_agg(t.tahap, t.x) from (
        select tahap, jsonb_build_object('terjadwal', count(*) filter (where status = 'terjadwal'),
          'selesai', count(*) filter (where status = 'selesai'), 'ditunda', count(*) filter (where status = 'ditunda'),
          'lulus', count(*) filter (where hasil = 'lulus'), 'lulus_revisi', count(*) filter (where hasil = 'lulus_revisi'),
          'mengulang', count(*) filter (where hasil = 'mengulang')) as x
          from jad group by tahap) t), '{}'::jsonb),
    'ta_penetapan', (select count(*) from sah_sm where jenis = 'ta' and tahap_ta = 'penetapan_pembimbing'),
    'kp_disetujui', (select count(*) from sah_sm where jenis = 'kp' and tahap = 'pengajuan'),
    'kp_selesai', (select count(*) from sah_sm where jenis = 'kp' and tahap = 'selesai'),
    'dosen', coalesce((select jsonb_agg(z order by z.nama) from (
        select d.nama, coalesce(d.dtps, false) as dtps,
               (select count(*) from jad where d.nidn = any (jad.pembimbing))::int as bimbing,
               (select count(*) from jad where d.nidn = any (jad.penguji))::int as uji,
               (select count(*) from sah_sm where jenis = 'kp' and tahap = 'selesai' and pembimbing_id = d.id)::int as kp_selesai
          from dosen d where d.aktif and d.peran <> 'asesor') z
        where z.bimbing + z.uji + z.kp_selesai > 0), '[]'::jsonb))
  into v;
  return v;
end;
$$;

CREATE FUNCTION public.laporan_sahkan(p_id bigint) RETURNS uuid
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare v_kode uuid; v_ttd jsonb;
begin
  if not public.koordinator_aktif('kaprodi') then raise exception 'Hanya Kaprodi yang sedang menjabat yang mengesahkan laporan.'; end if;
  if not exists (select 1 from laporan_semester where id = p_id and status = 'diajukan') then
    raise exception 'Laporan tidak ditemukan atau sudah disahkan.'; end if;
  select jsonb_build_object('nama', coalesce(d.nama_gelar, d.nama), 'nip', d.nip, 'sebutan', k.sebutan) into v_ttd
    from koordinator k join dosen d on d.id = k.dosen_id
   where k.dosen_id = me() and k.jabatan = 'kaprodi' and k.mulai <= current_date and (k.selesai is null or k.selesai >= current_date)
   order by k.mulai desc limit 1;
  v_kode := gen_random_uuid();
  update laporan_semester set status = 'disahkan', sah = jsonb_build_object('penandatangan', v_ttd), sah_oleh = me(), sah_pada = now(),
    kode_verifikasi = v_kode where id = p_id;
  return v_kode;
end;
$$;

CREATE FUNCTION public.laporan_simpan(p_ta text, p_sm text, p_isi jsonb) RETURNS bigint
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare v_id bigint;
begin
  if not (public.is_admin() or public.koordinator_aktif('kaprodi')) then
    raise exception 'Hanya admin atau Kaprodi yang menyimpan laporan akhir semester.'; end if;
  if p_isi is null or jsonb_typeof(p_isi) <> 'object' then raise exception 'Isi laporan kosong.'; end if;
  insert into laporan_semester (tahun_akademik, semester, isi, status, diajukan_oleh, diajukan_pada)
  values (p_ta, p_sm, p_isi, 'diajukan', auth.jwt() ->> 'email', now())
  on conflict (tahun_akademik, semester) do update set isi = excluded.isi, status = 'diajukan', diajukan_oleh = excluded.diajukan_oleh,
    diajukan_pada = now(), sah = null, sah_oleh = null, sah_pada = null, kode_verifikasi = null
  returning id into v_id;
  return v_id;
end;
$$;

CREATE FUNCTION public.laporan_verifikasi(p_kode uuid) RETURNS jsonb
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  select coalesce((
    select jsonb_build_object('ditemukan', true, 'tahun_akademik', l.tahun_akademik, 'semester', l.semester,
      'penandatangan', jsonb_build_object('nama', l.sah -> 'penandatangan' ->> 'nama', 'sebutan', l.sah -> 'penandatangan' ->> 'sebutan', 'waktu', l.sah_pada),
      'sidik', md5(l.isi::text))
      from laporan_semester l where l.kode_verifikasi = p_kode and l.status = 'disahkan'), jsonb_build_object('ditemukan', false))
$$;

CREATE FUNCTION public.layanan_akademik_jaga() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare v_nama text; v_nip text;
begin
  if new.jenis not in ('cuti', 'undur_diri') or new.status is not distinct from old.status then return new; end if;
  select coalesce(nullif(nama_gelar, ''), nama), nip into v_nama, v_nip from dosen where id = me();
  -- Dosen wali menyetujui cuti (pembimbing -> admin): hanya dosen wali itu.
  if new.jenis = 'cuti' and old.status = 'pembimbing' and new.status = 'admin' then
    if me() is null or me() is distinct from old.pembimbing_id then
      raise exception 'Cuti akademik disetujui dosen wali mahasiswa sendiri (tidak bisa atas nama).'; end if;
    new.data := new.data || jsonb_build_object('sah_wali', jsonb_build_object('nama', v_nama, 'nip', v_nip, 'waktu', now()));
  end if;
  -- Kaprodi aktif menyetujui (admin -> disetujui).
  if new.status = 'disetujui' then
    if not koordinator_aktif('kaprodi') then
      raise exception '% disetujui Kaprodi yang sedang menjabat (tidak bisa atas nama).',
        case new.jenis when 'cuti' then 'Cuti akademik' else 'Pengunduran diri' end; end if;
    if new.jenis = 'cuti' and coalesce(new.data ->> 'sah_wali', '') = '' then
      raise exception 'Cuti akademik disetujui dosen wali dulu.'; end if;
    new.data := new.data || jsonb_build_object('sah_kaprodi', jsonb_build_object('nama', v_nama, 'nip', v_nip, 'waktu', now()),
                                               'kode_verifikasi', coalesce(new.data ->> 'kode_verifikasi', gen_random_uuid()::text));
  end if;
  return new;
end;
$$;

CREATE FUNCTION public.layanan_akademik_stempel() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare v_ada boolean;
begin
  if new.jenis not in ('cuti', 'undur_diri') then return new; end if;
  v_ada := exists (select 1 from pengajuan_berkas b where b.pengajuan_id = new.id and b.jenis = 'formulir_ttd');
  -- Selama formulir yang sudah dibubuhi QR masih ada, tanda QR dan kode QR-nya tidak hilang oleh penyimpanan isian
  -- (mhs_ubah merapikan data): QR yang sudah tercetak di PDF tetap menunjuk kode yang sama.
  if v_ada then
    new.data := coalesce(new.data, '{}'::jsonb) || jsonb_strip_nulls(jsonb_build_object(
      'stempel_wali', case when new.data ? 'stempel_wali' then null else old.data -> 'stempel_wali' end,
      'stempel_kaprodi', case when new.data ? 'stempel_kaprodi' then null else old.data -> 'stempel_kaprodi' end,
      'kode_verifikasi', case when new.data ? 'kode_verifikasi' then null else old.data -> 'kode_verifikasi' end));
  end if;
  -- Dikirim: formulir bertanda tangan wajib.
  if old.status in ('draf', 'dikembalikan') and new.status in ('pembimbing', 'admin') and not v_ada then
    raise exception 'Unggah formulir bertanda tangan dulu: unduh formulir, cetak, tanda tangani di atas materai bersama orang tua/wali, pindai, lalu unggah sebagai PDF.';
  end if;
  -- Isian tercetak di formulir: tidak diubah selama formulir itu ada.
  if v_ada and new.status = old.status and old.status in ('draf', 'dikembalikan')
     and (new.nama is distinct from old.nama
          or (new.data - formulir_kunci_sistem()) is distinct from (old.data - formulir_kunci_sistem())) then
    raise exception 'Isian sudah tercetak di formulir bertanda tangan yang Anda unggah. Buang formulir itu dulu, ubah isian, lalu unduh, cetak, dan unggah ulang.';
  end if;
  -- Menyetujui: QR penyetuju sudah dibubuhkan pada formulir.
  if v_ada and new.status is distinct from old.status then
    if new.jenis = 'cuti' and old.status = 'pembimbing' and new.status = 'admin' and not (new.data ? 'stempel_wali') then
      raise exception 'Bubuhkan QR Anda pada formulir bertanda tangan dulu (tombol Tanda tangani formulir dan setujui).'; end if;
    if new.status = 'disetujui' and not (new.data ? 'stempel_kaprodi') then
      raise exception 'Bubuhkan QR Kaprodi pada formulir bertanda tangan dulu (tombol Tanda tangani formulir dan setujui).'; end if;
  end if;
  return new;
end $$;

CREATE FUNCTION public.lihat_semua_hibah() RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  select exists (select 1 from public.dosen d
    where lower(d.email) = public.email_saya()
      and d.aktif and d.peran in ('admin', 'pimpinan'))
$$;

CREATE FUNCTION public.lowongan_kelola() RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  select public.is_admin() or public.koordinator_aktif('kaprodi') or public.koordinator_aktif('pembina_kemahasiswaan')
$$;

CREATE FUNCTION public.lowongan_publik() RETURNS jsonb
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  select coalesce(jsonb_agg(jsonb_build_object('id', l.id, 'judul', l.judul, 'organisasi', l.organisasi, 'jenis', l.jenis, 'bidang', l.bidang,
           'lokasi', l.lokasi, 'deskripsi', l.deskripsi, 'syarat', l.syarat, 'cara_melamar', l.cara_melamar, 'tautan', l.tautan,
           'kontak_email', l.kontak_email, 'batas', l.batas, 'sumber', l.sumber, 'tayang', (l.tayang_pada at time zone 'Asia/Jakarta')::date)
           order by l.batas nulls last, l.tayang_pada desc), '[]'::jsonb)
    from lowongan l where l.status = 'tayang' and (l.batas is null or l.batas >= (now() at time zone 'Asia/Jakarta')::date)
$$;

CREATE FUNCTION public.lowongan_rapikan() RETURNS trigger
    LANGUAGE plpgsql
    SET search_path TO 'public'
    AS $$
begin
  new.oleh := coalesce(auth.jwt() ->> 'email', new.oleh);
  new.diperbarui := now();
  new.kontak_email := nullif(lower(btrim(coalesce(new.kontak_email, ''))), '');
  new.tautan := nullif(btrim(coalesce(new.tautan, '')), '');
  if new.status = 'tayang' and (tg_op = 'INSERT' or old.status <> 'tayang') then new.tayang_pada := now(); end if;
  if tg_op = 'UPDATE' then new.diusulkan := old.diusulkan; new.pengusul_nama := old.pengusul_nama; new.pengusul_email := old.pengusul_email; end if;
  return new;
end;
$$;

CREATE FUNCTION public.mahasiswa_segarkan_karya() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
begin
  if tg_op <> 'INSERT' and (tg_op = 'DELETE' or old.nim is distinct from new.nim) then
    update karya_mahasiswa set sipil = false where nim_baku(nim) = old.nim and sipil;
  end if;
  if tg_op <> 'DELETE' then
    update karya_mahasiswa set sipil = true where nim_baku(nim) = new.nim and not sipil;
  end if;
  return null;
end;
$$;

CREATE FUNCTION public.masa_kuliah_tanggal(p_t date, p_ta text, p_sm text) RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  select not exists (select 1 from hari_libur h where h.tanggal = p_t)
     and case when exists (select 1 from kalender_akademik k where k.kategori = 'perkuliahan'
                            and lower(regexp_replace(btrim(k.semester), '\s+', ' ', 'g')) = lower(p_sm || ' ' || p_ta))
              then exists (select 1 from kalender_akademik k where k.kategori = 'perkuliahan'
                            and lower(regexp_replace(btrim(k.semester), '\s+', ' ', 'g')) = lower(p_sm || ' ' || p_ta)
                            and p_t between k.mulai and coalesce(k.selesai, k.mulai))
              else true end
$$;

CREATE FUNCTION public.masukan_kode() RETURNS text
    LANGUAGE plpgsql
    SET search_path TO 'public'
    AS $$
declare a text := 'ABCDEFGHJKMNPQRSTUVWXYZ23456789'; b bytea := extensions.gen_random_bytes(10); k text := '';
begin
  for i in 0..9 loop k := k || substr(a, 1 + (get_byte(b, i) % length(a)), 1); end loop;
  return k;
end;
$$;

CREATE FUNCTION public.masukan_mahasiswa_rapikan() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
begin
  if new.kode is null then new.kode := public.masukan_kode(); end if;
  if tg_op = 'UPDATE' and new.kode is distinct from old.kode then new.kode := old.kode; end if;   -- kode tidak berubah
  if new.status = 'selesai' and (tg_op = 'INSERT' or old.status <> 'selesai') then new.selesai_pada := now();
  elsif new.status <> 'selesai' then new.selesai_pada := null; end if;
  new.tindak_publik := nullif(btrim(coalesce(new.tindak_publik, '')), '');
  return new;
end;
$$;

CREATE FUNCTION public.masukkan_pustaka(p_url text, p_jenis text, p_tahun integer, p_judul text, p_sha256 text, p_nama text) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $_$
declare
  d bigint; ada boolean := false; u text;
begin
  if not public.is_admin() then raise exception 'Hanya admin.'; end if;
  p_judul := coalesce(trim(p_judul), '');
  if p_sha256 is not null and p_sha256 !~ '^[0-9a-f]{64}$' then p_sha256 := null; end if;

  if p_sha256 is not null then
    select id into d from public.dokumen where sha256 = p_sha256 order by id limit 1;
    ada := d is not null;
  end if;
  if d is null then
    select id, url into d, u from public.dokumen where jenis = p_jenis and tahun = p_tahun and judul = p_judul;
    if d is not null and u <> p_url then
      raise exception 'Pustaka sudah punya dokumen % % "%" dengan berkas lain; ganti judulnya.', p_jenis, p_tahun, p_judul;
    end if;
  end if;
  if d is null then
    insert into public.dokumen (jenis, tahun, judul, url, nama_berkas, sha256, diunggah_oleh)
    values (p_jenis, p_tahun, p_judul, p_url, nullif(p_nama, ''), p_sha256,
            (select email from public.dosen where id = public.me()))
    returning id into d;
  end if;

  delete from public.lkps_bukti a where a.url = p_url and exists (
    select 1 from public.lkps_bukti b where b.dokumen_id = d and b.tabel = a.tabel and b.baris_id = a.baris_id);
  update public.lkps_bukti set dokumen_id = d, url = null, sha256 = null where url = p_url;
  delete from public.butir_bukti a where a.url = p_url and exists (
    select 1 from public.butir_bukti b where b.dokumen_id = d and b.butir = a.butir);
  update public.butir_bukti set dokumen_id = d, url = null, sha256 = null where url = p_url;
  return jsonb_build_object('dokumen_id', d, 'sudah_ada', ada);
end $_$;

CREATE FUNCTION public.me() RETURNS uuid
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  select d.id from public.dosen d
  where lower(d.email) = public.email_saya() and d.aktif limit 1
$$;

CREATE FUNCTION public.mengajar_kelas(p_ta text, p_sm text, p_kode text, p_kelas text) RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  select public.me() is not null and exists (
    select 1 from public.kelas_kuliah k join public.kelas_dosen kd on kd.kelas_id = k.id and kd.dosen_id = public.me()
     where k.tahun_akademik = p_ta and k.semester = p_sm and upper(k.kode_mk) = upper(p_kode)
       and (p_kelas is null or k.kelas = p_kelas))
$$;

CREATE FUNCTION public.mengajar_mk(p_kurikulum text, p_kode text) RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  select public.me() is not null and exists (
    select 1 from public.kelas_kuliah k join public.kelas_dosen kd on kd.kelas_id = k.id and kd.dosen_id = public.me()
     where k.kurikulum = p_kurikulum and k.kode_mk = p_kode
       and public.semester_urut(k.tahun_akademik, k.semester) >= public.semester_kini_urut())
$$;

CREATE FUNCTION public.mhs_ajakan_antrean(p_kunci text) RETURNS jsonb
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
begin
  if not mhs_kunci_sah(p_kunci) then raise exception 'Kunci layanan salah.'; end if;
  return (select coalesce(jsonb_agg(z), '[]'::jsonb) from (
    -- Draf / dikembalikan
    select jsonb_build_object('id', o.id, 'ajakan', k.ajakan, 'acuan', a.aktif, 'jenis', o.jenis, 'nim', o.nim, 'nama', o.nama,
             'email', o.email, 'judul', mhs_judul(o.jenis, o.data), 'status', o.status,
             'tahap_ta', o.data ->> 'tahap_ta', 'hari', extract(day from now() - a.aktif)::int,
             'catatan', case when o.status = 'dikembalikan' then (select r.catatan from pengajuan_riwayat r
                               where r.pengajuan_id = o.id and r.status = 'dikembalikan' order by r.waktu desc limit 1) end) as z
      from pengajuan_mahasiswa o
      cross join lateral (select greatest(o.dibuat,
                (select max(r.waktu) from pengajuan_riwayat r where r.pengajuan_id = o.id),
                (select max(b.dibuat) from pengajuan_berkas b where b.pengajuan_id = o.id)) as aktif) a
      cross join lateral (select case
                when not exists (select 1 from mhs_ajakan_terkirim t where t.pengajuan_id = o.id and t.jenis = 'draf1' and t.acuan = a.aktif)
                  then case when a.aktif <= now() - interval '7 days' then 'draf1' end
                when not exists (select 1 from mhs_ajakan_terkirim t where t.pengajuan_id = o.id and t.jenis = 'draf2' and t.acuan = a.aktif)
                     and exists (select 1 from mhs_ajakan_terkirim t where t.pengajuan_id = o.id and t.jenis = 'draf1' and t.acuan = a.aktif
                                   and t.dikirim <= now() - interval '7 days')
                  then 'draf2' end as ajakan) k
     where k.ajakan is not null
       and (o.status = 'dikembalikan' or (o.status = 'draf' and coalesce(o.tahap, 'pengajuan') = 'pengajuan'))
    union all
    -- Ajakan menilai layanan (194)
    select jsonb_build_object('id', o.id, 'ajakan', 'nilai', 'acuan', f.waktu, 'jenis', o.jenis, 'nim', o.nim, 'nama', o.nama,
             'email', o.email, 'judul', mhs_judul(o.jenis, o.data), 'status', o.status, 'tahap_ta', o.data ->> 'tahap_ta',
             'hari', extract(day from now() - f.waktu)::int, 'catatan', null)
      from pengajuan_mahasiswa o
      cross join lateral (select max(r.waktu) as waktu from pengajuan_riwayat r
                           where r.pengajuan_id = o.id and r.status = o.status) f
     where o.status in ('disetujui', 'ditolak')
       and f.waktu between now() - interval '30 days' and now() - interval '1 day'
       and not exists (select 1 from layanan_nilai n where n.pengajuan_id = o.id)
       and not exists (select 1 from mhs_ajakan_terkirim t where t.pengajuan_id = o.id and t.jenis = 'nilai' and t.acuan = f.waktu)
  ) q);
end;
$$;

CREATE FUNCTION public.mhs_ajakan_catat(p_kunci text, p_id bigint, p_jenis text, p_acuan timestamp with time zone) RETURNS text
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
begin
  if not mhs_kunci_sah(p_kunci) then raise exception 'Kunci layanan salah.'; end if;
  insert into mhs_ajakan_terkirim (pengajuan_id, jenis, acuan) values (p_id, p_jenis, p_acuan) on conflict do nothing;
  return 'ok';
end;
$$;

CREATE FUNCTION public.mhs_batal(p_token text, p_alasan text DEFAULT NULL::text) RETURNS text
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare p pengajuan_mahasiswa; v_alasan text := left(btrim(coalesce(p_alasan, '')), 300);
begin
  p := mhs_cari(p_token);
  if p.id is null then raise exception 'Tautan tidak berlaku.'; end if;
  if p.status = 'dibatalkan' then return 'dibatalkan'; end if;
  if coalesce(p.tahap, 'pengajuan') <> 'pengajuan' or p.status not in ('draf', 'dikembalikan') then
    raise exception 'Pengajuan yang sedang diperiksa atau sudah diputuskan tidak bisa dibatalkan sendiri. Minta pemeriksa mengembalikannya dulu, atau hubungi admin prodi.'; end if;
  update pengajuan_mahasiswa set status = 'dibatalkan', diperbarui = now() where id = p.id;
  insert into pengajuan_riwayat (pengajuan_id, status, oleh, catatan, tahap)
  values (p.id, 'dibatalkan', 'mahasiswa', 'Dibatalkan mahasiswa' || case when v_alasan <> '' then ': ' || v_alasan else '' end || '.', 'pengajuan');
  return 'dibatalkan';
end;
$$;

CREATE FUNCTION public.mhs_berkas(p_kunci text, p_token text, p_berkas bigint, p_buang boolean DEFAULT false) RETURNS text
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare p pengajuan_mahasiswa; b pengajuan_berkas;
begin
  if not mhs_kunci_sah(p_kunci) then raise exception 'Kunci layanan salah.'; end if;
  p := mhs_cari(p_token);
  if p.id is null then raise exception 'Tautan tidak berlaku.'; end if;
  select * into b from pengajuan_berkas where id = p_berkas and pengajuan_id = p.id;
  if b.id is null then raise exception 'Berkas tidak ditemukan.'; end if;
  if p_buang then
    if not mhs_boleh_berkas(p) or b.oleh <> 'mahasiswa' or (p.status = 'disetujui' and b.jenis = 'surat_permohonan') then
      raise exception 'Berkas ini tidak bisa dibuang.'; end if;
    if b.periksa = 'benar' then raise exception 'Berkas yang sudah diperiksa benar tidak bisa dibuang.'; end if;
    delete from pengajuan_berkas where id = b.id;
    if b.tautan then return ''; end if;
  elsif b.tautan then
    raise exception 'Berkas ini berupa tautan Google Drive; buka tautannya langsung.';
  end if;
  return b.url;
end;
$$;

CREATE FUNCTION public.mhs_berkas_dihapus(p_kunci text, p_id bigint) RETURNS text
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
begin
  if not mhs_kunci_sah(p_kunci) then raise exception 'Kunci layanan salah.'; end if;
  update pengajuan_berkas b set url = null, dihapus = now() where b.id = p_id and berkas_kedaluwarsa(b);
  return case when found then 'dihapus' else 'tidak' end;
end;
$$;

CREATE FUNCTION public.mhs_berkas_kedaluwarsa(p_kunci text) RETURNS TABLE(id bigint, url text, tautan boolean)
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
begin
  if not mhs_kunci_sah(p_kunci) then raise exception 'Kunci layanan salah.'; end if;
  return query select b.id, b.url, b.tautan from pengajuan_berkas b where berkas_kedaluwarsa(b) order by b.id limit 200;
end;
$$;

CREATE FUNCTION public.mhs_bimbingan(p_token text) RETURNS jsonb
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare p pengajuan_mahasiswa;
begin
  p := mhs_cari(p_token);
  if p.id is null then raise exception 'Tautan tidak berlaku. Minta tautan baru di halaman pengajuan.'; end if;
  if p.jenis <> 'ta' then raise exception 'Catatan bimbingan ada di pengajuan TA.'; end if;
  return jsonb_build_object(
    'hari_otomatis', 14,
    'pembimbing', (select coalesce(jsonb_agg(jsonb_build_object('id', x.id, 'nama', x.nama, 'ke', x.ke) order by x.ke), '[]'::jsonb)
                     from ta_pembimbing_nim(p.nim) x),
    'catatan', (select coalesce(jsonb_agg(jsonb_build_object('id', b.id, 'tanggal', b.tanggal, 'cara', b.cara, 'pembimbing_id', b.pembimbing_id,
                  'pembimbing', (select d.nama from dosen d where d.id = b.pembimbing_id), 'topik', b.topik, 'arahan', b.arahan,
                  'status', b.status, 'sah', ta_bimbingan_sah(b.status, b.diajukan), 'catatan_pembimbing', b.catatan_pembimbing,
                  'konfirmasi_oleh', b.konfirmasi_oleh, 'konfirmasi_pada', b.konfirmasi_pada, 'diajukan', b.diajukan,
                  'lampiran_nama', b.lampiran_nama, 'ada_lampiran', b.lampiran_url is not null, 'lampiran_dihapus', b.lampiran_dihapus)
                  order by b.tanggal desc, b.id desc), '[]'::jsonb)
                  from ta_bimbingan b where upper(btrim(b.nim)) = upper(btrim(p.nim))),
    'syarat', (select jsonb_agg(ta_syarat_bimbingan_hitung(p.nim, t.tahap) order by t.urut)
                 from (values ('seminar_proposal', 1), ('seminar_kemajuan', 2), ('sidang_akhir', 3)) t(tahap, urut)));
end;
$$;

CREATE FUNCTION public.mhs_bimbingan_hapus(p_token text, p_id bigint) RETURNS text
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare p pengajuan_mahasiswa; b ta_bimbingan;
begin
  p := mhs_cari(p_token);
  if p.id is null then raise exception 'Tautan tidak berlaku. Minta tautan baru di halaman pengajuan.'; end if;
  select * into b from ta_bimbingan x where x.id = p_id and upper(btrim(x.nim)) = upper(btrim(p.nim)) for update;
  if b.id is null then raise exception 'Catatan bimbingan tidak ditemukan.'; end if;
  if ta_bimbingan_sah(b.status, b.diajukan) then raise exception 'Catatan yang sudah terkonfirmasi tidak bisa dihapus.'; end if;
  delete from ta_bimbingan where id = b.id;
  return 'dihapus';
end;
$$;

CREATE FUNCTION public.mhs_bimbingan_lampiran(p_kunci text, p_token text, p_id bigint, p_nama text, p_url text) RETURNS text
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $_$
declare p pengajuan_mahasiswa; b ta_bimbingan;
begin
  if not mhs_kunci_sah(p_kunci) then raise exception 'Kunci layanan salah.'; end if;
  p := mhs_cari(p_token);
  if p.id is null then raise exception 'Tautan tidak berlaku. Minta tautan baru di halaman pengajuan.'; end if;
  select * into b from ta_bimbingan x where x.id = p_id and upper(btrim(x.nim)) = upper(btrim(p.nim)) for update;
  if b.id is null then raise exception 'Catatan bimbingan tidak ditemukan.'; end if;
  if ta_bimbingan_sah(b.status, b.diajukan) then raise exception 'Catatan yang sudah terkonfirmasi tidak bisa diberi lampiran.'; end if;
  if coalesce(p_url, '') !~ '^https://(drive|docs)\.google\.com/\S+$' then raise exception 'Tautan lampiran tidak sah.'; end if;
  update ta_bimbingan set lampiran_nama = left(btrim(coalesce(p_nama, 'lampiran')), 200), lampiran_url = p_url, lampiran_dihapus = null,
         diperbarui = now()
   where id = b.id;
  return b.lampiran_url;
end;
$_$;

CREATE FUNCTION public.mhs_bimbingan_lampiran_url(p_kunci text, p_token text, p_id bigint) RETURNS text
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare p pengajuan_mahasiswa; v_url text;
begin
  if not mhs_kunci_sah(p_kunci) then raise exception 'Kunci layanan salah.'; end if;
  p := mhs_cari(p_token);
  if p.id is null then raise exception 'Tautan tidak berlaku. Minta tautan baru di halaman pengajuan.'; end if;
  select x.lampiran_url into v_url from ta_bimbingan x where x.id = p_id and upper(btrim(x.nim)) = upper(btrim(p.nim));
  if v_url is null then raise exception 'Lampiran tidak ada (atau sudah dihapus 30 hari setelah lulus).'; end if;
  return v_url;
end;
$$;

CREATE FUNCTION public.mhs_bimbingan_simpan(p_token text, p_id bigint, p_tanggal date, p_cara text, p_pembimbing uuid, p_topik text, p_arahan text) RETURNS bigint
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare p pengajuan_mahasiswa; b ta_bimbingan; v_id bigint; v_topik text := btrim(coalesce(p_topik, '')); v_arahan text := btrim(coalesce(p_arahan, ''));
begin
  p := mhs_cari(p_token);
  if p.id is null then raise exception 'Tautan tidak berlaku. Minta tautan baru di halaman pengajuan.'; end if;
  if p.jenis <> 'ta' then raise exception 'Catatan bimbingan ada di pengajuan TA.'; end if;
  if not exists (select 1 from ta_pembimbing_nim(p.nim)) then
    raise exception 'Pembimbing TA Anda belum tercatat; ajukan pembimbing TA dulu.'; end if;
  if p_pembimbing is null or not exists (select 1 from ta_pembimbing_nim(p.nim) x where x.id = p_pembimbing) then
    raise exception 'Pilih pembimbing yang membimbing.'; end if;
  if p_tanggal is null or p_tanggal > (now() at time zone 'Asia/Jakarta')::date then
    raise exception 'Isi tanggal bimbingan (tidak boleh setelah hari ini).'; end if;
  if p_tanggal < date '2020-01-01' then raise exception 'Tanggal bimbingan terlalu lama.'; end if;
  if p_cara is null or p_cara not in ('tatap_muka', 'daring') then raise exception 'Pilih cara bimbingan: tatap muka atau daring.'; end if;
  if length(v_topik) not between 5 and 1000 then raise exception 'Tulis topik yang dibahas (5–1000 huruf).'; end if;
  if length(v_arahan) > 2000 then raise exception 'Arahan paling banyak 2000 huruf.'; end if;
  if p_id is null then
    if (select count(*) from ta_bimbingan x where upper(btrim(x.nim)) = upper(btrim(p.nim))) >= 300 then
      raise exception 'Paling banyak 300 catatan bimbingan per mahasiswa.'; end if;
    insert into ta_bimbingan (nim, nama, tanggal, cara, pembimbing_id, topik, arahan)
    values (upper(btrim(p.nim)), p.nama, p_tanggal, p_cara, p_pembimbing, v_topik, v_arahan) returning id into v_id;
    return v_id;
  end if;
  select * into b from ta_bimbingan x where x.id = p_id and upper(btrim(x.nim)) = upper(btrim(p.nim)) for update;
  if b.id is null then raise exception 'Catatan bimbingan tidak ditemukan.'; end if;
  if ta_bimbingan_sah(b.status, b.diajukan) then raise exception 'Catatan yang sudah terkonfirmasi tidak bisa diubah.'; end if;
  update ta_bimbingan set tanggal = p_tanggal, cara = p_cara, pembimbing_id = p_pembimbing, topik = v_topik, arahan = v_arahan,
         status = 'menunggu', diajukan = now(), diperbarui = now()
   where id = b.id;
  return b.id;
end;
$$;

CREATE FUNCTION public.mhs_boleh(p public.pengajuan_mahasiswa) RETURNS boolean
    LANGUAGE sql IMMUTABLE
    SET search_path TO 'public'
    AS $$
  select p.status in ('draf', 'dikembalikan') or (p.jenis = 'kp' and p.tahap = 'pengajuan' and p.status = 'disetujui')
$$;

CREATE FUNCTION public.mhs_boleh_berkas(p public.pengajuan_mahasiswa) RETURNS boolean
    LANGUAGE sql IMMUTABLE
    SET search_path TO 'public'
    AS $$
  select mhs_boleh(p) or (p.jenis = 'yudisium' and p.status = 'admin')
$$;

CREATE FUNCTION public.mhs_buat(p_kunci text, p_jenis text, p_nim text, p_nama text, p_email text, p_pembimbing uuid, p_data jsonb) RETURNS text
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare v_token text; v_id bigint;
begin
  if p_jenis not in ('cuti', 'undur_diri') then return mhs_buat_217(p_kunci, p_jenis, p_nim, p_nama, p_email, p_pembimbing, p_data); end if;
  if not mhs_kunci_sah(p_kunci) then raise exception 'Kunci layanan salah.'; end if;
  if (select count(*) from pengajuan_mahasiswa where nim = btrim(p_nim) and dibuat > now() - interval '24 hours') >= 5 then
    raise exception 'NIM ini sudah membuat 5 pengajuan dalam 24 jam. Gunakan tautan di email kampus Anda.'; end if;
  if exists (select 1 from pengajuan_mahasiswa where nim = btrim(p_nim) and jenis = p_jenis and status not in ('ditolak', 'dibatalkan', 'disetujui')) then
    raise exception 'NIM ini masih punya pengajuan % yang belum selesai. Buka tautannya dari email kampus; tautan hilang? Minta tautan baru.',
      case p_jenis when 'cuti' then 'cuti akademik' else 'pengunduran diri' end; end if;
  if (select count(*) from pengajuan_mahasiswa where dibuat > now() - interval '1 hour') >= 60 then
    raise exception 'Terlalu banyak pengajuan saat ini. Coba lagi satu jam lagi.'; end if;
  v_token := mhs_token_baru();
  insert into pengajuan_mahasiswa (jenis, nim, nama, email, pembimbing_id, data, token_hash)
  values (p_jenis, btrim(p_nim), btrim(p_nama), lower(btrim(p_email)), null, mhs_rapikan(p_jenis, p_data),
          encode(extensions.digest(v_token, 'sha256'), 'hex'))
  returning id into v_id;
  insert into pengajuan_riwayat (pengajuan_id, status, oleh) values (v_id, 'draf', 'mahasiswa');
  return v_token;
end;
$$;

CREATE FUNCTION public.mhs_buat_217(p_kunci text, p_jenis text, p_nim text, p_nama text, p_email text, p_pembimbing uuid, p_data jsonb) RETURNS text
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare v_token text := mhs_token_baru(); v_id bigint; tanpa boolean := p_jenis in ('surat', 'yudisium');
begin
  if not mhs_kunci_sah(p_kunci) then raise exception 'Kunci layanan salah.'; end if;
  if p_jenis not in ('kp', 'lomba', 'surat', 'ta', 'luaran', 'yudisium', 'kabar') then raise exception 'Jenis pengajuan tidak dikenal.'; end if;
  if not tanpa then perform mhs_pembimbing_cek(p_jenis, p_pembimbing, mhs_rapikan(p_jenis, p_data)); end if;   -- 217
  if (select count(*) from pengajuan_mahasiswa where nim = btrim(p_nim) and dibuat > now() - interval '24 hours') >= 5 then
    raise exception 'NIM ini sudah membuat 5 pengajuan dalam 24 jam. Gunakan tautan di email kampus Anda.'; end if;
  if p_jenis = 'kp' and exists (select 1 from pengajuan_mahasiswa where nim = btrim(p_nim) and jenis = 'kp'
       and status not in ('ditolak', 'dibatalkan') and not (tahap = 'selesai' and status = 'disetujui')) then
    raise exception 'NIM ini masih punya KP yang dalam proses; satu mahasiswa hanya satu KP aktif. Bila surat pengantar ditolak instansi, buka tautan pengajuan itu dan laporkan di "Jawaban instansi" (ditolak); sesudah itu pengajuan baru bisa dibuat. Tautan hilang? Minta tautan baru.'; end if;
  if p_jenis = 'yudisium' and exists (select 1 from pengajuan_mahasiswa where nim = btrim(p_nim) and jenis = 'yudisium' and status not in ('ditolak', 'dibatalkan')) then
    raise exception 'NIM ini sudah punya pengajuan berkas yudisium. Buka tautannya dari email kampus; tautan hilang? Minta tautan baru.'; end if;
  if (select count(*) from pengajuan_mahasiswa where dibuat > now() - interval '1 hour') >= 60 then
    raise exception 'Terlalu banyak pengajuan saat ini. Coba lagi satu jam lagi.'; end if;
  insert into pengajuan_mahasiswa (jenis, nim, nama, email, pembimbing_id, data, token_hash)
  values (p_jenis, btrim(p_nim), btrim(p_nama), lower(btrim(p_email)), case when tanpa then null else p_pembimbing end,
          case when p_pembimbing is null then mhs_rapikan(p_jenis, p_data) else mhs_rapikan(p_jenis, p_data) - 'pembimbing_lain' end,
          encode(extensions.digest(v_token, 'sha256'), 'hex'))
  returning id into v_id;
  insert into pengajuan_riwayat (pengajuan_id, status, oleh) values (v_id, 'draf', 'mahasiswa');
  return v_token;
end;
$$;

CREATE FUNCTION public.mhs_cabut_token_lain() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
begin
  delete from pengajuan_token_lain where pengajuan_id = new.id or asal_id = new.id;
  return new;
end;
$$;

CREATE FUNCTION public.mhs_cari(p_token text) RETURNS public.pengajuan_mahasiswa
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  with h as (select encode(extensions.digest(p_token, 'sha256'), 'hex') as h where length(coalesce(p_token, '')) >= 32)
  select x.* from (
    select p.* from pengajuan_mahasiswa p, h where p.token_hash = h.h
    union all
    select p.* from pengajuan_token_lain t join h on t.token_hash = h.h join pengajuan_mahasiswa p on p.id = t.pengajuan_id
     where t.dibuat > now() - interval '180 days'
  ) x limit 1
$$;

CREATE FUNCTION public.mhs_catat_berkas(p_kunci text, p_token text, p_jenis text, p_nama text, p_url text) RETURNS bigint
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
begin
  perform yud_cek_bukan_form(p_token, p_jenis);
  return mhs_catat_berkas_258(p_kunci, p_token, p_jenis, p_nama, p_url);
end;
$$;

CREATE FUNCTION public.mhs_catat_berkas_258(p_kunci text, p_token text, p_jenis text, p_nama text, p_url text) RETURNS bigint
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare p pengajuan_mahasiswa; v_id bigint; v_maks int;
begin
  if not mhs_kunci_sah(p_kunci) then raise exception 'Kunci layanan salah.'; end if;
  p := mhs_cari(p_token);
  if p.id is null then raise exception 'Tautan tidak berlaku.'; end if;
  if not mhs_boleh_berkas(p) then raise exception '%', yudisium_pesan_tutup(p); end if;
  if p_jenis in ('surat_pengantar', 'surat_jadi') then raise exception 'Surat dari prodi diunggah admin.'; end if;
  if p_jenis = 'nilai_lapangan' then
    raise exception 'Nilai pembimbing lapangan diunggah dosen pembimbing, koordinator KP, atau admin prodi.'; end if;
  if not mhs_jenis_berkas_sah(p, p_jenis) then raise exception 'Jenis berkas tidak dikenal untuk pengajuan ini.'; end if;
  if p.status = 'disetujui' and p_jenis = 'surat_permohonan' then raise exception 'Surat permohonan sudah diperiksa.'; end if;
  perform yudisium_cek_ganti(p, p_jenis);
  v_maks := case when p.jenis = 'yudisium' then 40 else 20 end;
  if (select count(*) from pengajuan_berkas b where b.pengajuan_id = p.id
        and not (p.jenis = 'yudisium' and p_jenis <> 'yud_bukti_tambahan' and b.jenis = p_jenis)) >= v_maks then
    raise exception 'Paling banyak % berkas per pengajuan.', v_maks; end if;
  insert into pengajuan_berkas (pengajuan_id, jenis, nama, url) values (p.id, p_jenis, left(coalesce(p_nama, ''), 200), p_url)
  returning id into v_id;
  update pengajuan_mahasiswa set diperbarui = now() where id = p.id;
  perform yudisium_sesudah_unggah(p, p_jenis, v_id);
  return v_id;
end;
$$;

CREATE FUNCTION public.mhs_cek(p_kunci text, p_token text) RETURNS jsonb
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare p pengajuan_mahasiswa;
begin
  if not mhs_kunci_sah(p_kunci) then raise exception 'Kunci layanan salah.'; end if;
  p := mhs_cari(p_token);
  if p.id is null then raise exception 'Tautan tidak berlaku. Minta tautan baru di halaman pengajuan.'; end if;
  return jsonb_build_object('id', p.id, 'jenis', p.jenis, 'nim', p.nim, 'nama', p.nama, 'status', p.status, 'tahap', p.tahap,
    'tahun', extract(year from p.dibuat)::int, 'boleh_ubah', mhs_boleh_berkas(p), 'pesan_tutup', yudisium_pesan_tutup(p),
    'berkas', (select count(*) from pengajuan_berkas b where b.pengajuan_id = p.id));
end;
$$;

CREATE FUNCTION public.mhs_dibuka(p_token text) RETURNS void
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare p pengajuan_mahasiswa;
begin
  p := mhs_cari(p_token);
  if p.id is not null then update pengajuan_mahasiswa set dibuka = now() where id = p.id; end if;
end $$;

CREATE FUNCTION public.mhs_dosen_wali(p_nim text) RETURNS uuid
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  select m.wali_id from mahasiswa_semester m
   where upper(btrim(m.nim)) = upper(btrim(coalesce(p_nim, ''))) and m.wali_id is not null
   order by m.ts desc, (m.semester = 'Genap') desc limit 1
$$;

CREATE FUNCTION public.mhs_email_alt_jejak() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
begin
  if tg_op = 'DELETE' then
    if old.email is not null then
      insert into mhs_email_alt_riwayat (nim, email, aksi, oleh)
      values (old.nim, old.email, 'dicabut', coalesce(nullif(auth.jwt() ->> 'email', ''), 'sistem'));
    end if;
    return old;
  end if;
  if new.email is distinct from (case when tg_op = 'UPDATE' then old.email end) then
    insert into mhs_email_alt_riwayat (nim, email, aksi, oleh)
    values (new.nim, coalesce(new.email, case when tg_op = 'UPDATE' then old.email end),
            case when new.email is null then 'dicabut' else 'aktif' end, new.oleh);
  end if;
  return new;
end;
$$;

CREATE FUNCTION public.mhs_email_alt_konfirmasi(p_kunci text, p_token text) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare r mhs_email_alt;
begin
  if not mhs_kunci_sah(p_kunci) then raise exception 'Kunci layanan salah.'; end if;
  select * into r from mhs_email_alt
   where calon_hash = encode(extensions.digest(btrim(coalesce(p_token, '')), 'sha256'), 'hex') for update;
  if r.nim is null or r.calon is null then raise exception 'Tautan konfirmasi tidak berlaku. Minta lagi di halaman pengajuan.'; end if;
  if r.calon_dikirim < now() - interval '2 days' then
    raise exception 'Tautan konfirmasi sudah kedaluwarsa (2 hari). Minta lagi di halaman pengajuan.'; end if;
  update mhs_email_alt set email = calon, calon = null, calon_hash = null, calon_dikirim = null,
         oleh = 'mahasiswa (konfirmasi email kampus)'
   where nim = r.nim;
  return jsonb_build_object('nim', r.nim, 'email', r.calon);
end;
$$;

CREATE FUNCTION public.mhs_email_alt_minta(p_kunci text, p_nim text, p_email text) RETURNS text
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $_$
declare v_nim text := btrim(coalesce(p_nim, '')); v_email text := lower(btrim(coalesce(p_email, ''))); t text; r mhs_email_alt;
begin
  if not mhs_kunci_sah(p_kunci) then raise exception 'Kunci layanan salah.'; end if;
  if v_nim !~ '^[0-9]{6,15}$' then raise exception 'NIM harus angka 6-15 digit.'; end if;
  if v_email !~ '^[^@\s]+@[^@\s]+\.[^@\s]+$' or length(v_email) > 120 then raise exception 'Alamat email alternatif tidak sah.'; end if;
  select * into r from mhs_email_alt where nim = v_nim;
  if r.calon_dikirim > now() - interval '10 minutes' then
    raise exception 'Tautan konfirmasi baru saja dikirim. Periksa email kampus Anda atau coba lagi 10 menit lagi.'; end if;
  if r.email = v_email then raise exception 'Email itu sudah menjadi email alternatif Anda.'; end if;
  t := mhs_token_baru();
  insert into mhs_email_alt (nim, calon, calon_hash, calon_dikirim, oleh)
  values (v_nim, v_email, encode(extensions.digest(t, 'sha256'), 'hex'), now(), 'mahasiswa')
  on conflict (nim) do update set calon = excluded.calon, calon_hash = excluded.calon_hash,
    calon_dikirim = excluded.calon_dikirim;
  insert into mhs_email_alt_riwayat (nim, email, aksi, oleh) values (v_nim, v_email, 'diminta', 'mahasiswa');
  return t;
end;
$_$;

CREATE FUNCTION public.mhs_email_alt_rapikan() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare v_oleh text := nullif(auth.jwt() ->> 'email', '');
begin
  new.email := nullif(lower(btrim(coalesce(new.email, ''))), '');
  new.calon := nullif(lower(btrim(coalesce(new.calon, ''))), '');
  if v_oleh is not null then
    new.oleh := v_oleh;
    if new.email is not null then new.calon := null; new.calon_hash := null; new.calon_dikirim := null; end if;
  end if;
  new.diperbarui := now();
  return new;
end;
$$;

CREATE FUNCTION public.mhs_email_alt_tujuan(p_kunci text, p_nim text) RETURNS text
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
begin
  if not mhs_kunci_sah(p_kunci) then raise exception 'Kunci layanan salah.'; end if;
  return (select email from mhs_email_alt where nim = btrim(coalesce(p_nim, '')));
end;
$$;

CREATE FUNCTION public.mhs_formulir_draf(p_token text) RETURNS jsonb
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare p pengajuan_mahasiswa; v_wali uuid; v_kap uuid;
begin
  p := mhs_cari(p_token);
  if p.id is null then raise exception 'Tautan tidak berlaku. Minta tautan baru di halaman pengajuan.'; end if;
  if p.jenis not in ('cuti', 'undur_diri') then raise exception 'Formulir cetak hanya untuk cuti akademik dan pengunduran diri.'; end if;
  v_wali := case when p.jenis = 'cuti' then coalesce(p.pembimbing_id, mhs_dosen_wali(p.nim)) end;
  v_kap := pejabat_aktif('kaprodi');
  return jsonb_build_object('jenis', p.jenis, 'nama', p.nama, 'nim', p.nim, 'diajukan', p.dibuat, 'status', p.status,
    'data', p.data - formulir_kunci_sistem(),
    'wali', (select coalesce(nullif(d.nama_gelar, ''), d.nama) from dosen d where d.id = v_wali),
    'wali_nip', (select d.nip from dosen d where d.id = v_wali),
    'kaprodi', (select coalesce(nullif(d.nama_gelar, ''), d.nama) from dosen d where d.id = v_kap),
    'kaprodi_nip', (select d.nip from dosen d where d.id = v_kap));
end $$;

CREATE FUNCTION public.mhs_jendela_selesai(p public.pengajuan_mahasiswa) RETURNS boolean
    LANGUAGE sql IMMUTABLE
    SET search_path TO 'public'
    AS $$
  select coalesce(p.jenis = 'kp' and ((p.tahap = 'pengajuan' and p.status = 'disetujui') or (p.tahap = 'selesai' and p.status = 'dikembalikan')
    or (p.tahap = 'pengajuan' and p.status in ('draf', 'dikembalikan') and coalesce(p.data ->> 'susulan', '') = 'selesai')), false)
$$;

CREATE FUNCTION public.mhs_jenis_berkas_sah(p public.pengajuan_mahasiswa, p_jenis text) RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  select case when p.jenis = 'yudisium' then exists (select 1 from yudisium_berkas y where y.kode = p_jenis and y.aktif)
              when p_jenis ~ '^ta_' then p.jenis = 'ta' and exists (select 1 from ta_berkas t where t.kode = p_jenis and t.aktif)
              else p_jenis !~ '^yud_' end
$$;

CREATE FUNCTION public.mhs_judul(p_jenis text, p_data jsonb) RETURNS text
    LANGUAGE sql IMMUTABLE
    SET search_path TO 'public'
    AS $$
  select case p_jenis
    when 'kp' then coalesce(nullif(p_data ->> 'instansi', ''), 'KP')
    when 'lomba' then coalesce(nullif(p_data ->> 'nama_kegiatan', ''), 'Lomba')
    when 'ta' then coalesce(nullif(p_data ->> 'judul', ''), 'Tugas Akhir')
    when 'luaran' then coalesce(nullif(p_data ->> 'judul', ''), 'Publikasi/luaran')
    when 'yudisium' then 'Berkas yudisium'
    when 'kabar' then coalesce(nullif(p_data ->> 'judul', ''), 'Kabar kegiatan')
    when 'cuti' then 'Cuti akademik' || coalesce(' ' || nullif(p_data ->> 'semester_cuti', '') || ' ' || nullif(p_data ->> 'ta_cuti', ''), '')
    when 'undur_diri' then 'Pengunduran diri'
    else case p_data ->> 'jenis_surat' when 'aktif_kuliah' then 'Surat keterangan aktif kuliah'
           when 'izin_penelitian' then 'Surat izin penelitian' when 'rekomendasi' then 'Surat rekomendasi' else 'Surat' end
  end
$$;

CREATE FUNCTION public.mhs_kabar_antrean(p_kunci text, p_menit integer DEFAULT 240) RETURNS jsonb
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
begin
  if not mhs_kunci_sah(p_kunci) then raise exception 'Kunci layanan salah.'; end if;
  return (select coalesce(jsonb_agg(jsonb_build_object('id', k.id, 'pengajuan_id', k.pengajuan_id, 'ke', k.ke, 'balas', k.balas,
            'subjek', k.subjek, 'isi', k.isi, 'lewat', coalesce(p.dibuka >= k.dibuat, false)) order by k.dibuat), '[]'::jsonb)
    from (select * from mhs_kabar_antre where selesai is null and dibuat > now() - interval '14 days'
            and dibuat <= now() - make_interval(mins => greatest(coalesce(p_menit, 240), 0)) order by dibuat limit 50) k
    join pengajuan_mahasiswa p on p.id = k.pengajuan_id);
end $$;

CREATE FUNCTION public.mhs_kabar_simpan(p_kunci text, p_pengajuan bigint, p_ke text, p_balas text, p_subjek text, p_isi text) RETURNS bigint
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare v bigint;
begin
  if not mhs_kunci_sah(p_kunci) then raise exception 'Kunci layanan salah.'; end if;
  if coalesce(btrim(p_ke), '') not like '%@%' then raise exception 'Alamat email mahasiswa kosong.'; end if;
  if coalesce(btrim(p_subjek), '') = '' or coalesce(btrim(p_isi), '') = '' then raise exception 'Isi email kosong.'; end if;
  insert into mhs_kabar_antre (pengajuan_id, ke, balas, subjek, isi)
  values (p_pengajuan, btrim(p_ke), nullif(btrim(coalesce(p_balas, '')), ''), left(p_subjek, 200), left(p_isi, 20000))
  returning id into v;
  return v;
end $$;

CREATE FUNCTION public.mhs_kabar_tandai(p_kunci text, p_id bigint, p_lewat boolean) RETURNS boolean
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare ok boolean;
begin
  if not mhs_kunci_sah(p_kunci) then raise exception 'Kunci layanan salah.'; end if;
  update mhs_kabar_antre set selesai = now(), lewat = coalesce(p_lewat, false) where id = p_id and selesai is null;
  ok := found;
  delete from mhs_kabar_antre where selesai < now() - interval '30 days' or (selesai is null and dibuat < now() - interval '14 days');
  return ok;
end $$;

CREATE FUNCTION public.mhs_kemajuan_ta(p_token text) RETURNS jsonb
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare p pengajuan_mahasiswa;
begin
  p := mhs_cari(p_token);
  if p.id is null then raise exception 'Tautan tidak berlaku. Minta tautan baru di halaman pengajuan.'; end if;
  return jsonb_build_object(
    'pengajuan', (select coalesce(jsonb_agg(jsonb_build_object('id', o.id, 'jenis', o.jenis, 'tahap_ta', o.data ->> 'tahap_ta',
                    'status', o.status, 'judul', mhs_judul(o.jenis, o.data), 'dibuat', o.dibuat, 'diperbarui', o.diperbarui)
                    order by o.dibuat desc), '[]'::jsonb)
                    from pengajuan_mahasiswa o where upper(btrim(o.nim)) = upper(btrim(p.nim))),
    'jadwal', (select coalesce(jsonb_agg(jsonb_build_object('tahap', j.tahap, 'tanggal', j.tanggal, 'status', j.status,
                 'hasil', j.hasil, 'batas_revisi', j.batas_revisi, 'revisi_selesai', j.revisi_selesai,
                 'ba_ditetapkan', j.ba_ditetapkan, 'siup_diunggah', j.siup_diunggah, 'pengajuan_id', j.pengajuan_id)
                 order by j.tanggal, j.id), '[]'::jsonb)
                 from jadwal_ta j where upper(btrim(coalesce(j.nim, ''))) = upper(btrim(p.nim)) and j.status <> 'batal'),
    'syarat', (select jsonb_agg(ta_syarat_bimbingan_hitung(p.nim, t.tahap) order by t.urut)
                 from (values ('seminar_proposal', 1), ('seminar_kemajuan', 2), ('sidang_akhir', 3)) t(tahap, urut)),
    'ganti_pada', ta_ganti_terakhir(p.nim));
end;
$$;

CREATE FUNCTION public.mhs_kirim(p_token text) RETURNS text
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare p pengajuan_mahasiswa;
begin
  p := mhs_cari(p_token);
  if p.id is not null and p.jenis = 'yudisium' then
    raise exception 'Berkas yudisium tidak perlu dikirim: tiap berkas yang diunggah langsung diperiksa admin prodi.'; end if;
  return mhs_kirim_231(p_token);
end;
$$;

CREATE FUNCTION public.mhs_kirim_218(p_token text) RETURNS text
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare p pengajuan_mahasiswa; wajib text := ''; v_ke text := 'pembimbing'; v_tetap pengajuan_mahasiswa; v_kurang text;
begin
  p := mhs_cari(p_token);
  if p.id is null then raise exception 'Tautan tidak berlaku.'; end if;
  if p.tahap <> 'pengajuan' or p.status not in ('draf', 'dikembalikan') then raise exception 'Pengajuan sudah dikirim.'; end if;
  if p.jenis = 'kp' then
    if coalesce(p.data ->> 'instansi', '') = '' then raise exception 'Isi nama instansi tujuan KP.'; end if;
    if p.data ->> 'susulan' = 'selesai' then
      raise exception 'KP yang sudah selesai dikirim dengan tombol Kirim laporan selesai.'; end if;
    -- 107: langsung ke koordinator KP/admin; surat permohonan, atau surat balasan bila sudah diterima instansi.
    if not exists (select 1 from pengajuan_berkas where pengajuan_id = p.id and jenis in ('surat_permohonan', 'surat_balasan')) then
      raise exception 'Unggah surat permohonan KP dulu (atau surat balasan instansi bila Anda sudah diterima).'; end if;
    v_ke := 'admin';
  elsif p.jenis = 'lomba' then
    if coalesce(p.data ->> 'nama_kegiatan', '') = '' or coalesce(p.data ->> 'tingkat', '') = ''
       or coalesce(p.data ->> 'bidang', '') = '' or coalesce(p.data ->> 'tanggal', '') = '' then
      raise exception 'Lengkapi nama kegiatan, tingkat, bidang, dan tanggal lomba.'; end if;
    wajib := 'laporan_lomba';
  elsif p.jenis = 'ta' and p.data ->> 'tahap_ta' = 'penetapan_pembimbing' then
    -- 110: sekali di awal; langsung ke koordinator TA/admin. Pembimbing 1 harus KK sama atau berdekatan.
    if coalesce(p.data ->> 'kk_ta', '') = '' or length(coalesce(p.data ->> 'judul', '')) < 3 then
      raise exception 'Pilih kelompok keahlian TA dan tulis judul awal.'; end if;
    if not ta_kk_cocok(p.data ->> 'kk_ta', (select d.kelompok_keahlian from dosen d where d.id = p.pembimbing_id)) then
      raise exception 'Pembimbing 1 harus dari kelompok keahlian TA Anda atau yang berdekatan; pilih dari daftar.'; end if;
    if exists (select 1 from pengajuan_mahasiswa o where o.nim = p.nim and o.id <> p.id and o.jenis = 'ta'
                 and o.data ->> 'tahap_ta' = 'penetapan_pembimbing' and o.status in ('pembimbing', 'admin')) then
      raise exception 'Masih ada pengajuan pembimbing TA Anda yang sedang diperiksa koordinator TA.'; end if;
    v_ke := 'admin';
  elsif p.jenis = 'ta' then
    if coalesce(p.data ->> 'tahap_ta', '') = '' or length(coalesce(p.data ->> 'judul', '')) < 3 then
      raise exception 'Pilih tahap TA dan tulis judulnya.'; end if;
    wajib := 'naskah_ta';
    -- 110: bila pembimbing TA sudah ditetapkan koordinator, seminar/sidang memakai pembimbing itu.
    select * into v_tetap from pengajuan_mahasiswa o where o.nim = p.nim and o.jenis = 'ta'
       and o.data ->> 'tahap_ta' = 'penetapan_pembimbing' and o.status = 'disetujui' order by o.diperbarui desc, o.id desc limit 1;
    if v_tetap.id is not null then
      update pengajuan_mahasiswa set pembimbing_id = v_tetap.pembimbing_id,
             data = (data - 'pembimbing_2' - 'pembimbing_2_lain' - 'pembimbing_2_instansi' - 'pembimbing_2_jabatan')
                    || jsonb_strip_nulls(jsonb_build_object('pembimbing_2', nullif(v_tetap.data ->> 'pembimbing_2', ''),
                                                            'pembimbing_2_lain', nullif(v_tetap.data ->> 'pembimbing_2_lain', ''),
                                                            'pembimbing_2_instansi', nullif(v_tetap.data ->> 'pembimbing_2_instansi', ''),
                                                            'pembimbing_2_jabatan', nullif(v_tetap.data ->> 'pembimbing_2_jabatan', '')))   -- 217, 218
       where id = p.id;
    end if;
  elsif p.jenis = 'luaran' then
    if coalesce(p.data ->> 'kategori', '') = '' or length(coalesce(p.data ->> 'judul', '')) < 3 or coalesce(p.data ->> 'tahun', '') = '' then
      raise exception 'Pilih kategori, tulis judul, dan isi tahun.'; end if;
    if p.data ->> 'kategori' = 'publikasi' and coalesce(p.data ->> 'jenis_pub', '') = '' then raise exception 'Pilih jenis publikasi.'; end if;
    if p.data ->> 'kategori' = 'luaran' and coalesce(p.data ->> 'jenis_luaran', '') = '' then raise exception 'Pilih jenis luaran.'; end if;
    wajib := 'bukti_luaran';
  elsif p.jenis = 'yudisium' then
    -- 122: semua berkas wajib (yudisium_berkas aktif) ada, diunggah atau tautan; langsung ke admin prodi.
    select string_agg(y.label, ', ' order by y.urut, y.kode) into v_kurang
      from yudisium_berkas y
     where y.aktif and y.wajib and not exists (select 1 from pengajuan_berkas b where b.pengajuan_id = p.id and b.jenis = y.kode);
    if v_kurang is not null then raise exception 'Berkas wajib belum lengkap: %.', v_kurang; end if;
    v_ke := 'admin';
  elsif p.jenis = 'kabar' then
    -- 144: batas bawah = kabar_kegiatan (judul >= 3, ringkasan >= 20 huruf); satu persetujuan di tahap 'pembimbing'.
    if length(coalesce(p.data ->> 'judul', '')) < 3 or coalesce(p.data ->> 'tanggal', '') = ''
       or length(coalesce(p.data ->> 'ringkasan', '')) < 20 then
      raise exception 'Lengkapi judul, tanggal kegiatan, dan ringkasan (minimal 20 huruf).'; end if;
    wajib := 'foto';
  else
    if coalesce(p.data ->> 'jenis_surat', '') = '' or length(coalesce(p.data ->> 'keperluan', '')) < 5 then
      raise exception 'Pilih jenis surat dan tulis keperluannya.'; end if;
    if p.data ->> 'jenis_surat' in ('izin_penelitian', 'rekomendasi') and coalesce(p.data ->> 'tujuan_surat', '') = '' then
      raise exception 'Tulis tujuan surat (kepada siapa).'; end if;
    if p.data ->> 'jenis_surat' = 'izin_penelitian' and coalesce(p.data ->> 'judul_penelitian', '') = '' then
      raise exception 'Tulis judul penelitian.'; end if;
    v_ke := 'admin';
  end if;
  if wajib <> '' and not exists (select 1 from pengajuan_berkas where pengajuan_id = p.id and jenis = wajib) then
    raise exception 'Unggah berkas wajib dulu: %.', case wajib when 'naskah_ta' then 'naskah TA' when 'bukti_luaran' then 'bukti publikasi/luaran'
                                                    when 'foto' then 'foto kegiatan'
                                                    else replace(wajib, '_', ' ') end; end if;
  update pengajuan_mahasiswa set status = v_ke, diperbarui = now() where id = p.id;
  insert into pengajuan_riwayat (pengajuan_id, status, oleh, tahap) values (p.id, v_ke, 'mahasiswa', 'pengajuan');
  return v_ke;
end;
$$;

CREATE FUNCTION public.mhs_kirim_231(p_token text) RETURNS text
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare p pengajuan_mahasiswa; v_wali uuid; v_ke text;
begin
  p := mhs_cari(p_token);
  if p.id is null then raise exception 'Tautan tidak berlaku.'; end if;
  if p.jenis not in ('cuti', 'undur_diri') then return mhs_kirim_218(p_token); end if;
  if p.tahap <> 'pengajuan' or p.status not in ('draf', 'dikembalikan') then raise exception 'Pengajuan sudah dikirim.'; end if;
  if p.jenis = 'cuti' then
    if coalesce(p.data ->> 'semester_cuti', '') = '' or coalesce(p.data ->> 'ta_cuti', '') = '' or length(coalesce(p.data ->> 'alasan', '')) < 10 then
      raise exception 'Isi semester dan tahun akademik cuti, serta alasan cuti (minimal 10 huruf).'; end if;
    if not exists (select 1 from pengajuan_berkas where pengajuan_id = p.id and jenis = 'dokumen_pendukung') then
      raise exception 'Unggah dokumen pendukung alasan cuti dulu (wajib).'; end if;
    v_wali := mhs_dosen_wali(p.nim);
    if v_wali is null then raise exception 'Dosen wali Anda belum tercatat di situs prodi; hubungi admin prodi.'; end if;
    v_ke := 'pembimbing';
  else
    if coalesce(p.data ->> 'semester_mulai', '') = '' or coalesce(p.data ->> 'ta_mulai', '') = '' or length(coalesce(p.data ->> 'alasan', '')) < 10 then
      raise exception 'Isi semester dan tahun akademik mulai mengundurkan diri, serta alasannya (minimal 10 huruf).'; end if;
    v_ke := 'admin';
  end if;
  update pengajuan_mahasiswa set status = v_ke, pembimbing_id = v_wali, diperbarui = now() where id = p.id;
  insert into pengajuan_riwayat (pengajuan_id, status, oleh, tahap) values (p.id, v_ke, 'mahasiswa', 'pengajuan');
  return v_ke;
end;
$$;

CREATE FUNCTION public.mhs_kirim_selesai(p_token text) RETURNS text
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare p pengajuan_mahasiswa; d jsonb; j text; v_ke text;
begin
  p := mhs_cari(p_token);
  if p.id is null then raise exception 'Tautan tidak berlaku.'; end if;
  if not mhs_jendela_selesai(p) then raise exception 'Laporan selesai KP sudah dikirim atau belum bisa dikirim.'; end if;
  if p.tahap = 'pengajuan' and (coalesce(p.data ->> 'instansi', '') = ''
                                or (p.pembimbing_id is null and coalesce(p.data ->> 'pembimbing_lain', '') = '')) then
    raise exception 'Isi nama instansi dan pilih dosen pembimbing KP (atau tulis nama pembimbing lain).'; end if;
  d := p.data_selesai;
  if coalesce(d ->> 'tanggal_mulai', '') = '' or coalesce(d ->> 'tanggal_selesai', '') = ''
     or coalesce(d ->> 'pembimbing_lapangan', '') = '' or length(coalesce(d ->> 'ringkasan', '')) < 30 then
    raise exception 'Lengkapi tanggal mulai dan selesai, pembimbing lapangan, dan ringkasan kegiatan (minimal 30 huruf).'; end if;
  foreach j in array array['laporan_kp', 'surat_selesai'] loop
    if not exists (select 1 from pengajuan_berkas where pengajuan_id = p.id and jenis = j) then
      raise exception 'Unggah berkas wajib dulu: %.', case j when 'laporan_kp' then 'laporan KP' else 'surat keterangan selesai' end; end if;
  end loop;
  -- 217: tanpa dosen pembimbing di sistem (pembimbing lain diketik) langsung ke koordinator KP/admin.
  v_ke := case when p.pembimbing_id is null then 'admin' else 'pembimbing' end;
  update pengajuan_mahasiswa set tahap = 'selesai', status = v_ke, diperbarui = now() where id = p.id;
  insert into pengajuan_riwayat (pengajuan_id, status, oleh, tahap) values (p.id, v_ke, 'mahasiswa', 'selesai');
  return v_ke;
end;
$$;

CREATE FUNCTION public.mhs_kp_bimbingan(p_token text) RETURNS jsonb
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare p pengajuan_mahasiswa := mhs_kp_cari(p_token);
begin
  return jsonb_build_object(
    'hari_otomatis', 14,
    'pembimbing', (select jsonb_build_object('id', d.id, 'nama', d.nama) from dosen d where d.id = p.pembimbing_id),
    'catatan', (select coalesce(jsonb_agg(jsonb_build_object('id', b.id, 'tanggal', b.tanggal, 'cara', b.cara, 'pembimbing_id', b.pembimbing_id,
                  'pembimbing', (select d.nama from dosen d where d.id = b.pembimbing_id), 'topik', b.topik, 'arahan', b.arahan,
                  'status', b.status, 'sah', ta_bimbingan_sah(b.status, b.diajukan), 'catatan_pembimbing', b.catatan_pembimbing,
                  'konfirmasi_oleh', b.konfirmasi_oleh, 'konfirmasi_pada', b.konfirmasi_pada, 'diajukan', b.diajukan)
                  order by b.tanggal desc, b.id desc), '[]'::jsonb)
                  from kp_bimbingan b where b.pengajuan_id = p.id),
    'syarat', kp_syarat_bimbingan_hitung(p.id));
end;
$$;

CREATE FUNCTION public.mhs_kp_bimbingan_hapus(p_token text, p_id bigint) RETURNS text
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare p pengajuan_mahasiswa := mhs_kp_cari(p_token); b kp_bimbingan;
begin
  select * into b from kp_bimbingan x where x.id = p_id and x.pengajuan_id = p.id for update;
  if b.id is null then raise exception 'Catatan bimbingan tidak ditemukan.'; end if;
  if ta_bimbingan_sah(b.status, b.diajukan) then raise exception 'Catatan yang sudah terkonfirmasi tidak bisa dihapus.'; end if;
  delete from kp_bimbingan where id = b.id;
  return 'dihapus';
end;
$$;

CREATE FUNCTION public.mhs_kp_bimbingan_simpan(p_token text, p_id bigint, p_tanggal date, p_cara text, p_topik text, p_arahan text) RETURNS bigint
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare p pengajuan_mahasiswa := mhs_kp_cari(p_token); b kp_bimbingan; v_id bigint;
        v_topik text := btrim(coalesce(p_topik, '')); v_arahan text := btrim(coalesce(p_arahan, ''));
begin
  if p.status in ('draf', 'ditolak', 'dibatalkan') then raise exception 'Kirim pengajuan KP dulu; pengajuan ditolak/dibatalkan tidak bisa dicatat.'; end if;
  if p.tahap = 'selesai' and p.status = 'disetujui' then raise exception 'KP sudah selesai disahkan.'; end if;
  if p.pembimbing_id is null then raise exception 'Dosen pembimbing KP Anda belum ditetapkan.'; end if;
  if p_tanggal is null or p_tanggal > (now() at time zone 'Asia/Jakarta')::date then
    raise exception 'Isi tanggal bimbingan (tidak boleh setelah hari ini).'; end if;
  if p_tanggal < date '2020-01-01' then raise exception 'Tanggal bimbingan terlalu lama.'; end if;
  if p_cara is null or p_cara not in ('tatap_muka', 'daring') then raise exception 'Pilih cara bimbingan: tatap muka atau daring.'; end if;
  if length(v_topik) not between 5 and 1000 then raise exception 'Tulis topik yang dibahas (5–1000 huruf).'; end if;
  if length(v_arahan) > 2000 then raise exception 'Arahan paling banyak 2000 huruf.'; end if;
  if p_id is null then
    if (select count(*) from kp_bimbingan x where x.pengajuan_id = p.id) >= 100 then
      raise exception 'Paling banyak 100 catatan bimbingan per KP.'; end if;
    insert into kp_bimbingan (pengajuan_id, tanggal, cara, pembimbing_id, topik, arahan)
    values (p.id, p_tanggal, p_cara, p.pembimbing_id, v_topik, v_arahan) returning id into v_id;
    return v_id;
  end if;
  select * into b from kp_bimbingan x where x.id = p_id and x.pengajuan_id = p.id for update;
  if b.id is null then raise exception 'Catatan bimbingan tidak ditemukan.'; end if;
  if ta_bimbingan_sah(b.status, b.diajukan) then raise exception 'Catatan yang sudah terkonfirmasi tidak bisa diubah.'; end if;
  update kp_bimbingan set tanggal = p_tanggal, cara = p_cara, pembimbing_id = p.pembimbing_id, topik = v_topik, arahan = v_arahan,
         status = 'menunggu', catatan_pembimbing = null, diajukan = now(), diperbarui = now()
   where id = b.id;
  return b.id;
end;
$$;

CREATE FUNCTION public.mhs_kp_cari(p_token text) RETURNS public.pengajuan_mahasiswa
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare p pengajuan_mahasiswa;
begin
  p := mhs_cari(p_token);
  if p.id is null then raise exception 'Tautan tidak berlaku. Minta tautan baru di halaman pengajuan.'; end if;
  if p.jenis <> 'kp' then raise exception 'Catatan bimbingan KP ada di pengajuan KP.'; end if;
  return p;
end;
$$;

CREATE FUNCTION public.mhs_kp_dispensasi(p_token text) RETURNS jsonb
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare p pengajuan_mahasiswa := mhs_kp_cari(p_token);
begin
  return jsonb_build_object(
    'boleh', p.pembimbing_id is not null and coalesce(p.data ->> 'jawaban_instansi', '') = 'diterima' and not (p.tahap = 'selesai' and p.status = 'disetujui'),
    'daftar', (select coalesce(jsonb_agg(jsonb_build_object('id', x.id, 'mulai', x.mulai, 'selesai', x.selesai, 'matkul', x.matkul,
                 'status', x.status, 'catatan', x.catatan, 'kode', x.kode_verifikasi, 'disetujui', x.sah) order by x.mulai desc, x.id desc), '[]'::jsonb)
                 from kp_dispensasi x where x.pengajuan_id = p.id and x.status <> 'dibatalkan'));
end;
$$;

CREATE FUNCTION public.mhs_kp_dispensasi_ajukan(p_token text, p_id bigint, p_mulai date, p_selesai date, p_kelas bigint[], p_lain jsonb) RETURNS bigint
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare p pengajuan_mahasiswa := mhs_kp_dispensasi_cari(p_token); v_ta text; v_sm text; v_mk jsonb; v_lain jsonb; v_id bigint; v_d kp_dispensasi;
begin
  if p_mulai is null or p_selesai is null then raise exception 'Isi tanggal mulai dan selesai dispensasi.'; end if;
  if p_selesai < p_mulai then raise exception 'Tanggal selesai dispensasi harus sama atau setelah tanggal mulai.'; end if;
  if p_selesai - p_mulai > 200 then raise exception 'Rentang dispensasi paling lama 200 hari.'; end if;
  select ta, sm into v_ta, v_sm from semester_tanggal(p_mulai);
  if exists (select 1 from unnest(coalesce(p_kelas, '{}')) i where not exists (
        select 1 from kelas_kuliah k where k.id = i and k.tahun_akademik = v_ta and k.semester = v_sm)) then
    raise exception 'Kelas yang dipilih tidak ada di semester % %.', v_sm, v_ta; end if;
  if jsonb_typeof(coalesce(p_lain, '[]'::jsonb)) <> 'array' or jsonb_array_length(coalesce(p_lain, '[]'::jsonb)) > 15 then
    raise exception 'Mata kuliah lain paling banyak 15.'; end if;
  if exists (select 1 from jsonb_array_elements(coalesce(p_lain, '[]'::jsonb)) e
              where length(btrim(coalesce(e ->> 'nama_mk', ''))) not between 3 and 150
                 or length(coalesce(e ->> 'jadwal', '')) > 100 or length(coalesce(e ->> 'dosen', '')) > 200) then
    raise exception 'Mata kuliah lain: tulis nama mata kuliah (3–150 huruf), jadwal dan dosen pengampu singkat.'; end if;
  select coalesce(jsonb_agg(jsonb_build_object('kelas_id', k.id, 'kode_mk', k.kode_mk, 'nama_mk', m.nama, 'kelas', k.kelas,
           'jadwal', case when j.kelas_id is null then null else
             (array['Senin','Selasa','Rabu','Kamis','Jumat','Sabtu','Minggu'])[j.hari] || ' (' || to_char(j.mulai, 'HH24.MI') || '–' || to_char(j.selesai, 'HH24.MI') || ')' end,
           'dosen', (select string_agg(coalesce(nullif(d.nama_gelar, ''), d.nama), ', ' order by kd.urutan, d.nama)
                       from kelas_dosen kd join dosen d on d.id = kd.dosen_id where kd.kelas_id = k.id),
           'dosen_ids', (select coalesce(jsonb_agg(kd.dosen_id), '[]'::jsonb) from kelas_dosen kd where kd.kelas_id = k.id))
           order by k.kode_mk, k.kelas), '[]'::jsonb)
    into v_mk
    from kelas_kuliah k
    left join ref_mata_kuliah m on m.kurikulum = k.kurikulum and m.kode = k.kode_mk
    left join jadwal_kuliah j on j.kelas_id = k.id
   where k.id = any(coalesce(p_kelas, '{}'));
  select coalesce(jsonb_agg(jsonb_build_object('kelas_id', null, 'kode_mk', null, 'nama_mk', btrim(e ->> 'nama_mk'), 'kelas', null,
           'jadwal', nullif(btrim(coalesce(e ->> 'jadwal', '')), ''), 'dosen', nullif(btrim(coalesce(e ->> 'dosen', '')), ''), 'dosen_ids', '[]'::jsonb)), '[]'::jsonb)
    into v_lain from jsonb_array_elements(coalesce(p_lain, '[]'::jsonb)) e;
  v_mk := v_mk || v_lain;
  if jsonb_array_length(v_mk) = 0 then raise exception 'Pilih minimal satu mata kuliah yang tidak bisa dihadiri.'; end if;
  if p_id is null then
    if exists (select 1 from kp_dispensasi x where x.pengajuan_id = p.id and x.status = 'menunggu') then
      raise exception 'Masih ada dispensasi yang menunggu persetujuan; tunggu keputusannya atau batalkan dulu.'; end if;
    insert into kp_dispensasi (pengajuan_id, mulai, selesai, matkul) values (p.id, p_mulai, p_selesai, v_mk) returning id into v_id;
  else
    select * into v_d from kp_dispensasi x where x.id = p_id and x.pengajuan_id = p.id for update;
    if v_d.id is null then raise exception 'Dispensasi tidak ditemukan.'; end if;
    if v_d.status not in ('menunggu', 'dikembalikan') then raise exception 'Dispensasi yang sudah disetujui atau dibatalkan tidak bisa diubah; ajukan yang baru.'; end if;
    update kp_dispensasi set mulai = p_mulai, selesai = p_selesai, matkul = v_mk, status = 'menunggu', diajukan = now(), diperbarui = now()
     where id = v_d.id returning id into v_id;
  end if;
  insert into pengajuan_riwayat (pengajuan_id, status, oleh, catatan, tahap)
  values (p.id, p.status, 'mahasiswa', 'Dispensasi KP diajukan: ' || to_char(p_mulai, 'DD-MM-YYYY') || ' s.d. ' || to_char(p_selesai, 'DD-MM-YYYY')
    || ' (' || jsonb_array_length(v_mk) || ' mata kuliah).', p.tahap);
  return v_id;
end;
$$;

CREATE FUNCTION public.mhs_kp_dispensasi_batal(p_token text, p_id bigint) RETURNS text
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare p pengajuan_mahasiswa := mhs_kp_cari(p_token); d kp_dispensasi;
begin
  select * into d from kp_dispensasi x where x.id = p_id and x.pengajuan_id = p.id for update;
  if d.id is null then raise exception 'Dispensasi tidak ditemukan.'; end if;
  if d.status not in ('menunggu', 'dikembalikan') then raise exception 'Dispensasi yang sudah disetujui tidak bisa dibatalkan sendiri; hubungi koordinator KP.'; end if;
  update kp_dispensasi set status = 'dibatalkan', diperbarui = now() where id = d.id;
  return 'dibatalkan';
end;
$$;

CREATE FUNCTION public.mhs_kp_dispensasi_cari(p_token text) RETURNS public.pengajuan_mahasiswa
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare p pengajuan_mahasiswa := mhs_kp_cari(p_token);
begin
  if p.pembimbing_id is null then raise exception 'Dosen pembimbing KP Anda belum ditetapkan.'; end if;
  if coalesce(p.data ->> 'jawaban_instansi', '') <> 'diterima' then
    raise exception 'Dispensasi KP diajukan setelah Anda melaporkan bahwa instansi menerima KP Anda.'; end if;
  if p.tahap = 'selesai' and p.status = 'disetujui' then raise exception 'KP sudah selesai disahkan.'; end if;
  return p;
end;
$$;

CREATE FUNCTION public.mhs_kp_final_kirim(p_token text, p_url text) RETURNS text
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $_$
declare p pengajuan_mahasiswa := mhs_kp_cari(p_token); s kp_seminar; v_url text := btrim(coalesce(p_url, ''));
begin
  select * into s from kp_seminar where pengajuan_id = p.id for update;
  if p.tahap <> 'selesai' or p.status <> 'admin' or s.pengajuan_id is null or s.dikecualikan then
    raise exception 'Laporan final dikirim setelah seminar KP terlaksana.'; end if;
  if not s.terlaksana then raise exception 'Laporan final dikirim setelah seminar KP terlaksana.'; end if;
  if s.final_status = 'disetujui' then raise exception 'Laporan final sudah disetujui pembimbing.'; end if;
  if v_url !~ '^https://\S+$' or length(v_url) > 500 then
    raise exception 'Tempel tautan berkas laporan final (https://…, mis. Google Drive yang bisa dibuka prodi).'; end if;
  update kp_seminar set final_url = v_url, final_status = 'menunggu', diperbarui = now(), oleh = 'mahasiswa' where pengajuan_id = p.id;
  insert into pengajuan_riwayat (pengajuan_id, status, oleh, catatan, tahap)
  values (p.id, p.status, 'mahasiswa', case when s.final_status = 'revisi' then 'Laporan KP final (revisi) dikirim.' else 'Laporan KP final dikirim.' end, p.tahap);
  return 'menunggu';
end;
$_$;

CREATE FUNCTION public.mhs_kp_kelas(p_token text, p_tanggal date) RETURNS jsonb
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare p pengajuan_mahasiswa := mhs_kp_cari(p_token); v_ta text; v_sm text;
begin
  if p_tanggal is null then return '[]'::jsonb; end if;
  select ta, sm into v_ta, v_sm from semester_tanggal(p_tanggal);
  return (select coalesce(jsonb_agg(x order by x ->> 'kode_mk', x ->> 'kelas'), '[]'::jsonb) from (
    select jsonb_build_object('kelas_id', k.id, 'kode_mk', k.kode_mk, 'nama_mk', m.nama, 'kelas', k.kelas,
             'jadwal', case when j.kelas_id is null then null else
               (array['Senin','Selasa','Rabu','Kamis','Jumat','Sabtu','Minggu'])[j.hari] || ' (' || to_char(j.mulai, 'HH24.MI') || '–' || to_char(j.selesai, 'HH24.MI') || ')' end,
             'dosen', (select string_agg(coalesce(nullif(d.nama_gelar, ''), d.nama), ', ' order by kd.urutan, d.nama)
                         from kelas_dosen kd join dosen d on d.id = kd.dosen_id where kd.kelas_id = k.id)) as x
      from kelas_kuliah k
      left join ref_mata_kuliah m on m.kurikulum = k.kurikulum and m.kode = k.kode_mk
      left join jadwal_kuliah j on j.kelas_id = k.id
     where k.tahun_akademik = v_ta and k.semester = v_sm) q);
end;
$$;

CREATE FUNCTION public.mhs_kp_seminar(p_token text) RETURNS jsonb
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare p pengajuan_mahasiswa := mhs_kp_cari(p_token); s kp_seminar;
begin
  select * into s from kp_seminar where pengajuan_id = p.id;
  return jsonb_build_object(
    'berlaku', p.tahap = 'selesai' and coalesce(p.data ->> 'susulan', '') <> 'selesai' and not coalesce(s.dikecualikan, false),
    'tahap', p.tahap, 'status', p.status,
    'jadwal', case when s.tanggal is null then null else jsonb_build_object('tanggal', s.tanggal, 'mulai', to_char(s.jam_mulai, 'HH24:MI'),
                'selesai', to_char(s.jam_selesai, 'HH24:MI'), 'ruang', s.ruang, 'tautan', s.tautan_daring) end,
    'terlaksana', coalesce(s.terlaksana, false), 'berita_acara', s.berita_acara,
    'final', jsonb_build_object('url', s.final_url, 'status', coalesce(s.final_status, 'belum'), 'catatan', s.final_catatan));
end;
$$;

CREATE FUNCTION public.mhs_kunci_sah(p_kunci text) RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  select coalesce(length(p_kunci) >= 32 and p_kunci = (select kunci from layanan_kunci where id = 1), false)
$$;

CREATE FUNCTION public.mhs_kunci_tahap(p public.pengajuan_mahasiswa) RETURNS text
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  select coalesce(p.tahap, 'pengajuan') || ':' || p.status || ':'
    || coalesce((select max(r.id) from pengajuan_riwayat r where r.pengajuan_id = p.id and r.status = p.status)::text, '0')
$$;

CREATE FUNCTION public.mhs_lihat(p_token text) RETURNS jsonb
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare v jsonb := mhs_lihat_249(p_token); p pengajuan_mahasiswa;
begin
  if v ->> 'jenis' is distinct from 'yudisium' then return v; end if;
  p := mhs_cari(p_token);
  return v || jsonb_build_object(
    'boleh_ubah', mhs_boleh_berkas(p),
    'periode', (select jsonb_build_object('id', y.id, 'nama', y.nama, 'tutup', y.tutup) from yudisium_periode y
                 where y.id::text = p.data ->> 'periode_id'),
    'berkas', (select coalesce(jsonb_agg(e || coalesce((select jsonb_build_object('periksa', b.periksa, 'periksa_catatan', b.periksa_catatan,
                 'diperiksa', b.diperiksa) from pengajuan_berkas b where b.id = (e ->> 'id')::bigint), '{}'::jsonb) order by o), '[]'::jsonb)
                 from jsonb_array_elements(v -> 'berkas') with ordinality x(e, o)));
end;
$$;

CREATE FUNCTION public.mhs_lihat_249(p_token text) RETURNS jsonb
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare p pengajuan_mahasiswa;
begin
  p := mhs_cari(p_token);
  if p.id is null then raise exception 'Tautan tidak berlaku. Minta tautan baru di halaman pengajuan.'; end if;
  return jsonb_build_object(
    'id', p.id, 'jenis', p.jenis, 'nim', p.nim, 'nama', p.nama, 'email', p.email, 'status', p.status, 'tahap', p.tahap,
    'data', p.data, 'data_selesai', p.data_selesai, 'boleh_ubah', mhs_boleh(p), 'jendela_selesai', mhs_jendela_selesai(p),
    'pembimbing_id', p.pembimbing_id, 'pembimbing', (select d.nama from dosen d where d.id = p.pembimbing_id),
    'pembimbing_2', (select d.nama from dosen d where d.id::text = p.data ->> 'pembimbing_2'),
    'dibuat', p.dibuat, 'diperbarui', p.diperbarui,
    'penguji_siap', ta_penguji_lengkap(p),   -- 249: label "menunggu penguji" / "menunggu jadwal"
    -- 110: pembimbing TA yang sudah ditetapkan koordinator (dipakai seminar/sidang).
    'penetapan_ta', (select jsonb_build_object('id', o.id, 'kk_ta', o.data ->> 'kk_ta', 'judul', o.data ->> 'judul',
                       'pembimbing', (select d.nama from dosen d where d.id = o.pembimbing_id),
                       'pembimbing_2', (select d.nama from dosen d where d.id::text = o.data ->> 'pembimbing_2'), 'waktu', o.diperbarui)
                       from pengajuan_mahasiswa o where o.nim = p.nim and o.jenis = 'ta' and o.data ->> 'tahap_ta' = 'penetapan_pembimbing'
                        and o.status = 'disetujui' order by o.diperbarui desc, o.id desc limit 1),
    -- 249: penguji berurutan (penguji 1 dulu; ketua sidang pada sidang akhir), bukan urut abjad.
    'jadwal', (select jsonb_build_object('tanggal', j.tanggal, 'jam', j.jam, 'ruang', j.ruang, 'tautan_daring', j.tautan_daring,
                 'status', j.status, 'tahap', j.tahap,
                 'penguji', (select coalesce(jsonb_agg(coalesce(d.nama, u.n) order by u.i), '[]'::jsonb)
                               from unnest(j.penguji) with ordinality u(n, i) left join dosen d on d.nidn = u.n),
                 'penguji_luar', j.penguji_luar, 'hasil', j.hasil, 'batas_revisi', j.batas_revisi, 'catatan_revisi', j.catatan_revisi,
                 'revisi_selesai', j.revisi_selesai)
                 from jadwal_ta j where j.pengajuan_id = p.id),
    'berkas', (select coalesce(jsonb_agg(jsonb_build_object('id', b.id, 'jenis', b.jenis, 'nama', b.nama,
                 'oleh', case when b.oleh = 'mahasiswa' then 'mahasiswa' else 'prodi' end, 'dibuat', b.dibuat, 'tautan', b.tautan)
                 || case when b.tautan then jsonb_build_object('url', b.url) else '{}'::jsonb end order by b.id), '[]'::jsonb)
                 from pengajuan_berkas b where b.pengajuan_id = p.id),
    'riwayat', (select coalesce(jsonb_agg(jsonb_build_object('status', r.status, 'tahap', r.tahap, 'oleh', r.oleh,
                 'catatan', r.catatan, 'waktu', r.waktu) order by r.waktu, r.id), '[]'::jsonb)
                 from pengajuan_riwayat r where r.pengajuan_id = p.id),
    'lain', (select coalesce(jsonb_agg(jsonb_build_object('id', o.id, 'jenis', o.jenis, 'status', o.status, 'tahap', o.tahap,
                 'judul', mhs_judul(o.jenis, o.data), 'dibuat', o.dibuat, 'diperbarui', o.diperbarui) order by o.dibuat desc), '[]'::jsonb)
                 from pengajuan_mahasiswa o where o.nim = p.nim and o.id <> p.id));
end;
$$;

CREATE FUNCTION public.mhs_nilai(p_token text, p_skor integer, p_komentar text DEFAULT NULL::text) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare p pengajuan_mahasiswa; v_kom text := nullif(btrim(coalesce(p_komentar, '')), '');
begin
  p := mhs_cari(p_token);
  if p.id is null then raise exception 'Tautan tidak berlaku. Minta tautan baru di halaman pengajuan.'; end if;
  if p.status not in ('disetujui', 'ditolak') then raise exception 'Layanan bisa dinilai setelah pengajuan selesai diproses.'; end if;
  if not mhs_nilai_boleh(p) then raise exception 'Nilai hanya bisa diubah 30 hari sejak pertama diberikan.'; end if;
  if p_skor is null or p_skor not between 1 and 5 then raise exception 'Pilih nilai 1 sampai 5.'; end if;
  if v_kom is not null and length(v_kom) > 1000 then raise exception 'Komentar maksimal 1000 huruf.'; end if;
  insert into layanan_nilai (pengajuan_id, jenis, skor, komentar) values (p.id, p.jenis, p_skor, v_kom)
  on conflict (pengajuan_id) do update set skor = excluded.skor, komentar = excluded.komentar, diubah = now();
  return mhs_nilai_lihat(p_token);
end;
$$;

CREATE FUNCTION public.mhs_nilai_boleh(p public.pengajuan_mahasiswa) RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  select p.id is not null and p.status in ('disetujui', 'ditolak')
     and coalesce((select n.dinilai > now() - interval '30 days' from layanan_nilai n where n.pengajuan_id = p.id), true);
$$;

CREATE FUNCTION public.mhs_nilai_lihat(p_token text) RETURNS jsonb
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare p pengajuan_mahasiswa; n layanan_nilai;
begin
  p := mhs_cari(p_token);
  if p.id is null then raise exception 'Tautan tidak berlaku. Minta tautan baru di halaman pengajuan.'; end if;
  select * into n from layanan_nilai where pengajuan_id = p.id;
  return jsonb_build_object('boleh', mhs_nilai_boleh(p), 'skor', n.skor, 'komentar', n.komentar, 'dinilai', n.dinilai);
end;
$$;

CREATE FUNCTION public.mhs_pembimbing_cek(p_jenis text, p_pembimbing uuid, p_data jsonb, p_lama uuid DEFAULT NULL::uuid, p_lama2 text DEFAULT NULL::text) RETURNS void
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare
  v_aju boolean := p_jenis = 'ta' and coalesce(p_data ->> 'tahap_ta', '') = 'penetapan_pembimbing';
  v_lain boolean := p_jenis in ('kp', 'lomba');   -- 270: lomba juga boleh pembimbing lain (diketik)
  v_dtps boolean := p_jenis in ('kp', 'lomba', 'kabar', 'luaran') or v_aju;   -- 270 lomba; 271 kabar dan luaran
  v_dua text := coalesce(p_data ->> 'pembimbing_2', '');
begin
  if p_pembimbing is null then
    if p_jenis = 'kabar' or (v_lain and coalesce(p_data ->> 'pembimbing_lain', '') <> '') then return; end if;
    raise exception '%', case when v_lain then 'Pilih dosen pembimbing dari daftar, atau tulis nama pembimbing lain.'
                              else 'Pilih dosen pembimbing dari daftar.' end;
  end if;
  if p_pembimbing is distinct from p_lama
     and not exists (select 1 from pembimbing_pilihan() x where x.id = p_pembimbing and (x.dtps or not v_dtps)) then
    raise exception 'Pilih dosen pembimbing dari daftar.'; end if;
  if v_aju and v_dua <> '' and v_dua is distinct from p_lama2
     and not exists (select 1 from pembimbing_pilihan() x where x.id::text = v_dua and x.dtps) then
    raise exception 'Pilih pembimbing 2 dari daftar, atau tulis nama pembimbing 2 lain.'; end if;
  -- 218: pembimbing 2 di luar daftar dicatat dengan instansinya (pengajuan pembimbing TA).
  if v_aju and coalesce(p_data ->> 'pembimbing_2_lain', '') <> '' and length(coalesce(p_data ->> 'pembimbing_2_instansi', '')) < 2 then
    raise exception 'Tulis instansi pembimbing 2 di luar daftar.'; end if;
end;
$$;

CREATE FUNCTION public.mhs_pemeriksa(p_kunci text, p_id bigint, p_jam1 integer DEFAULT 240, p_jam24 integer DEFAULT 1440) RETURNS jsonb
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare r jsonb; v_masuk timestamptz;
begin
  r := mhs_pemeriksa_253(p_kunci, p_id, p_jam1, p_jam24);
  if not coalesce((r ->> 'perlu')::boolean, false) then return r; end if;
  v_masuk := (r ->> 'masuk')::timestamptz;
  if v_masuk is null then return r; end if;
  return r || jsonb_build_object('penerima', (
    select coalesce(jsonb_agg(e), '[]'::jsonb) from jsonb_array_elements(coalesce(r -> 'penerima', '[]'::jsonb)) e
     where not exists (select 1 from dosen d where lower(d.email) = lower(e ->> 'email') and d.terakhir_aktif >= v_masuk)));
end $$;

CREATE FUNCTION public.mhs_pemeriksa_144(p_kunci text, p_id bigint, p_jam1 integer DEFAULT 60, p_jam24 integer DEFAULT 1440) RETURNS jsonb
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare
  p pengajuan_mahasiswa; v_jab text; v_penerima jsonb; v_tingkat int; v_masuk timestamptz;
begin
  if not mhs_kunci_sah(p_kunci) then raise exception 'Kunci layanan salah.'; end if;
  select * into p from pengajuan_mahasiswa where id = p_id;
  if p.id is null then raise exception 'Pengajuan tidak ditemukan.'; end if;
  v_tingkat := mhs_tingkat_tempo(p, p_jam1, p_jam24);
  if v_tingkat = 0 then return jsonb_build_object('perlu', false); end if;
  v_masuk := mhs_waktu_tahap(p);

  v_jab := case p.jenis when 'kp' then 'koordinator_kp' when 'ta' then 'koordinator_ta'
                        when 'lomba' then 'pembina_kemahasiswaan' when 'luaran' then 'pembina_kemahasiswaan'
                        when 'kabar' then 'pembina_kemahasiswaan' end;
  with aktif as (
    select d.nama, d.email, d.terakhir_aktif from koordinator k join dosen d on d.id = k.dosen_id
     where k.jabatan = v_jab and k.mulai <= current_date and (k.selesai is null or k.selesai >= current_date)
  ), calon as (
    select d.nama, d.email, d.terakhir_aktif from dosen d where p.status = 'pembimbing' and d.id = p.pembimbing_id
    union
    select a.nama, a.email, a.terakhir_aktif from aktif a where p.status = 'pembimbing' and p.jenis in ('lomba', 'kabar')
    union
    select d.nama, d.email, d.terakhir_aktif from dosen d where p.status = 'pembimbing' and p.jenis = 'kabar' and p.pembimbing_id is null
       and d.peran = 'admin' and not exists (select 1 from aktif)
    union
    select a.nama, a.email, a.terakhir_aktif from aktif a where p.status = 'admin'
    union
    select d.nama, d.email, d.terakhir_aktif from dosen d where p.status = 'admin' and d.peran = 'admin' and not exists (select 1 from aktif)
  )
  select coalesce(jsonb_agg(distinct jsonb_build_object('nama', c.nama, 'email', lower(c.email))), '[]'::jsonb) into v_penerima
    from calon c
   where coalesce(c.email, '') like '%@%'
     -- kabar 1 jam: hanya yang belum membuka ruang kerja sejak pengajuan masuk tahap ini
     and (v_tingkat = 24 or c.terakhir_aktif is null or c.terakhir_aktif < v_masuk);

  return jsonb_build_object('perlu', true, 'tingkat', v_tingkat, 'kunci_tahap', mhs_kunci_tahap(p), 'masuk', v_masuk,
    'id', p.id, 'jenis', p.jenis, 'tahap', coalesce(p.tahap, 'pengajuan'), 'status', p.status, 'nim', p.nim, 'nama', p.nama,
    'judul', mhs_judul(p.jenis, p.data), 'penerima', v_penerima);
end;
$$;

CREATE FUNCTION public.mhs_pemeriksa_253(p_kunci text, p_id bigint, p_jam1 integer DEFAULT 60, p_jam24 integer DEFAULT 1440) RETURNS jsonb
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare r jsonb; v_tingkat int; v_masuk timestamptz;
begin
  r := mhs_pemeriksa_144(p_kunci, p_id, p_jam1, p_jam24);
  if not coalesce((r ->> 'perlu')::boolean, false) or r ->> 'jenis' not in ('cuti', 'undur_diri') or r ->> 'status' <> 'admin' then
    return r; end if;
  v_tingkat := (r ->> 'tingkat')::int;
  v_masuk := (r ->> 'masuk')::timestamptz;
  return r || jsonb_build_object('penerima', (
    select coalesce(jsonb_agg(jsonb_build_object('nama', d.nama, 'email', lower(d.email))), '[]'::jsonb) from dosen d
     where d.id = pejabat_aktif('kaprodi') and coalesce(d.email, '') like '%@%'
       and (v_tingkat = 24 or d.terakhir_aktif is null or d.terakhir_aktif < v_masuk)));
end $$;

CREATE FUNCTION public.mhs_pemeriksa_antrean(p_kunci text, p_jam1 integer DEFAULT 60, p_jam24 integer DEFAULT 1440) RETURNS jsonb
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
begin
  if not mhs_kunci_sah(p_kunci) then raise exception 'Kunci layanan salah.'; end if;
  return (select coalesce(jsonb_agg(q.id order by q.id), '[]'::jsonb) from (
    select p.id from pengajuan_mahasiswa p
     where p.status in ('pembimbing', 'admin') and mhs_tingkat_tempo(p, p_jam1, p_jam24) > 0
     order by p.id limit 200) q);
end;
$$;

CREATE FUNCTION public.mhs_pemeriksa_tandai(p_kunci text, p_id bigint, p_kunci_tahap text, p_tingkat integer) RETURNS text
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare p pengajuan_mahasiswa;
begin
  if not mhs_kunci_sah(p_kunci) then raise exception 'Kunci layanan salah.'; end if;
  if p_tingkat not in (1, 24) then raise exception 'Tingkat tidak dikenal.'; end if;
  select * into p from pengajuan_mahasiswa where id = p_id for update;
  if p.id is null or mhs_kunci_tahap(p) is distinct from p_kunci_tahap then return 'diabaikan'; end if;
  if mhs_tingkat_kabar(p) >= p_tingkat then return 'sudah'; end if;
  update pengajuan_mahasiswa set pemeriksa_dikabari = p_kunci_tahap || '#' || p_tingkat, pemeriksa_antre = null where id = p.id;
  return 'tercatat';
end;
$$;

CREATE FUNCTION public.mhs_pengingat_antrean(p_kunci text) RETURNS jsonb
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare v_hari date := (now() at time zone 'Asia/Jakarta')::date;
begin
  if not mhs_kunci_sah(p_kunci) then raise exception 'Kunci layanan salah.'; end if;
  return (select coalesce(jsonb_agg(z order by z ->> 'tanggal'), '[]'::jsonb) from (
    select jsonb_build_object('jadwal_id', j.id, 'jenis', k.jenis, 'tanggal', k.tgl, 'nim', j.nim, 'nama', j.nama_mahasiswa,
             'email', p.email, 'tahap', j.tahap, 'judul', j.judul, 'jam', j.jam, 'ruang', j.ruang, 'tautan_daring', j.tautan_daring,
             'catatan_revisi', j.catatan_revisi) as z
      from jadwal_ta j
      left join pengajuan_mahasiswa p on p.id = j.pengajuan_id
      cross join lateral (values
        ('jadwal', case when j.status = 'terjadwal' and j.tanggal - v_hari between 1 and 3 then j.tanggal end),
        ('revisi', case when j.hasil = 'lulus_revisi' and j.revisi_selesai is null and j.batas_revisi - v_hari between 0 and 3
                        then j.batas_revisi end)) k(jenis, tgl)
     where k.tgl is not null and (p.email is not null or nullif(btrim(coalesce(j.nim, '')), '') is not null)
       and not exists (select 1 from ta_pengingat_terkirim t where t.jadwal_id = j.id and t.jenis = k.jenis and t.tanggal = k.tgl)
  ) q);
end;
$$;

CREATE FUNCTION public.mhs_pengingat_catat(p_kunci text, p_jadwal bigint, p_jenis text, p_tanggal date) RETURNS text
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
begin
  if not mhs_kunci_sah(p_kunci) then raise exception 'Kunci layanan salah.'; end if;
  insert into ta_pengingat_terkirim (jadwal_id, jenis, tanggal) values (p_jadwal, p_jenis, p_tanggal) on conflict do nothing;
  return 'ok';
end;
$$;

CREATE FUNCTION public.mhs_pratinjau_admin(p_id bigint) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare
  p pengajuan_mahasiswa; t text := mhs_token_baru(); h text; v_lihat jsonb; v_periksa jsonb := '[]'::jsonb;
  v_pesan text; a record;
begin
  select * into p from pengajuan_mahasiswa where id = p_id;
  if p.id is null then raise exception 'Pengajuan tidak ditemukan.'; end if;
  if not boleh_pengajuan(p.jenis) then raise exception 'Pratinjau pengajuan khusus admin prodi atau koordinator bidangnya.'; end if;
  h := encode(extensions.digest(t, 'sha256'), 'hex');

  -- Tampilan mahasiswa (mhs_lihat asli).
  begin
    update pengajuan_mahasiswa set token_hash = h where id = p.id;
    v_lihat := mhs_lihat(t);
    raise exception '__pratinjau_batal__';
  exception when others then
    if sqlerrm <> '__pratinjau_batal__' then raise; end if;
  end;

  -- Pemeriksaan tombol yang tampil bagi mahasiswa pada keadaan ini (sama dengan pengajuan.html):
  --   Kirim untuk diperiksa: tahap pengajuan, draf/dikembalikan, bukan KP susulan selesai (mhs_kirim);
  --   Kirim laporan selesai: jendela laporan selesai KP terbuka DAN formulirnya tampil (pengajuan.html bukaSelesai: KP susulan
  --   selesai, tahap selesai, atau mahasiswa sudah melaporkan diterima instansi) (mhs_kirim_selesai).
  for a in select * from (values
      ('kirim', 'Kirim untuk diperiksa',
        p.tahap = 'pengajuan' and p.status in ('draf', 'dikembalikan') and coalesce(p.data ->> 'susulan', '') <> 'selesai'),
      ('kirim_selesai', 'Kirim laporan selesai', mhs_jendela_selesai(p) and (coalesce(p.data ->> 'susulan', '') = 'selesai'
        or p.tahap = 'selesai' or coalesce(p.data ->> 'jawaban_instansi', '') = 'diterima'))) x(aksi, label, tampil) where tampil loop
    v_pesan := null;
    begin
      update pengajuan_mahasiswa set token_hash = h where id = p.id;
      if a.aksi = 'kirim' then perform mhs_kirim(t); else perform mhs_kirim_selesai(t); end if;
      raise exception '__pratinjau_lolos__';
    exception when others then
      v_pesan := case when sqlerrm = '__pratinjau_lolos__' then null else sqlerrm end;
    end;
    v_periksa := v_periksa || jsonb_build_object('aksi', a.aksi, 'label', a.label, 'lolos', v_pesan is null, 'pesan', v_pesan);
  end loop;

  return jsonb_build_object('lihat', v_lihat, 'periksa', v_periksa);
end;
$$;

CREATE FUNCTION public.mhs_rapikan(p_jenis text, p_data jsonb) RETURNS jsonb
    LANGUAGE plpgsql STABLE
    SET search_path TO 'public'
    AS $$
declare out jsonb := mhs_rapikan_257(p_jenis, p_data); v text;
begin
  if p_jenis <> 'lomba' then return out; end if;
  -- 270: nama pembimbing dari luar, batas sama dengan KP (217): dipangkas 120 huruf, minimal 3 huruf.
  v := left(btrim(coalesce(p_data ->> 'pembimbing_lain', '')), 120);
  return case when length(v) >= 3 then out || jsonb_build_object('pembimbing_lain', v) else out end;
end;
$$;

CREATE FUNCTION public.mhs_rapikan_219(p_jenis text, p_data jsonb) RETURNS jsonb
    LANGUAGE plpgsql STABLE
    SET search_path TO 'public'
    AS $_$
declare
  k text; v jsonb; out jsonb := '{}'::jsonb;
  boleh text[] := case p_jenis
    when 'kp' then array['instansi', 'alamat_instansi', 'bidang_kerja', 'rencana_mulai', 'rencana_selesai', 'kontak_instansi', 'program', 'susulan', 'pembimbing_lain']   -- 217
    when 'surat' then array['jenis_surat', 'keperluan', 'tujuan_surat', 'alamat_tujuan', 'judul_penelitian', 'lokasi', 'waktu_pelaksanaan']
    when 'ta' then array['tahap_ta', 'judul', 'pembimbing_2', 'tampil_nama', 'kk_ta', 'kemiripan_persen', 'metopen',   -- 185
                         'kurikulum_ta', 'mk_pilihan_ta',   -- 196
                         'pembimbing_2_lain',   -- 217
                         'pembimbing_2_instansi', 'pembimbing_2_jabatan']   -- 218
    when 'luaran' then array['kategori', 'judul', 'tahun', 'bulan', 'anggota', 'bersama_dosen', 'jenis_pub', 'tingkat', 'indeksasi',
                             'terbitan', 'doi_url', 'jenis_luaran', 'nomor', 'status_hki', 'tkt']
    -- 122: yudisium = judul TA dan catatan untuk admin (keduanya opsional).
    when 'yudisium' then array['judul', 'catatan']
    -- 144: kabar kegiatan (kolom kabar_kegiatan, patch 81).
    when 'kabar' then array['judul', 'tanggal', 'jenis_kegiatan', 'tempat', 'ringkasan', 'tautan']
    else array['nama_kegiatan', 'penyelenggara', 'tingkat', 'bidang', 'capaian', 'tanggal', 'anggota', 'tampil_nama', 'cerita'] end;
begin
  for k, v in select * from jsonb_each(coalesce(p_data, '{}'::jsonb)) loop
    continue when not (k = any(boleh));
    if k = 'anggota' then
      if jsonb_typeof(v) = 'array' then
        out := out || jsonb_build_object(k, (select coalesce(jsonb_agg(jsonb_build_object(
                 'nim', left(btrim(coalesce(x ->> 'nim', '')), 15), 'nama', left(btrim(coalesce(x ->> 'nama', '')), 120))), '[]'::jsonb)
               from (select x from jsonb_array_elements(v) x where btrim(coalesce(x ->> 'nama', '')) <> '' limit 10) a));
      end if;
    elsif k = 'mk_pilihan_ta' then
      -- 196: paling banyak 2 kode MK berbeda (huruf/angka, 2-12).
      if jsonb_typeof(v) = 'array' then
        out := out || jsonb_build_object(k, (select coalesce(jsonb_agg(x), '[]'::jsonb) from (
                 select distinct btrim(e #>> '{}') x from jsonb_array_elements(v) e
                  where btrim(coalesce(e #>> '{}', '')) ~ '^[A-Za-z0-9]{2,12}$' limit 2) s));
      end if;
    elsif k in ('tampil_nama', 'bersama_dosen', 'metopen') then
      out := out || jsonb_build_object(k, coalesce((v #>> '{}')::boolean, false));
    else
      out := out || jsonb_build_object(k, left(btrim(coalesce(v #>> '{}', '')),
               -- 144: batas kabar = batas kolom kabar_kegiatan (ringkasan 1200, judul dan tempat 200).
               case when p_jenis = 'kabar' and k = 'ringkasan' then 1200 when p_jenis = 'kabar' and k in ('judul', 'tempat') then 200
                    when k in ('pembimbing_lain', 'pembimbing_2_lain', 'pembimbing_2_instansi', 'pembimbing_2_jabatan') then 120   -- 217, 218
                    when k in ('cerita', 'keperluan', 'catatan') then 600 when k = 'judul' then 400 else 300 end));
    end if;
  end loop;
  -- 217: nama pembimbing yang diketik minimal 3 huruf; pembimbing 2 lain hanya bila pembimbing 2 tidak dipilih dari daftar.
  foreach k in array array['pembimbing_lain', 'pembimbing_2_lain'] loop
    if length(coalesce(out ->> k, '')) < 3 then out := out - k; end if;
  end loop;
  if coalesce(out ->> 'pembimbing_2', '') <> '' then out := out - 'pembimbing_2_lain'; end if;
  -- 218: instansi dan jabatan hanya menyertai pembimbing 2 yang diketik.
  if coalesce(out ->> 'pembimbing_2_lain', '') = '' then out := out - 'pembimbing_2_instansi' - 'pembimbing_2_jabatan'; end if;
  if coalesce(out ->> 'pembimbing_2_instansi', '') = '' then out := out - 'pembimbing_2_instansi'; end if;
  if coalesce(out ->> 'pembimbing_2_jabatan', '') = '' then out := out - 'pembimbing_2_jabatan'; end if;
  if p_jenis = 'lomba' then
    if coalesce(out ->> 'tingkat', '') not in ('', 'internasional', 'nasional', 'wilayah_lokal') then
      raise exception 'Tingkat lomba tidak dikenal.'; end if;
    if coalesce(out ->> 'bidang', '') not in ('', 'akademik', 'non_akademik') then
      raise exception 'Bidang lomba tidak dikenal.'; end if;
  end if;
  if p_jenis = 'kp' and coalesce(out ->> 'program', '') not in ('', 'kp', 'magang') then
    raise exception 'Program KP tidak dikenal (kp atau magang).'; end if;
  -- 107: hanya 'selesai' (lapor selesai KP); nilai lama 'berjalan' dibuang (pengajuan KP biasa).
  if p_jenis = 'kp' and out ->> 'susulan' = 'berjalan' then out := out - 'susulan'; end if;
  if p_jenis = 'kp' and coalesce(out ->> 'susulan', '') not in ('', 'selesai') then
    raise exception 'Keadaan KP tidak dikenal (hanya selesai).'; end if;
  if p_jenis = 'surat' and coalesce(out ->> 'jenis_surat', '') not in ('', 'aktif_kuliah', 'izin_penelitian', 'rekomendasi') then
    raise exception 'Jenis surat tidak dikenal.'; end if;
  if p_jenis = 'ta' then
    if coalesce(out ->> 'tahap_ta', '') not in ('', 'penetapan_pembimbing', 'seminar_proposal', 'seminar_kemajuan', 'sidang_akhir') then
      raise exception 'Tahap TA tidak dikenal.'; end if;
    -- 110: kelompok keahlian topik TA (kode KK, config.yaml public_site.expertise_groups).
    if coalesce(out ->> 'kk_ta', '') !~ '^([A-Z0-9]{2,12})?$' then raise exception 'Kelompok keahlian TA tidak dikenal.'; end if;
    -- 196: kurikulum mahasiswa (K21 atau K26) dan 2 MK pilihan; hanya untuk pengajuan pembimbing TA.
    if coalesce(out ->> 'kurikulum_ta', '') not in ('', 'K21', 'K26') then raise exception 'Kurikulum tidak dikenal (K21 atau K26).'; end if;
    if coalesce(out ->> 'tahap_ta', '') <> 'penetapan_pembimbing' then out := out - 'kurikulum_ta' - 'mk_pilihan_ta';
    elsif coalesce(out ->> 'kurikulum_ta', '') <> 'K26' then out := out - 'mk_pilihan_ta'; end if;
    if coalesce(out ->> 'pembimbing_2', '') <> ''
       and not exists (select 1 from pembimbing_pilihan() x where x.id::text = out ->> 'pembimbing_2') then
      raise exception 'Pilih pembimbing 2 dari daftar.'; end if;
    -- 185: persen kemiripan hanya untuk sidang akhir (0-100, koma atau titik, 2 desimal); metopen hanya untuk seminar proposal.
    if coalesce(out ->> 'tahap_ta', '') <> 'sidang_akhir' or coalesce(out ->> 'kemiripan_persen', '') = '' then
      out := out - 'kemiripan_persen';
    else
      out := jsonb_set(out, '{kemiripan_persen}', to_jsonb(replace(out ->> 'kemiripan_persen', ',', '.')));
      if (out ->> 'kemiripan_persen') !~ '^\d{1,3}(\.\d{1,2})?$' or (out ->> 'kemiripan_persen')::numeric > 100 then
        raise exception 'Persen kemiripan harus angka 0 sampai 100.'; end if;
    end if;
    if coalesce(out ->> 'tahap_ta', '') <> 'seminar_proposal' or not coalesce((out ->> 'metopen')::boolean, false) then
      out := out - 'metopen'; end if;
  end if;
  if p_jenis = 'luaran' then
    if coalesce(out ->> 'kategori', '') not in ('', 'publikasi', 'luaran') then raise exception 'Kategori tidak dikenal.'; end if;
    if coalesce(out ->> 'jenis_pub', '') not in ('', 'jurnal', 'prosiding', 'buku', 'lainnya') then raise exception 'Jenis publikasi tidak dikenal.'; end if;
    if coalesce(out ->> 'tingkat', '') not in ('', 'internasional', 'nasional', 'wilayah') then raise exception 'Tingkat tidak dikenal.'; end if;
    if coalesce(out ->> 'indeksasi', '') not in ('', 'scopus', 'wos', 'bereputasi', 'sinta', 'tidak_terindeks') then
      raise exception 'Indeksasi tidak dikenal.'; end if;
    if coalesce(out ->> 'jenis_luaran', '') not in ('', 'paten', 'paten_sederhana', 'hak_cipta', 'desain_industri', 'merek', 'ttg',
                                                   'produk', 'buku_isbn', 'book_chapter') then raise exception 'Jenis luaran tidak dikenal.'; end if;
    if coalesce(out ->> 'status_hki', '') not in ('', 'registered', 'granted', 'komersial') then raise exception 'Status paten tidak dikenal.'; end if;
    if coalesce(out ->> 'tkt', '') !~ '^([1-9])?$' then raise exception 'TKT harus 1-9.'; end if;
    if coalesce(out ->> 'tahun', '') !~ '^(\d{4})?$' then raise exception 'Tahun harus 4 angka.'; end if;
    if coalesce(out ->> 'bulan', '') !~ '^([1-9]|1[0-2])?$' then raise exception 'Bulan harus 1-12.'; end if;
    if coalesce(out ->> 'doi_url', '') <> '' and (out ->> 'doi_url') !~* '^https?://\S+$' then
      raise exception 'DOI/URL harus diawali https://'; end if;
  end if;
  -- 144: jenis kegiatan = kabar_kegiatan_jenis_check (patch 81; 'penelitian' dari patch 92 khusus dosen).
  if p_jenis = 'kabar' then
    if coalesce(out ->> 'jenis_kegiatan', '') not in ('', 'kuliah_tamu', 'kunjungan_lapangan', 'seminar', 'pengabdian', 'kerja_praktik',
                                                     'kompetisi', 'kerja_sama', 'lainnya') then
      raise exception 'Jenis kegiatan tidak dikenal.'; end if;
    if coalesce(out ->> 'tautan', '') <> '' and (out ->> 'tautan') !~* '^https?://\S+$' then
      raise exception 'Tautan harus diawali https://'; end if;
  end if;
  foreach k in array array['tanggal', 'rencana_mulai', 'rencana_selesai'] loop
    if coalesce(out ->> k, '') <> '' and (out ->> k) !~ '^\d{4}-\d{2}-\d{2}$' then
      raise exception 'Tanggal harus berbentuk YYYY-MM-DD.'; end if;
  end loop;
  return out;
end;
$_$;

CREATE FUNCTION public.mhs_rapikan_231(p_jenis text, p_data jsonb) RETURNS jsonb
    LANGUAGE plpgsql STABLE
    SET search_path TO 'public'
    AS $_$
declare out jsonb := '{}'::jsonb; k text; v jsonb;
        boleh text[] := case p_jenis when 'cuti' then array['semester_cuti', 'ta_cuti', 'alasan', 'angkatan']
                                     when 'undur_diri' then array['semester_mulai', 'ta_mulai', 'alasan'] end;
begin
  if boleh is null then return mhs_rapikan_219(p_jenis, p_data); end if;
  for k, v in select * from jsonb_each(coalesce(p_data, '{}'::jsonb)) loop
    continue when not (k = any(boleh));
    out := out || jsonb_build_object(k, left(btrim(coalesce(v #>> '{}', '')), case when k = 'alasan' then 1500 else 20 end));
  end loop;
  if coalesce(out ->> 'semester_cuti', out ->> 'semester_mulai', '') not in ('', 'Ganjil', 'Genap') then
    raise exception 'Semester harus Ganjil atau Genap.'; end if;
  if coalesce(out ->> 'ta_cuti', out ->> 'ta_mulai', '') !~ '^(\d{4}/\d{4})?$' then
    raise exception 'Tahun akademik ditulis seperti 2026/2027.'; end if;
  if coalesce(out ->> 'angkatan', '') !~ '^(\d{4})?$' then raise exception 'Angkatan ditulis 4 angka, mis. 2023.'; end if;
  return out;
end;
$_$;

CREATE FUNCTION public.mhs_rapikan_257(p_jenis text, p_data jsonb) RETURNS jsonb
    LANGUAGE plpgsql STABLE
    SET search_path TO 'public'
    AS $_$
declare out jsonb := mhs_rapikan_231(p_jenis, p_data); v text;
begin
  if p_jenis <> 'yudisium' then return out; end if;
  v := btrim(coalesce(p_data ->> 'periode_id', ''));
  if v = '' then raise exception 'Pilih periode yudisium.'; end if;
  if v !~ '^[0-9]{1,12}$' or not exists (select 1 from yudisium_periode y where y.id = v::bigint and y.aktif
                                           and y.tutup >= (now() at time zone 'Asia/Jakarta')::date) then
    raise exception 'Periode yudisium itu tidak sedang dibuka; pilih periode lain.'; end if;
  return out || jsonb_build_object('periode_id', v::bigint);
end;
$_$;

CREATE FUNCTION public.mhs_rapikan_selesai(p_data jsonb) RETURNS jsonb
    LANGUAGE plpgsql IMMUTABLE
    SET search_path TO 'public'
    AS $_$
declare k text; v jsonb; out jsonb := '{}'::jsonb;
  boleh text[] := array['tanggal_mulai', 'tanggal_selesai', 'pembimbing_lapangan', 'jabatan_lapangan', 'kontak_lapangan',
                        'divisi', 'ringkasan'];
begin
  for k, v in select * from jsonb_each(coalesce(p_data, '{}'::jsonb)) loop
    continue when not (k = any(boleh));
    out := out || jsonb_build_object(k, left(btrim(coalesce(v #>> '{}', '')), case when k = 'ringkasan' then 3000 else 300 end));
  end loop;
  foreach k in array array['tanggal_mulai', 'tanggal_selesai'] loop
    if coalesce(out ->> k, '') <> '' and (out ->> k) !~ '^\d{4}-\d{2}-\d{2}$' then
      raise exception 'Tanggal harus berbentuk YYYY-MM-DD.'; end if;
  end loop;
  if coalesce(out ->> 'tanggal_mulai', '') <> '' and coalesce(out ->> 'tanggal_selesai', '') <> ''
     and (out ->> 'tanggal_selesai') < (out ->> 'tanggal_mulai') then
    raise exception 'Tanggal selesai tidak boleh sebelum tanggal mulai.'; end if;
  return out;
end;
$_$;

CREATE FUNCTION public.mhs_ta_lanjut(p_token text, p_tahap text) RETURNS text
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare s pengajuan_mahasiswa; pen pengajuan_mahasiswa; v_lama bigint; v_token text; v_id bigint;
begin
  s := mhs_cari(p_token);
  if s.id is null then raise exception 'Tautan tidak berlaku. Minta tautan baru di halaman pengajuan.'; end if;
  if p_tahap is null or p_tahap not in ('seminar_proposal', 'seminar_kemajuan', 'sidang_akhir') then
    raise exception 'Tahap TA tidak dikenal.'; end if;
  select * into pen from pengajuan_mahasiswa o
   where o.jenis = 'ta' and upper(btrim(o.nim)) = upper(btrim(s.nim)) and o.data ->> 'tahap_ta' = 'penetapan_pembimbing'
     and o.status = 'disetujui'
   order by o.diperbarui desc, o.id desc limit 1;
  if pen.id is null then raise exception 'Pembimbing TA Anda belum ditetapkan; ajukan pembimbing TA dulu dan tunggu disetujui.'; end if;
  -- Sudah ada pengajuan tahap ini yang masih berjalan: buka yang itu (mhs_tautan_lain memeriksa NIM yang sama).
  select o.id into v_lama from pengajuan_mahasiswa o
   where o.jenis = 'ta' and upper(btrim(o.nim)) = upper(btrim(s.nim)) and o.data ->> 'tahap_ta' = p_tahap
     and o.status in ('draf', 'dikembalikan', 'pembimbing', 'admin')
   order by o.dibuat desc, o.id desc limit 1;
  if v_lama is not null then return mhs_tautan_lain(p_token, v_lama); end if;
  if (select count(*) from pengajuan_mahasiswa where upper(btrim(nim)) = upper(btrim(s.nim)) and dibuat > now() - interval '24 hours') >= 5 then
    raise exception 'NIM ini sudah membuat 5 pengajuan dalam 24 jam. Coba lagi besok.'; end if;
  v_token := mhs_token_baru();
  insert into pengajuan_mahasiswa (jenis, nim, nama, email, pembimbing_id, data, token_hash)
  values ('ta', btrim(pen.nim), btrim(pen.nama), lower(btrim(pen.email)), pen.pembimbing_id,
          mhs_rapikan('ta', jsonb_strip_nulls(jsonb_build_object('tahap_ta', p_tahap, 'judul', pen.data ->> 'judul',
            'kk_ta', pen.data ->> 'kk_ta', 'pembimbing_2', pen.data ->> 'pembimbing_2',
            'pembimbing_2_lain', pen.data ->> 'pembimbing_2_lain', 'pembimbing_2_instansi', pen.data ->> 'pembimbing_2_instansi',
            'pembimbing_2_jabatan', pen.data ->> 'pembimbing_2_jabatan'))),
          encode(extensions.digest(v_token, 'sha256'), 'hex'))
  returning id into v_id;
  insert into pengajuan_riwayat (pengajuan_id, status, oleh, catatan)
  values (v_id, 'draf', 'mahasiswa', 'Dibuat dari tautan pengajuan TA (pembimbing dan judul dari penetapan pembimbing).');
  return v_token;
end;
$$;

CREATE FUNCTION public.mhs_tanda_terima(p_kunci text, p_token text) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare p pengajuan_mahasiswa; v_kirim timestamptz;
begin
  if not mhs_kunci_sah(p_kunci) then raise exception 'Kunci layanan salah.'; end if;
  p := mhs_cari(p_token);
  if p.id is null then raise exception 'Tautan tidak berlaku. Minta tautan baru di halaman pengajuan.'; end if;
  if p.jenis <> 'ta' or p.status not in ('pembimbing', 'admin') then return null; end if;
  select max(r.waktu) into v_kirim from pengajuan_riwayat r
   where r.pengajuan_id = p.id and r.oleh = 'mahasiswa' and r.status in ('pembimbing', 'admin');
  if v_kirim is null or (p.tanda_terima is not null and p.tanda_terima >= v_kirim) then return null; end if;
  update pengajuan_mahasiswa set tanda_terima = now() where id = p.id;
  return jsonb_build_object('id', p.id, 'nim', p.nim, 'nama', p.nama, 'email', p.email, 'status', p.status,
    'tahap_ta', p.data ->> 'tahap_ta', 'judul', p.data ->> 'judul', 'dikirim', v_kirim,
    'pembimbing', (select string_agg(d.nama, ', ' order by d.nama) from dosen d
                    where d.id in (p.pembimbing_id, nullif(p.data ->> 'pembimbing_2', '')::uuid)));
end;
$$;

CREATE FUNCTION public.mhs_tautan_berkas(p_token text, p_jenis text, p_nama text, p_url text) RETURNS bigint
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
begin
  perform yud_cek_bukan_form(p_token, p_jenis);
  return mhs_tautan_berkas_258(p_token, p_jenis, p_nama, p_url);
end;
$$;

CREATE FUNCTION public.mhs_tautan_berkas_258(p_token text, p_jenis text, p_nama text, p_url text) RETURNS bigint
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $_$
declare p pengajuan_mahasiswa; v_id bigint; v_url text := btrim(coalesce(p_url, ''));
begin
  p := mhs_cari(p_token);
  if p.id is null then raise exception 'Tautan tidak berlaku.'; end if;
  if p.jenis <> 'yudisium' then raise exception 'Tautan berkas hanya untuk berkas yudisium.'; end if;
  if not mhs_boleh_berkas(p) then raise exception '%', yudisium_pesan_tutup(p); end if;
  if not mhs_jenis_berkas_sah(p, p_jenis) then raise exception 'Jenis berkas tidak dikenal untuk pengajuan ini.'; end if;
  if length(v_url) > 500 or v_url !~ '^https://(drive|docs)\.google\.com/\S+$' then
    raise exception 'Tempelkan tautan Google Drive (diawali https://drive.google.com/ atau https://docs.google.com/).'; end if;
  perform yudisium_cek_ganti(p, p_jenis);
  if (select count(*) from pengajuan_berkas b where b.pengajuan_id = p.id
        and not (p_jenis <> 'yud_bukti_tambahan' and b.jenis = p_jenis)) >= 40 then
    raise exception 'Paling banyak 40 berkas per pengajuan.'; end if;
  insert into pengajuan_berkas (pengajuan_id, jenis, nama, url, tautan)
  values (p.id, p_jenis, left(coalesce(nullif(btrim(p_nama), ''), 'Tautan Google Drive'), 200), v_url, true)
  returning id into v_id;
  update pengajuan_mahasiswa set diperbarui = now() where id = p.id;
  perform yudisium_sesudah_unggah(p, p_jenis, v_id);
  return v_id;
end;
$_$;

CREATE FUNCTION public.mhs_tautan_id(p_kunci text, p_id bigint) RETURNS text
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare t text := mhs_token_baru();
begin
  if not mhs_kunci_sah(p_kunci) then raise exception 'Kunci layanan salah.'; end if;
  update pengajuan_mahasiswa set token_hash = encode(extensions.digest(t, 'sha256'), 'hex'), tautan_dikirim = now()
   where id = p_id;
  if not found then raise exception 'Pengajuan tidak ditemukan.'; end if;
  return t;
end;
$$;

CREATE FUNCTION public.mhs_tautan_lain(p_token text, p_id bigint) RETURNS text
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare s pengajuan_mahasiswa; v_id bigint; t text;
begin
  s := mhs_cari(p_token);
  if s.id is null then raise exception 'Tautan tidak berlaku. Minta tautan baru di halaman pengajuan.'; end if;
  select o.id into v_id from pengajuan_mahasiswa o where o.id = p_id and upper(btrim(o.nim)) = upper(btrim(s.nim));
  if v_id is null then raise exception 'Pengajuan tidak ditemukan.'; end if;
  if v_id = s.id then return p_token; end if;
  t := mhs_token_baru();
  delete from pengajuan_token_lain where pengajuan_id = v_id and asal_id = s.id;
  delete from pengajuan_token_lain where dibuat < now() - interval '180 days';
  insert into pengajuan_token_lain (token_hash, pengajuan_id, asal_id)
    values (encode(extensions.digest(t, 'sha256'), 'hex'), v_id, s.id);
  return t;
end;
$$;

CREATE FUNCTION public.mhs_tautan_ulang(p_kunci text, p_nim text) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare r record; t text; out jsonb := '[]'::jsonb;
begin
  if not mhs_kunci_sah(p_kunci) then raise exception 'Kunci layanan salah.'; end if;
  if exists (select 1 from pengajuan_mahasiswa where nim = btrim(p_nim) and tautan_dikirim > now() - interval '10 minutes') then
    raise exception 'Tautan baru saja dikirim. Periksa email kampus Anda atau coba lagi 10 menit lagi.'; end if;
  for r in select id, jenis, email, data from pengajuan_mahasiswa
            where nim = btrim(p_nim) and dibuat > now() - interval '2 years' order by id desc limit 10 loop
    t := mhs_token_baru();
    update pengajuan_mahasiswa set token_hash = encode(extensions.digest(t, 'sha256'), 'hex'), tautan_dikirim = now()
     where id = r.id;
    out := out || jsonb_build_object('id', r.id, 'jenis', r.jenis, 'email', r.email, 'token', t, 'judul', mhs_judul(r.jenis, r.data));
  end loop;
  return out;
end;
$$;

CREATE FUNCTION public.mhs_terima_instansi(p_token text, p_mulai text) RETURNS text
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $_$
declare p pengajuan_mahasiswa; v_mulai text := btrim(coalesce(p_mulai, ''));
begin
  p := mhs_cari(p_token);
  if p.id is null then raise exception 'Tautan tidak berlaku.'; end if;
  if p.jenis <> 'kp' or p.tahap <> 'pengajuan' or p.status <> 'disetujui' then
    raise exception 'Hanya untuk pengajuan KP yang surat pengantarnya sudah terbit.'; end if;
  if v_mulai !~ '^\d{4}-\d{2}-\d{2}$' then raise exception 'Isi tanggal mulai KP.'; end if;
  if not exists (select 1 from pengajuan_berkas where pengajuan_id = p.id and jenis = 'surat_balasan') then
    raise exception 'Unggah surat balasan (penerimaan) dari instansi dulu.'; end if;
  update pengajuan_mahasiswa set diperbarui = now(),
         data = data || jsonb_build_object('jawaban_instansi', 'diterima', 'tanggal_mulai', v_mulai,
                                           'tanggal_jawaban', to_char(now() at time zone 'Asia/Jakarta', 'YYYY-MM-DD'))
   where id = p.id;
  insert into pengajuan_riwayat (pengajuan_id, status, oleh, catatan, tahap)
  values (p.id, 'disetujui', 'mahasiswa', left('Diterima instansi ' || coalesce(p.data ->> 'instansi', '') || '; mulai KP ' || v_mulai || '.', 600),
          'pengajuan');
  return 'diterima';
end;
$_$;

CREATE FUNCTION public.mhs_tingkat_kabar(p public.pengajuan_mahasiswa) RETURNS integer
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  select case when p.pemeriksa_dikabari is null then 0
              when p.pemeriksa_dikabari = mhs_kunci_tahap(p) or p.pemeriksa_dikabari = mhs_kunci_tahap(p) || '#24' then 24
              when p.pemeriksa_dikabari = mhs_kunci_tahap(p) || '#1' then 1
              else 0 end
$$;

CREATE FUNCTION public.mhs_tingkat_tempo(p public.pengajuan_mahasiswa, p_jam1 integer, p_jam24 integer) RETURNS integer
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  select case when p.status not in ('pembimbing', 'admin') then 0
              when mhs_tingkat_kabar(p) < 24 and mhs_waktu_tahap(p) <= now() - make_interval(mins => greatest(p_jam24, 0)) then 24
              when mhs_tingkat_kabar(p) = 0 and mhs_waktu_tahap(p) <= now() - make_interval(mins => greatest(p_jam1, 0)) then 1
              else 0 end
$$;

CREATE FUNCTION public.mhs_token_baru() RETURNS text
    LANGUAGE sql
    SET search_path TO 'public'
    AS $$
  select encode(extensions.gen_random_bytes(24), 'hex')
$$;

CREATE FUNCTION public.mhs_tolak_instansi(p_token text, p_alasan text) RETURNS text
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare p pengajuan_mahasiswa; v_alasan text := left(btrim(coalesce(p_alasan, '')), 300); v_ins text;
begin
  p := mhs_cari(p_token);
  if p.id is null then raise exception 'Tautan tidak berlaku.'; end if;
  if p.jenis <> 'kp' or p.tahap <> 'pengajuan' or p.status <> 'disetujui' then
    raise exception 'Hanya untuk pengajuan KP yang surat pengantarnya sudah terbit.'; end if;
  if length(v_alasan) < 5 then raise exception 'Tulis alasan singkat penolakan dari instansi.'; end if;
  v_ins := coalesce(nullif(btrim(p.data ->> 'instansi'), ''), '(tanpa nama)');
  insert into kp_tolak_instansi (pengajuan_id, instansi, alasan) values (p.id, v_ins, v_alasan);
  update pengajuan_mahasiswa set status = 'ditolak', diperbarui = now(),
         data = data || jsonb_build_object('jawaban_instansi', 'ditolak', 'alasan_instansi', v_alasan,
                                           'tanggal_jawaban', to_char(now() at time zone 'Asia/Jakarta', 'YYYY-MM-DD'))
   where id = p.id;
  insert into pengajuan_riwayat (pengajuan_id, status, oleh, catatan, tahap)
  values (p.id, 'ditolak', 'mahasiswa', left('Ditolak instansi ' || v_ins || ': ' || v_alasan || '. Pengajuan ditutup; mahasiswa membuat pengajuan baru.', 600),
          'pengajuan');
  return 'ditolak';
end;
$$;

CREATE FUNCTION public.mhs_ubah(p_token text, p_nama text, p_pembimbing uuid, p_data jsonb) RETURNS text
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare p pengajuan_mahasiswa; v_simpan jsonb; r text;
begin
  p := mhs_cari(p_token);
  if p.jenis = 'yudisium' then
    v_simpan := jsonb_strip_nulls(jsonb_build_object('form', p.data -> 'form', 'ttd_mhs', p.data -> 'ttd_mhs',
                                                     'hapus_mk', p.data -> 'hapus_mk', 'fpi', p.data -> 'fpi',
                                                     'foto_hardcopy', p.data -> 'foto_hardcopy'));
  end if;
  r := mhs_ubah_258(p_token, p_nama, p_pembimbing, p_data);
  if v_simpan is not null and v_simpan <> '{}'::jsonb then
    update pengajuan_mahasiswa set data = coalesce(data, '{}'::jsonb) || v_simpan where id = p.id;
  end if;
  return r;
end;
$$;

CREATE FUNCTION public.mhs_ubah_258(p_token text, p_nama text, p_pembimbing uuid, p_data jsonb) RETURNS text
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare p pengajuan_mahasiswa; tanpa boolean;
begin
  p := mhs_cari(p_token);
  if p.id is null then raise exception 'Tautan tidak berlaku.'; end if;
  if p.tahap <> 'pengajuan' or p.status not in ('draf', 'dikembalikan') then
    raise exception 'Pengajuan sedang diperiksa atau sudah disetujui; isian tidak bisa diubah.'; end if;
  tanpa := p.jenis in ('surat', 'yudisium', 'cuti', 'undur_diri');   -- 231: dosen wali ditentukan sistem saat dikirim
  -- 219: dosen pembimbing KP yang sudah ditetapkan koordinator KP/admin (kp_tetapkan_pembimbing) tidak diganti dari formulir.
  if p.jenis = 'kp' and p.pembimbing_id is not null and p_pembimbing is distinct from p.pembimbing_id
     and exists (select 1 from pengajuan_riwayat r where r.pengajuan_id = p.id and r.catatan like 'Dosen pembimbing ditetapkan:%') then
    raise exception 'Dosen pembimbing KP sudah ditetapkan koordinator KP; hubungi koordinator KP bila perlu diganti.'; end if;
  if not tanpa then perform mhs_pembimbing_cek(p.jenis, p_pembimbing, mhs_rapikan(p.jenis, p_data), p.pembimbing_id, p.data ->> 'pembimbing_2'); end if;
  update pengajuan_mahasiswa set nama = btrim(p_nama), pembimbing_id = case when tanpa then null else p_pembimbing end,
         data = case when p_pembimbing is null then mhs_rapikan(p.jenis, p_data) else mhs_rapikan(p.jenis, p_data) - 'pembimbing_lain' end, diperbarui = now() where id = p.id;
  return 'ok';
end;
$$;

CREATE FUNCTION public.mhs_ubah_selesai(p_token text, p_data jsonb) RETURNS text
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare p pengajuan_mahasiswa;
begin
  p := mhs_cari(p_token);
  if p.id is null then raise exception 'Tautan tidak berlaku.'; end if;
  if not mhs_jendela_selesai(p) then raise exception 'Laporan selesai KP belum bisa atau tidak bisa diubah sekarang.'; end if;
  update pengajuan_mahasiswa set data_selesai = mhs_rapikan_selesai(p_data), diperbarui = now() where id = p.id;
  return 'ok';
end;
$$;

CREATE FUNCTION public.mhs_waktu_tahap(p public.pengajuan_mahasiswa) RETURNS timestamp with time zone
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  select coalesce((select r.waktu from pengajuan_riwayat r where r.pengajuan_id = p.id and r.status = p.status order by r.id desc limit 1),
                  p.diperbarui)
$$;

CREATE FUNCTION public.mhs_yud_form_simpan(p_token text, p_form jsonb, p_ttd text DEFAULT NULL::text) RETURNS text
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $_$
declare p pengajuan_mahasiswa; k text; v text; n int; f jsonb := '{}'::jsonb;
  batas jsonb := '{"nama_ijazah":120,"tempat_lahir":80,"tanggal_lahir":10,"judul":600,"judul_en":600,"tempat_penelitian":200,
                   "pembimbing_1":150,"pembimbing_2":150,"penguji_1":150,"penguji_2":150,"tanggal_sidang":10,"nilai_sidang":3,
                   "tahun_masuk":4,"lama_studi":2}';
begin
  p := mhs_cari(p_token);
  if p.id is null or p.jenis <> 'yudisium' then raise exception 'Tautan tidak berlaku.'; end if;
  if p.status not in ('draf', 'admin', 'dikembalikan') then raise exception '%', yudisium_pesan_tutup(p); end if;
  if exists (select 1 from pengajuan_berkas b where b.pengajuan_id = p.id and b.jenis = 'yud_form_pendaftaran'
               and b.periksa = 'benar' and b.url is not null) then
    raise exception 'Form pendaftaran sudah dibuat dan benar; isiannya tidak bisa diubah lagi.'; end if;
  for k, n in select key, value::int from jsonb_each_text(batas) loop
    v := left(btrim(coalesce(p_form ->> k, '')), n);
    if k in ('tanggal_lahir', 'tanggal_sidang') and v <> '' and v !~ '^\d{4}-\d{2}-\d{2}$' then raise exception 'Tanggal ditulis TTTT-BB-HH.'; end if;
    if k = 'tahun_masuk' and v <> '' and v !~ '^\d{4}$' then raise exception 'Tahun masuk ditulis 4 angka.'; end if;
    if k = 'lama_studi' and v <> '' and v !~ '^\d{1,2}$' then raise exception 'Lama studi ditulis dalam angka semester.'; end if;
    f := f || jsonb_build_object(k, v);
  end loop;
  if p_ttd is not null and (p_ttd !~ '^data:image/(png|jpeg);base64,[A-Za-z0-9+/=]+$' or length(p_ttd) > 200000) then
    raise exception 'Spesimen tanda tangan harus gambar PNG/JPG, paling besar ±150 KB.'; end if;
  update pengajuan_mahasiswa
     set data = coalesce(data, '{}'::jsonb) || jsonb_build_object('form', f)
                || case when p_ttd is null then '{}'::jsonb else jsonb_build_object('ttd_mhs', p_ttd) end,
         diperbarui = now()
   where id = p.id;
  return 'ok';
end;
$_$;

CREATE FUNCTION public.mhs_yud_fpi(p_token text, p_judul text) RETURNS text
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $_$
declare p pengajuan_mahasiswa; t pengajuan_mahasiswa; h jsonb; v_pb2 uuid; v_judul text := btrim(coalesce(p_judul, ''));
begin
  p := mhs_cari(p_token);
  if p.id is null or p.jenis <> 'yudisium' then raise exception 'Tautan tidak berlaku.'; end if;
  if p.status not in ('draf', 'admin', 'dikembalikan') then raise exception '%', yudisium_pesan_tutup(p); end if;
  h := p.data -> 'fpi';
  if h ? 'sah_pb1' or h ? 'sah_pb2' then
    raise exception 'Form draft publikasi sedang/sudah disetujui pembimbing; hubungi admin prodi bila perlu diubah.'; end if;
  if p_judul is null then
    update pengajuan_mahasiswa set data = data - 'fpi', diperbarui = now() where id = p.id;
    return 'batal';
  end if;
  if length(v_judul) not between 5 and 400 then raise exception 'Tulis judul publikasi (5–400 huruf).'; end if;
  if not exists (select 1 from pengajuan_berkas b where b.pengajuan_id = p.id and b.jenis = 'yud_artikel' and b.url is not null
                   and b.periksa is distinct from 'ditolak') then
    raise exception 'Unggah draft publikasi Anda dulu pada butir Artikel Ilmiah; pembimbing memeriksanya sebelum menyetujui.'; end if;
  t := yud_ta_terakhir(p.nim);
  if t.id is null then raise exception 'Pembimbing TA Anda belum tercatat di prodi (pengajuan pembimbing TA); hubungi admin prodi.'; end if;
  v_pb2 := case when coalesce(t.data ->> 'pembimbing_2', '') ~ '^[0-9a-f-]{36}$' then (t.data ->> 'pembimbing_2')::uuid end;
  if v_pb2 is not null and not exists (select 1 from dosen where id = v_pb2) then v_pb2 := null; end if;
  update pengajuan_mahasiswa set data = coalesce(data, '{}'::jsonb) || jsonb_build_object('fpi', jsonb_strip_nulls(jsonb_build_object(
      'judul_publikasi', v_judul, 'judul_ta', coalesce(nullif(p.data #>> '{form,judul}', ''), t.data ->> 'judul'),
      'pb1_id', t.pembimbing_id, 'pb2_id', v_pb2, 'diajukan', now()))),
      diperbarui = now()
   where id = p.id;
  insert into pengajuan_riwayat (pengajuan_id, status, oleh, tahap, catatan)
  values (p.id, p.status, 'mahasiswa', 'pengajuan', 'Form pengumpulan draft publikasi diajukan ke dosen pembimbing.');
  return 'ok';
end;
$_$;

CREATE FUNCTION public.mhs_yud_hapus_mk(p_token text, p_isi jsonb) RETURNS text
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $_$
declare p pengajuan_mahasiswa; h jsonb; v_wali uuid; mk jsonb := '[]'::jsonb; x jsonb; k text;
begin
  p := mhs_cari(p_token);
  if p.id is null or p.jenis <> 'yudisium' then raise exception 'Tautan tidak berlaku.'; end if;
  if p.status not in ('draf', 'admin', 'dikembalikan') then raise exception '%', yudisium_pesan_tutup(p); end if;
  h := p.data -> 'hapus_mk';
  if h ? 'sah_wali' or h ? 'sah_kaprodi' then
    raise exception 'Form penghapusan MK sedang/sudah disetujui; hubungi admin prodi bila perlu diubah.'; end if;
  if p_isi is null then   -- dibatalkan mahasiswa sebelum disetujui
    update pengajuan_mahasiswa set data = data - 'hapus_mk', diperbarui = now() where id = p.id;
    return 'batal';
  end if;
  if coalesce(p.data ->> 'ttd_mhs', '') = '' then raise exception 'Simpan spesimen tanda tangan Anda dulu (bagian Form Pendaftaran Yudisium).'; end if;
  v_wali := mhs_dosen_wali(p.nim);
  if v_wali is null then raise exception 'Dosen wali Anda belum tercatat di prodi; hubungi admin prodi.'; end if;
  if jsonb_typeof(p_isi -> 'mk') <> 'array' or jsonb_array_length(p_isi -> 'mk') not between 1 and 15 then
    raise exception 'Isi 1–15 mata kuliah yang diajukan untuk dihapus.'; end if;
  for x in select * from jsonb_array_elements(p_isi -> 'mk') loop
    if btrim(coalesce(x ->> 'nama', '')) = '' or coalesce(x ->> 'sks', '') !~ '^[1-6]$' then
      raise exception 'Tiap mata kuliah perlu nama dan SKS (1–6).'; end if;
    mk := mk || jsonb_build_array(jsonb_build_object('kode', left(btrim(coalesce(x ->> 'kode', '')), 20),
      'nama', left(btrim(x ->> 'nama'), 150), 'semester', left(btrim(coalesce(x ->> 'semester', '')), 30),
      'sks', (x ->> 'sks')::int, 'nilai', left(btrim(coalesce(x ->> 'nilai', '')), 3)));
  end loop;
  foreach k in array array['sks_sebelum', 'sks_dihapus', 'sks_sesudah'] loop
    if coalesce(p_isi ->> k, '') !~ '^\d{1,3}$' then raise exception 'Jumlah SKS ditulis angka.'; end if;
  end loop;
  foreach k in array array['ipk_sebelum', 'ipk_sesudah'] loop
    if coalesce(p_isi ->> k, '') !~ '^[0-4]([.,]\d{1,2})?$' then raise exception 'IPK ditulis 0,00–4,00.'; end if;
  end loop;
  update pengajuan_mahasiswa set data = coalesce(data, '{}'::jsonb) || jsonb_build_object('hapus_mk', jsonb_build_object(
      'mk', mk, 'sks_sebelum', (p_isi ->> 'sks_sebelum')::int, 'sks_dihapus', (p_isi ->> 'sks_dihapus')::int,
      'sks_sesudah', (p_isi ->> 'sks_sesudah')::int, 'ipk_sebelum', replace(p_isi ->> 'ipk_sebelum', '.', ','),
      'ipk_sesudah', replace(p_isi ->> 'ipk_sesudah', '.', ','), 'wali_id', v_wali, 'diajukan', now())),
      diperbarui = now()
   where id = p.id;
  insert into pengajuan_riwayat (pengajuan_id, status, oleh, tahap, catatan)
  values (p.id, p.status, 'mahasiswa', 'pengajuan', 'Form penghapusan MK diajukan ke dosen wali.');
  return 'ok';
end;
$_$;

CREATE FUNCTION public.mhs_yud_isian_awal(p_token text) RETURNS jsonb
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $_$
declare p pengajuan_mahasiswa; t pengajuan_mahasiswa; j record; v_pb2 uuid; v_penguji text[];
begin
  p := mhs_cari(p_token);
  if p.id is null or p.jenis <> 'yudisium' then raise exception 'Tautan tidak berlaku.'; end if;
  t := yud_ta_terakhir(p.nim);
  v_pb2 := case when coalesce(t.data ->> 'pembimbing_2', '') ~ '^[0-9a-f-]{36}$' then (t.data ->> 'pembimbing_2')::uuid end;
  select tanggal, penguji into j from jadwal_ta where nim = p.nim and tahap = 'sidang_akhir' order by tanggal desc nulls last limit 1;
  v_penguji := coalesce((select s.ta_penguji from pengajuan_mahasiswa s where s.jenis = 'ta' and s.nim = p.nim
                           and s.data ->> 'tahap_ta' = 'sidang_akhir' and s.ta_penguji is not null order by s.dibuat desc limit 1), j.penguji);
  return jsonb_build_object(
    'nama', p.nama, 'nim', p.nim,
    'tahun_masuk', (select angkatan from mahasiswa where nim = p.nim),
    'judul', coalesce(nullif(t.data ->> 'judul', ''), p.data ->> 'judul'),
    'pembimbing_1', yud_nama_dosen(t.pembimbing_id), 'pembimbing_2', yud_nama_dosen(v_pb2),
    'penguji_1', (select coalesce(nullif(nama_gelar, ''), nama) from dosen where nidn = v_penguji[1]),
    'penguji_2', (select coalesce(nullif(nama_gelar, ''), nama) from dosen where nidn = v_penguji[2]),
    'tanggal_sidang', j.tanggal,
    'wali', yud_nama_dosen(mhs_dosen_wali(p.nim)));
end;
$_$;

CREATE FUNCTION public.mk_atur_pengampu(p_kurikulum text, p_kode text, p_nidn text[]) RETURNS void
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare x text; v_lama text;
begin
  if not (public.is_admin() or public.koordinator_aktif('kaprodi')) then
    raise exception 'Koordinator dan tim MK ditetapkan Kaprodi aktif atau admin prodi.'; end if;
  foreach x in array coalesce(p_nidn, '{}') loop
    if not exists (select 1 from public.dosen where nidn = x) then raise exception 'NIDN % bukan dosen terdaftar.', x; end if;
  end loop;
  select koordinator_nidn into v_lama from public.ref_mata_kuliah where kurikulum = p_kurikulum and kode = p_kode;
  update public.ref_mata_kuliah set pengampu = coalesce(p_nidn, '{}'),
         koordinator_nidn = case when v_lama = any(coalesce(p_nidn, '{}')) then v_lama else (coalesce(p_nidn, '{}'))[1] end,
         oleh = coalesce(auth.jwt() ->> 'email', oleh), diperbarui = now()
   where kurikulum = p_kurikulum and kode = p_kode;
  if not found then raise exception 'Mata kuliah tidak ditemukan.'; end if;
end $$;

CREATE FUNCTION public.mk_atur_tim(p_kurikulum text, p_kode text, p_koordinator text, p_tim text[]) RETURNS void
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare v_koor text := nullif(btrim(coalesce(p_koordinator, '')), ''); v_tim text[]; x text;
begin
  if not (public.is_admin() or public.koordinator_aktif('kaprodi')) then
    raise exception 'Koordinator dan tim MK ditetapkan Kaprodi aktif atau admin prodi.'; end if;
  v_tim := array(select distinct btrim(t) from unnest(coalesce(p_tim, '{}')) t where btrim(t) <> '' and btrim(t) <> coalesce(v_koor, ''));
  if v_koor is null and cardinality(v_tim) > 0 then raise exception 'Pilih koordinator MK lebih dulu.'; end if;
  foreach x in array (case when v_koor is null then v_tim else array_prepend(v_koor, v_tim) end) loop
    if not exists (select 1 from public.dosen where nidn = x) then raise exception 'NIDN % bukan dosen terdaftar.', x; end if;
  end loop;
  update public.ref_mata_kuliah
     set pengampu = case when v_koor is null then '{}' else array_prepend(v_koor, v_tim) end,
         koordinator_nidn = v_koor, oleh = coalesce(auth.jwt() ->> 'email', oleh), diperbarui = now()
   where kurikulum = p_kurikulum and kode = p_kode;
  if not found then raise exception 'Mata kuliah tidak ditemukan.'; end if;
end $$;

CREATE FUNCTION public.mk_boleh_saya() RETURNS TABLE(kurikulum text, kode_mk text)
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  select m.kurikulum, m.kode from public.ref_mata_kuliah m where public.boleh_mk(m.kurikulum, m.kode)
$$;

CREATE FUNCTION public.mk_simpan_rps(p_kurikulum text, p_kode text, p_url text, p_9_komponen boolean) RETURNS void
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $_$
begin
  if not public.boleh_susun_mk(p_kurikulum, p_kode) then
    raise exception 'RPS diisi koordinator mata kuliah ini, Kaprodi, atau admin prodi.'; end if;
  if coalesce(p_url, '') <> '' and p_url !~* '^https://\S+$' then raise exception 'Tautan RPS harus diawali https://'; end if;
  update public.ref_mata_kuliah
     set rps_url = nullif(btrim(coalesce(p_url, '')), ''), rps_ada = (nullif(btrim(coalesce(p_url, '')), '') is not null),
         rps_9_komponen = p_9_komponen, oleh = coalesce(auth.jwt() ->> 'email', oleh), diperbarui = now()
   where kurikulum = p_kurikulum and kode = p_kode;
  if not found then raise exception 'Mata kuliah tidak ditemukan.'; end if;
end $_$;

CREATE FUNCTION public.nama_instansi_kunci(p text) RETURNS text
    LANGUAGE sql IMMUTABLE
    SET search_path TO 'public'
    AS $$
  select lower(regexp_replace(regexp_replace(btrim(coalesce(p, '')), '[.,]', '', 'g'), '\s+', ' ', 'g'))
$$;

CREATE FUNCTION public.nidn_saya() RETURNS text
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  select d.nidn from public.dosen d where d.id = public.me()
$$;

CREATE FUNCTION public.nim_baku(t text) RETURNS text
    LANGUAGE sql IMMUTABLE
    AS $$ select regexp_replace(coalesce(t, ''), '[^0-9]', '', 'g') $$;

CREATE FUNCTION public.padanan_berubah() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  declare v_lama text := coalesce(new.kurikulum_lama, old.kurikulum_lama); s record;
  begin
    for s in update mk_padanan_sah set status = 'draf', usulan = null, diperbarui = now()
              where kurikulum_lama = v_lama and status <> 'draf' returning kurikulum_lama, kurikulum_baru, revisi loop
      perform padanan_catat(s.kurikulum_lama, s.kurikulum_baru, 'berubah', 'Padanan disunting; perlu disahkan dan ditetapkan lagi.', s.revisi);
    end loop;
    return null;
  end $$;

CREATE FUNCTION public.padanan_catat(p_lama text, p_baru text, p_aksi text, p_catatan text, p_revisi integer) RETURNS void
    LANGUAGE sql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
    insert into mk_padanan_sah_log (kurikulum_lama, kurikulum_baru, aksi, oleh_id, oleh_nama, catatan, revisi)
    values (p_lama, p_baru, p_aksi, me(), (select coalesce(nama_gelar, nama) from dosen where id = me()), left(p_catatan, 2000), p_revisi)
  $$;

CREATE FUNCTION public.padanan_kembalikan(p_lama text, p_baru text, p_catatan text) RETURNS text
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  declare r mk_padanan_sah; v_catatan text := nullif(btrim(coalesce(p_catatan, '')), '');
  begin
    if not (koordinator_aktif('kaprodi') or koordinator_aktif('dekan')) then
      raise exception 'Dikembalikan oleh Kaprodi atau Dekan aktif.'; end if;
    if v_catatan is null then raise exception 'Tulis catatan perbaikan untuk admin.'; end if;
    select * into r from mk_padanan_sah where kurikulum_lama = p_lama and kurikulum_baru = p_baru for update;
    if r.status is distinct from 'disahkan' then raise exception 'Hanya isi yang sedang menunggu penetapan yang bisa dikembalikan.'; end if;
    update mk_padanan_sah set status = 'draf', usulan = null, catatan = left(v_catatan, 2000), diperbarui = now()
     where kurikulum_lama = p_lama and kurikulum_baru = p_baru;
    perform padanan_catat(p_lama, p_baru, 'kembalikan', v_catatan, r.revisi);
    return 'draf';
  end $$;

CREATE FUNCTION public.padanan_sahkan(p_lama text, p_baru text, p_catatan text DEFAULT NULL::text) RETURNS text
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  declare r mk_padanan_sah; v_belum text[];
  begin
    if not koordinator_aktif('kaprodi') then raise exception 'Tabel ekuivalensi disahkan Kaprodi aktif (Penugasan koordinator).'; end if;
    if p_lama is null or p_baru is null or p_lama = p_baru then raise exception 'Pilih kurikulum lama dan baru yang berbeda.'; end if;
    select array_agg(m.kode order by m.kode) into v_belum from ref_mata_kuliah m
     where m.kurikulum = p_lama and not exists (select 1 from ref_mk_padanan p where p.kurikulum_lama = p_lama and p.kode_lama = m.kode
       and (p.kurikulum_baru = p_baru or p.tidak_berlanjut));
    if not exists (select 1 from ref_mata_kuliah where kurikulum = p_lama) then raise exception 'MK % belum ada.', p_lama; end if;
    if v_belum is not null then
      raise exception '% MK % belum punya baris padanan (isi padanan atau TIDAK_BERLANJUT): %', cardinality(v_belum), p_lama,
        array_to_string(v_belum[1:10], ', ') || case when cardinality(v_belum) > 10 then ', …' else '' end; end if;
    insert into mk_padanan_sah (kurikulum_lama, kurikulum_baru) values (p_lama, p_baru) on conflict do nothing;
    select * into r from mk_padanan_sah where kurikulum_lama = p_lama and kurikulum_baru = p_baru for update;
    if r.status = 'disahkan' then raise exception 'Sudah disahkan, menunggu penetapan Dekan.'; end if;
    if r.status = 'ditetapkan' then raise exception 'Sudah ditetapkan Dekan; sunting padanan dulu bila ada perubahan.'; end if;
    update mk_padanan_sah set status = 'disahkan', usulan = padanan_salinan(p_lama, p_baru), sah_pada = now(), sah_oleh = me(),
           sah_nama = (select coalesce(nama_gelar, nama) from dosen where id = me()), catatan = null, diperbarui = now()
     where kurikulum_lama = p_lama and kurikulum_baru = p_baru;
    perform padanan_catat(p_lama, p_baru, 'sahkan', nullif(btrim(coalesce(p_catatan, '')), ''), r.revisi);
    return 'disahkan';
  end $$;

CREATE FUNCTION public.padanan_salinan(p_lama text, p_baru text) RETURNS jsonb
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
    select jsonb_build_object(
      'kurikulum_lama', p_lama, 'kurikulum_baru', p_baru,
      'mk_lama', coalesce((select jsonb_agg(jsonb_build_object('kode', m.kode, 'nama', m.nama, 'sks', m.sks, 'semester', m.semester,
          'sifat', m.sifat) order by m.semester nulls last, m.kode) from ref_mata_kuliah m where m.kurikulum = p_lama), '[]'::jsonb),
      'mk_baru', coalesce((select jsonb_agg(jsonb_build_object('kode', m.kode, 'nama', m.nama, 'sks', m.sks, 'semester', m.semester,
          'sifat', m.sifat) order by m.semester nulls last, m.kode) from ref_mata_kuliah m where m.kurikulum = p_baru), '[]'::jsonb),
      'padanan', coalesce((select jsonb_agg(jsonb_build_object('kode_lama', p.kode_lama, 'kode_baru', p.kode_baru, 'model', p.model,
          'tidak_berlanjut', p.tidak_berlanjut, 'catatan', p.catatan) order by p.kode_lama, p.kode_baru nulls first)
        from ref_mk_padanan p where p.kurikulum_lama = p_lama and (p.kurikulum_baru = p_baru or p.tidak_berlanjut)), '[]'::jsonb))
  $$;

CREATE FUNCTION public.padanan_tetapkan(p_lama text, p_baru text, p_catatan text DEFAULT NULL::text) RETURNS text
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  declare r mk_padanan_sah;
  begin
    if not koordinator_aktif('dekan') then raise exception 'Tabel ekuivalensi ditetapkan Dekan aktif (Penugasan koordinator).'; end if;
    select * into r from mk_padanan_sah where kurikulum_lama = p_lama and kurikulum_baru = p_baru for update;
    if r.status is distinct from 'disahkan' then raise exception 'Belum disahkan Kaprodi.'; end if;
    update mk_padanan_sah set status = 'ditetapkan', tetap_pada = now(), tetap_oleh = me(),
           tetap_nama = (select coalesce(nama_gelar, nama) from dosen where id = me()), revisi = r.revisi + 1,
           terbit = r.usulan || jsonb_build_object('revisi', r.revisi + 1,
             'disahkan', jsonb_build_object('nama', r.sah_nama, 'pada', r.sah_pada),
             'ditetapkan', jsonb_build_object('nama', (select coalesce(nama_gelar, nama) from dosen where id = me()), 'pada', now())),
           terbit_pada = now(), diperbarui = now()
     where kurikulum_lama = p_lama and kurikulum_baru = p_baru;
    perform padanan_catat(p_lama, p_baru, 'tetapkan', nullif(btrim(coalesce(p_catatan, '')), ''), r.revisi + 1);
    return 'ditetapkan';
  end $$;

CREATE FUNCTION public.pasang_jaga_hanya_baca() RETURNS integer
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare r record; n integer := 0;
begin
  for r in select c.relname from pg_class c join pg_namespace s on s.oid = c.relnamespace
            where s.nspname = 'public' and c.relkind in ('r', 'p') and c.relname not in ('pemakaian_halaman', 'jejak')
              and not c.relispartition loop
    execute format('drop trigger if exists jaga_hanya_baca on public.%I', r.relname);
    if r.relname = 'dosen' then
      execute format('create trigger jaga_hanya_baca before insert or update or delete on public.%I '
                     'for each row execute function public.jaga_hanya_baca()', r.relname);
    else
      execute format('create trigger jaga_hanya_baca before insert or update or delete or truncate on public.%I '
                     'for each statement execute function public.jaga_hanya_baca()', r.relname);
    end if;
    n := n + 1;
  end loop;
  return n;
end $$;

CREATE FUNCTION public.pasang_jejak() RETURNS integer
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare t text; n integer := 0;
begin
  for t in select c.relname from pg_class c join pg_namespace s on s.oid = c.relnamespace
            where s.nspname = 'public' and c.relkind = 'r'
              and (c.relname = any(array['karya', 'karya_penulis', 'karya_bukti', 'karya_mitra', 'karya_mahasiswa',
                                         'dosen', 'butir_bukti', 'dokumen', 'pengaturan', 'led_narasi', 'led_penugasan',
                                         'led_tim', 'ami_temuan', 'cpl_kelas', 'cpl_berkas', 'cpl_ringkasan'])
                   or c.relname like 'lkps\_%' or c.relname like 'ref\_%')
  loop
    execute format('drop trigger if exists catat_jejak on public.%I', t);
    execute format('create trigger catat_jejak after insert or update or delete on public.%I '
                   'for each row execute function public.catat_jejak()', t);
    n := n + 1;
  end loop;
  return n;
end $$;

CREATE FUNCTION public.pasang_jejak_evaluasi() RETURNS void
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare t text;
begin
  foreach t in array array['evaluasi_mk', 'evaluasi_tindak'] loop
    execute format('drop trigger if exists catat_jejak on public.%I', t);
    execute format('create trigger catat_jejak after insert or update or delete on public.%I '
                   'for each row execute function public.catat_jejak()', t);
  end loop;
end $$;

CREATE FUNCTION public.pasang_jejak_spmi() RETURNS void
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare t text;
begin
  foreach t in array array['spmi_standar', 'spmi_capaian', 'spmi_standar_revisi'] loop
    execute format('drop trigger if exists catat_jejak on public.%I', t);
    execute format('create trigger catat_jejak after insert or update or delete on public.%I '
                   'for each row execute function public.catat_jejak()', t);
  end loop;
end $$;

CREATE FUNCTION public.pasang_jejak_target() RETURNS void
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare t text;
begin
  foreach t in array array['target_baku', 'target_dosen'] loop
    execute format('drop trigger if exists catat_jejak on public.%I', t);
    execute format('create trigger catat_jejak after insert or update or delete on public.%I '
                   'for each row execute function public.catat_jejak()', t);
  end loop;
end $$;

CREATE FUNCTION public.pejabat_aktif(p_jabatan text) RETURNS uuid
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  select k.dosen_id from koordinator k
   where k.jabatan = p_jabatan and k.mulai <= current_date and (k.selesai is null or k.selesai >= current_date)
   order by k.mulai desc limit 1
$$;

CREATE FUNCTION public.pejabat_pada(p_jabatan text, p_tanggal date) RETURNS uuid
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  select k.dosen_id from koordinator k
   where k.jabatan = p_jabatan and k.mulai <= p_tanggal and (k.selesai is null or k.selesai >= p_tanggal)
   order by k.mulai desc limit 1
$$;

CREATE FUNCTION public.pemakaian_dosen() RETURNS TABLE(dosen_id uuid, terakhir date, hari_aktif_30 integer, pernah_masuk boolean)
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  select d.id,
         (select max(p.tanggal) from pemakaian_halaman p where p.dosen_id = d.id),
         (select count(distinct p.tanggal)::int from pemakaian_halaman p
           where p.dosen_id = d.id and p.tanggal > (now() at time zone 'Asia/Jakarta')::date - 30),
         exists (select 1 from pemakaian_halaman p where p.dosen_id = d.id)
           or exists (select 1 from auth.users u where lower(u.email) = lower(btrim(d.email)) and u.last_sign_in_at is not null)
    from dosen d
   where (is_admin() or koordinator_aktif('kaprodi'))
     and coalesce(d.aktif, true) and d.peran in ('dosen', 'admin')
   order by d.nama
$$;

CREATE FUNCTION public.pemakaian_rekap(p_hari integer DEFAULT 60) RETURNS jsonb
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare v_dari date := (now() at time zone 'Asia/Jakarta')::date - greatest(1, least(coalesce(p_hari, 60), 180));
begin
  if not (is_admin() or koordinator_aktif('kaprodi')) then raise exception 'Rekap pemakaian hanya untuk admin dan Kaprodi.'; end if;
  return jsonb_build_object('dari', v_dari, 'mulai_catat', (select min(tanggal) from pemakaian_halaman),
    'halaman', (select coalesce(jsonb_agg(x order by x->>'halaman'), '[]'::jsonb) from (
      select jsonb_build_object('halaman', p.halaman, 'kunjungan', sum(p.n), 'pengguna', count(distinct p.dosen_id),
        'hari', count(distinct p.tanggal), 'terakhir', max(p.tanggal),
        'peran', (select jsonb_object_agg(q.peran, q.u) from (select coalesce(p2.peran, '-') peran, count(distinct p2.dosen_id) u
                    from pemakaian_halaman p2 where p2.halaman = p.halaman and p2.tanggal >= v_dari group by 1) q),
        'jabatan', (select coalesce(jsonb_object_agg(q.j, q.u), '{}'::jsonb) from (select j, count(distinct p3.dosen_id) u
                    from pemakaian_halaman p3, unnest(p3.jabatan) j where p3.halaman = p.halaman and p3.tanggal >= v_dari group by j) q)) x
      from pemakaian_halaman p where p.tanggal >= v_dari group by p.halaman) z),
    'pengguna_aktif', (select count(distinct dosen_id) from pemakaian_halaman where tanggal >= v_dari));
end $$;

CREATE FUNCTION public.pemangku_baca() RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  select public.pemangku_kelola() or exists (select 1 from public.dosen d where d.id = public.me() and d.peran = 'pimpinan')
$$;

CREATE FUNCTION public.pemangku_kelola() RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  select public.is_admin() or public.koordinator_aktif('kaprodi') or public.koordinator_aktif('gkm')
$$;

CREATE FUNCTION public.pemangku_rapikan() RETURNS trigger
    LANGUAGE plpgsql
    SET search_path TO 'public'
    AS $$
begin
  new.oleh := coalesce(auth.jwt() ->> 'email', new.oleh);
  new.diperbarui := now();
  if tg_table_name = 'pemangku' then
    new.email := nullif(lower(btrim(coalesce(new.email, ''))), '');
  else
    new.sumber_nama := nullif(btrim(coalesce(new.sumber_nama, '')), '');
    new.tindak_lanjut := nullif(btrim(coalesce(new.tindak_lanjut, '')), '');
    new.alasan := nullif(btrim(coalesce(new.alasan, '')), '');
  end if;
  return new;
end;
$$;

CREATE FUNCTION public.pembimbing_pilihan() RETURNS TABLE(id uuid, nama text, dtps boolean)
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  select d.id, d.nama, coalesce(d.dtps, false) from dosen d
   where d.aktif and d.peran <> 'asesor'
     and (coalesce(d.dtps, false) or (d.peran = 'dosen' and d.kategori is not null))
     and not dosen_sedang_tb(d)
   order by d.nama
$$;

CREATE FUNCTION public.pembimbing_pilihan_ta() RETURNS TABLE(id uuid, nama text, kk text, kk_cocok text[])
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  select x.id, x.nama, d.kelompok_keahlian,
         case when d.kelompok_keahlian is null then '{}'::text[] else
           array(select d.kelompok_keahlian union
                 select case when k.kk_a = d.kelompok_keahlian then k.kk_b else k.kk_a end from ta_kk_dekat k
                  where d.kelompok_keahlian in (k.kk_a, k.kk_b) order by 1) end
    from pembimbing_pilihan() x join dosen d on d.id = x.id
   order by x.nama
$$;

CREATE FUNCTION public.pengajuan_batalkan(p_id bigint, p_alasan text) RETURNS text
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare p pengajuan_mahasiswa; v_alasan text := left(btrim(coalesce(p_alasan, '')), 300); v_nama text;
begin
  select * into p from pengajuan_mahasiswa where id = p_id;
  if p.id is null then raise exception 'Pengajuan tidak ditemukan.'; end if;
  if not boleh_pengajuan(p.jenis) then raise exception 'Pembatalan oleh prodi khusus admin prodi atau koordinator bidangnya.'; end if;
  if v_alasan = '' then raise exception 'Tulis alasan pembatalan (mis. permintaan mahasiswa: salah jalur).'; end if;
  if p.status = 'dibatalkan' then return 'dibatalkan'; end if;
  if p.status in ('ditolak') or (p.status = 'disetujui' and coalesce(p.tahap, 'pengajuan') = 'selesai')
     or (p.status = 'disetujui' and p.jenis <> 'kp') then
    raise exception 'Pengajuan yang sudah diputuskan tidak dibatalkan.'; end if;
  select nama into v_nama from dosen where id = me();
  update pengajuan_mahasiswa set status = 'dibatalkan', diperbarui = now() where id = p.id;
  insert into pengajuan_riwayat (pengajuan_id, status, oleh, catatan, tahap)
  values (p.id, 'dibatalkan', coalesce(v_nama, 'admin prodi'), 'Dibatalkan prodi atas permintaan: ' || v_alasan || '.', coalesce(p.tahap, 'pengajuan'));
  return 'dibatalkan';
end;
$$;

CREATE FUNCTION public.pengajuan_bukan_sipil(p_nim text, p_nama text, p_data jsonb) RETURNS jsonb
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  select coalesce(jsonb_agg(jsonb_build_object('nim', a.nim, 'nama', a.nama) order by a.n), '[]'::jsonb)
    from (select 0 as n, btrim(coalesce(p_nim, '')) as nim, btrim(coalesce(p_nama, '')) as nama
          union all
          select o.n, btrim(coalesce(x ->> 'nim', '')), btrim(coalesce(x ->> 'nama', ''))
            from jsonb_array_elements(case when jsonb_typeof(p_data -> 'anggota') = 'array' then p_data -> 'anggota' else '[]'::jsonb end)
                 with ordinality as o(x, n)
           where nim_baku(x ->> 'nim') is distinct from nim_baku(p_nim) or nim_baku(x ->> 'nim') = '') a
   where not exists (select 1 from mahasiswa m where m.nim = nim_baku(a.nim) and nim_baku(a.nim) <> '')
$$;

CREATE FUNCTION public.pengajuan_catat_berkas(p_id bigint, p_jenis text, p_nama text, p_url text) RETURNS bigint
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare p pengajuan_mahasiswa; v_id bigint; saya uuid := me();
begin
  select * into p from pengajuan_mahasiswa where id = p_id;
  if p.id is null then raise exception 'Pengajuan tidak ditemukan.'; end if;
  if not (boleh_pengajuan(p.jenis) or (p_jenis not in ('surat_pengantar', 'surat_jadi') and coalesce(p.pembimbing_id = saya, false))) then
    raise exception 'Surat dari prodi diunggah koordinator bidangnya atau admin.'; end if;
  insert into pengajuan_berkas (pengajuan_id, jenis, nama, url, oleh)
  values (p.id, p_jenis, left(coalesce(p_nama, ''), 200), p_url, coalesce((select email from dosen where id = saya), 'prodi'))
  returning id into v_id;
  insert into pengajuan_riwayat (pengajuan_id, status, oleh, catatan, tahap)
  values (p.id, p.status, coalesce((select nama from dosen where id = saya), 'prodi'),
          'Mengunggah ' || replace(p_jenis, '_', ' ') || case when p_nama <> '' then ': ' || p_nama else '' end, p.tahap);
  return v_id;
end;
$$;

CREATE FUNCTION public.pengajuan_jadwalkan(p_id bigint, p_tanggal date, p_jam text, p_ruang text, p_tautan text) RETURNS bigint
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $_$
declare
  p pengajuan_mahasiswa; j jadwal_ta; v_j bigint; v_pb text[]; v_nama text; v_baru boolean;
  v_jam text := nullif(btrim(coalesce(p_jam, '')), '');
  v_ruang text := nullif(btrim(coalesce(p_ruang, '')), '');
  v_tautan text := nullif(btrim(coalesce(p_tautan, '')), '');
  v_ket text;
begin
  if not boleh_pengajuan('ta') then raise exception 'Jadwal seminar/sidang diisi admin prodi atau Koordinator TA.'; end if;
  select * into p from pengajuan_mahasiswa where id = p_id for update;
  if p.id is null or p.jenis <> 'ta' or coalesce(p.data ->> 'tahap_ta', '') not in ('seminar_proposal', 'seminar_kemajuan', 'sidang_akhir') then
    raise exception 'Pengajuan seminar/sidang TA tidak ditemukan.'; end if;
  select * into j from jadwal_ta where pengajuan_id = p.id;
  if p.status = 'admin' then v_baru := true;
  elsif p.status = 'disetujui' and j.id is not null and j.status in ('terjadwal', 'ditunda') then v_baru := false;
  else raise exception 'Pengajuan belum dinyatakan layak maju oleh pembimbing, atau seminar/sidangnya sudah selesai.';
  end if;
  if v_baru and not ta_penguji_lengkap(p) then
    raise exception 'Penguji belum ditetapkan Koordinator TA (penguji 1 dan penguji 2).'; end if;
  if p_tanggal is null then raise exception 'Isi tanggal.'; end if;
  if v_ruang is null and v_tautan is null then raise exception 'Isi ruang, atau tautan daring bila seminar/sidang daring.'; end if;
  if v_tautan is not null and v_tautan !~* '^https://\S+$' then raise exception 'Tautan daring harus diawali https://'; end if;
  if v_jam is not null and length(v_jam) > 40 then raise exception 'Jam terlalu panjang (tulis seperti 09.00–10.30).'; end if;
  if v_ruang is not null and length(v_ruang) > 120 then raise exception 'Nama ruang paling banyak 120 huruf.'; end if;
  v_pb := array_remove(array[(select nidn from dosen where id = p.pembimbing_id),
                             (select nidn from dosen where id::text = p.data ->> 'pembimbing_2')], null);
  if j.id is null then
    insert into jadwal_ta (pengajuan_id, tahap, nama_mahasiswa, nim, judul, pembimbing, penguji, penguji_luar, tanggal, jam, ruang,
                           tautan_daring, status, tampil_nama, oleh)
    values (p.id, p.data ->> 'tahap_ta', p.nama, p.nim, p.data ->> 'judul', v_pb, p.ta_penguji, p.ta_penguji_luar, p_tanggal, v_jam,
            v_ruang, v_tautan, 'terjadwal', coalesce((p.data ->> 'tampil_nama')::boolean, false), (select email from dosen where id = me()))
    returning id into v_j;
  elsif v_baru then
    -- Jadwal lama dari pengajuan yang dibuka lagi: penguji dari penetapan Koordinator TA.
    update jadwal_ta set tanggal = p_tanggal, jam = v_jam, ruang = v_ruang, tautan_daring = v_tautan, status = 'terjadwal',
           penguji = p.ta_penguji, penguji_luar = p.ta_penguji_luar, diperbarui = now(), oleh = (select email from dosen where id = me())
     where id = j.id
    returning id into v_j;
  else
    -- Ubah jadwal: penguji tidak disentuh (hanya Koordinator TA, lewat ta_tetapkan_penguji).
    update jadwal_ta set tanggal = p_tanggal, jam = v_jam, ruang = v_ruang, tautan_daring = v_tautan, status = 'terjadwal',
           diperbarui = now(), oleh = (select email from dosen where id = me())
     where id = j.id
    returning id into v_j;
  end if;
  select nama into v_nama from dosen where id = me();
  v_ket := to_char(p_tanggal, 'DD-MM-YYYY') || coalesce(' ' || v_jam, '') || coalesce(', ' || v_ruang, '') || case when v_tautan is not null then ', daring' else '' end;
  if v_baru then
    update pengajuan_mahasiswa set status = 'disetujui', diperbarui = now() where id = p.id;
    insert into pengajuan_riwayat (pengajuan_id, status, oleh, catatan, tahap)
    values (p.id, 'disetujui', coalesce(v_nama, 'prodi'), 'Dijadwalkan ' || v_ket, 'pengajuan');
  else
    update pengajuan_mahasiswa set diperbarui = now() where id = p.id;
    insert into pengajuan_riwayat (pengajuan_id, status, oleh, catatan, tahap)
    values (p.id, 'disetujui', coalesce(v_nama, 'prodi'), 'Jadwal diubah: ' || v_ket, 'pengajuan');
  end if;
  return v_j;
end;
$_$;

CREATE FUNCTION public.pengajuan_lkps_hanya_sipil(p_id bigint) RETURNS text
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $_$
declare p pengajuan_mahasiswa; v_tabel text; v_baris bigint; v_nm text; v_nim text; v_luar text; v_sipil int;
begin
  select * into p from pengajuan_mahasiswa where id = p_id;
  if p.id is null or p.status <> 'disetujui' then return null; end if;
  if p.jenis = 'lomba' then v_tabel := 'lkps_prestasi_mahasiswa'; v_baris := p.prestasi_id;
  elsif p.jenis = 'luaran' then
    v_tabel := case when p.data ->> 'kategori' = 'publikasi' then 'lkps_publikasi_mahasiswa' else 'lkps_luaran_mahasiswa' end;
    v_baris := p.luaran_id;
  else return null; end if;
  if v_baris is null then return null; end if;   -- luaran bersama dosen: dicatat lewat karya dosen

  -- Anggota sama dengan yang dimasukkan 218: pengaju lalu anggota (NIM sama dengan pengaju dilewati).
  with a as (
    select 0 as n, p.nim as nim, p.nama as nama
    union all
    select o.n, x ->> 'nim', x ->> 'nama'
      from jsonb_array_elements(coalesce(p.data -> 'anggota', '[]'::jsonb)) with ordinality as o(x, n)
     where coalesce(x ->> 'nim', '') <> p.nim),
  b as (select a.*, exists (select 1 from mahasiswa m where m.nim = nim_baku(a.nim) and nim_baku(a.nim) <> '') as sipil from a)
  select string_agg(b.nama, '; ' order by b.n) filter (where b.sipil),
         string_agg(nullif(b.nim, ''), '; ' order by b.n) filter (where b.sipil),
         string_agg(b.nama || coalesce(' (' || nullif(b.nim, '') || ')', ' (tanpa NIM)'), ', ' order by b.n) filter (where not b.sipil),
         count(*) filter (where b.sipil)
    into v_nm, v_nim, v_luar, v_sipil
    from b;

  if v_luar is null then return null; end if;
  if v_sipil = 0 then
    return 'Tidak ada mahasiswa prodi ini (NIM tidak ada di data mahasiswa); baris LKPS tetap dibuat apa adanya, periksa di Data prodi.';
  end if;
  execute format('update %I set nama_mahasiswa = $1, nim = $2 where id = $3', v_tabel) using v_nm, v_nim, v_baris;
  return 'Tidak dimasukkan ke tabel LKPS (bukan mahasiswa prodi ini): ' || v_luar || '.';
end;
$_$;

CREATE FUNCTION public.pengajuan_putuskan(p_id bigint, p_aksi text, p_catatan text DEFAULT NULL::text) RETURNS text
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
begin
  if p_aksi = 'setujui' and exists (select 1 from pengajuan_mahasiswa where id = p_id and jenis = 'yudisium') then
    raise exception 'Yudisium lengkap otomatis setelah semua berkas wajib diperiksa benar (halaman Berkas yudisium).'; end if;
  return pengajuan_putuskan_250(p_id, p_aksi, p_catatan);
end $$;

CREATE FUNCTION public.pengajuan_putuskan_218(p_id bigint, p_aksi text, p_catatan text DEFAULT NULL::text) RETURNS text
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare
  p pengajuan_mahasiswa; saya uuid := me(); adm boolean; v_nama text; v_baru text;
  v_catatan text := nullif(btrim(coalesce(p_catatan, '')), ''); v_pres bigint; v_nidn text; v_tabel text; v_nm text; v_nim text; v_url text;
begin
  if saya is null then raise exception 'Perlu masuk.'; end if;
  select * into p from pengajuan_mahasiswa where id = p_id for update;
  if p.id is null then raise exception 'Pengajuan tidak ditemukan.'; end if;
  adm := boleh_pengajuan(p.jenis);
  select nama into v_nama from dosen where id = saya;
  if p.status = 'pembimbing' then
    -- 144: coalesce: kabar boleh tanpa dosen pendamping (pembimbing_id null); null = saya tidak boleh lolos sebagai "bukan false".
    if not (adm or coalesce(p.pembimbing_id = saya, false)) then raise exception 'Hanya dosen pembimbing, koordinator, atau admin.'; end if;
  elsif p.status = 'admin' then
    if not adm then raise exception 'Tahap ini diputuskan koordinator bidangnya atau admin.'; end if;
  else
    raise exception 'Pengajuan tidak sedang menunggu pemeriksaan.';
  end if;
  if p_aksi in ('kembalikan', 'tolak') and v_catatan is null then raise exception 'Tulis catatan untuk mahasiswa.'; end if;
  if p_aksi = 'tolak' and not adm then raise exception 'Menolak khusus koordinator/admin; pembimbing mengembalikan dengan catatan.'; end if;
  v_baru := case p_aksi when 'kembalikan' then 'dikembalikan' when 'tolak' then 'ditolak'
                        -- 108: lomba = satu persetujuan (pembimbing, pembina kemahasiswaan, atau admin; siapa pun lebih dulu).
                        -- 144: kabar juga (dosen pendamping bila dipilih, pembina kemahasiswaan, atau admin).
                        when 'setujui' then case when p.status = 'pembimbing' and p.jenis not in ('lomba', 'kabar') then 'admin' else 'disetujui' end end;
  if v_baru is null then raise exception 'Aksi tidak dikenal.'; end if;
  -- 218: KP disahkan hanya bila dosen pembimbing sudah ada di sistem (mahasiswa bisa menulis pembimbing di luar daftar, 217).
  if v_baru = 'disetujui' and p.jenis = 'kp' and p.pembimbing_id is null then
    raise exception 'Tetapkan dosen pembimbing KP dulu (mahasiswa menulis pembimbing di luar daftar).'; end if;
  if v_baru = 'disetujui' and p.jenis = 'surat'
     and not exists (select 1 from pengajuan_berkas where pengajuan_id = p.id and jenis = 'surat_jadi') then
    raise exception 'Unggah surat yang sudah ditandatangani dulu.'; end if;
  if v_baru = 'disetujui' and p.jenis = 'ta' and coalesce(p.data ->> 'tahap_ta', '') <> 'penetapan_pembimbing' then
    raise exception 'Seminar/sidang TA disetujui dengan mengisi jadwal (Jadwalkan).'; end if;
  -- 110: pembimbing 1 di luar KK TA hanya bila ditetapkan koordinator dengan alasan (ta_tetapkan_pembimbing).
  if v_baru = 'disetujui' and p.data ->> 'tahap_ta' = 'penetapan_pembimbing'
     and not ta_kk_cocok(p.data ->> 'kk_ta', (select d.kelompok_keahlian from dosen d where d.id = p.pembimbing_id))
     and coalesce(p.data ->> 'alasan_luar_kk', '') = '' then
    raise exception 'Pembimbing 1 di luar kelompok keahlian TA: tetapkan pembimbing dengan alasan dulu.'; end if;

  if v_baru = 'disetujui' and p.jenis = 'lomba' and p.prestasi_id is null then
    select nidn into v_nidn from dosen where id = p.pembimbing_id;
    insert into lkps_prestasi_mahasiswa (nama_mahasiswa, nim, nama_kegiatan, penyelenggara, bidang, bulan, tingkat, capaian,
                                         tahun, pembimbing, status, tampil_nama, cerita, oleh)
    select string_agg(a.nama, '; ' order by a.n), string_agg(nullif(a.nim, ''), '; ' order by a.n),
           p.data ->> 'nama_kegiatan', nullif(p.data ->> 'penyelenggara', ''), p.data ->> 'bidang',
           extract(month from (p.data ->> 'tanggal')::date)::smallint, p.data ->> 'tingkat', nullif(p.data ->> 'capaian', ''),
           extract(year from (p.data ->> 'tanggal')::date)::int,
           case when v_nidn is null then '{}'::text[] else array[v_nidn] end, 'terverifikasi',
           coalesce((p.data ->> 'tampil_nama')::boolean, false), nullif(p.data ->> 'cerita', ''),
           'pengajuan mahasiswa #' || p.id
      from (select 0 as n, p.nim as nim, p.nama as nama
            union all
            select o.n, x ->> 'nim', x ->> 'nama'
              from jsonb_array_elements(coalesce(p.data -> 'anggota', '[]'::jsonb)) with ordinality as o(x, n)
             where coalesce(x ->> 'nim', '') <> p.nim) a
    returning id into v_pres;
    insert into lkps_bukti (tabel, baris_id, judul, url, oleh, jenis)
    select 'lkps_prestasi_mahasiswa', v_pres, coalesce(nullif(b.nama, ''), b.jenis), b.url, 'pengajuan mahasiswa #' || p.id,
           case when b.jenis in ('foto', 'sertifikat', 'surat_tugas') then b.jenis else 'lainnya' end   -- lkps_bukti_jenis_check (38)
      from pengajuan_berkas b where b.pengajuan_id = p.id;
    update pengajuan_mahasiswa set prestasi_id = v_pres where id = p.id;
  end if;

  if v_baru = 'disetujui' and p.jenis = 'luaran' and p.luaran_id is null then
    if coalesce((p.data ->> 'bersama_dosen')::boolean, false) then
      v_catatan := coalesce(v_catatan || ' ', '') || '(Ditulis bersama dosen: dicatat lewat karya dosen, tidak masuk tabel mahasiswa.)';
    else
      select string_agg(a.nama, '; ' order by a.n), string_agg(nullif(a.nim, ''), '; ' order by a.n) into v_nm, v_nim
        from (select 0 as n, p.nim as nim, p.nama as nama
              union all
              select o.n, x ->> 'nim', x ->> 'nama'
                from jsonb_array_elements(coalesce(p.data -> 'anggota', '[]'::jsonb)) with ordinality as o(x, n)
               where coalesce(x ->> 'nim', '') <> p.nim) a;
      v_url := nullif(p.data ->> 'doi_url', '');
      if p.data ->> 'kategori' = 'publikasi' then
        v_tabel := 'lkps_publikasi_mahasiswa';
        insert into lkps_publikasi_mahasiswa (tahun, judul, nama_mahasiswa, nim, jenis, tingkat, indeksasi, bulan, bukti_url, oleh)
        values ((p.data ->> 'tahun')::int, p.data ->> 'judul', v_nm, v_nim, p.data ->> 'jenis_pub', nullif(p.data ->> 'tingkat', ''),
                nullif(p.data ->> 'indeksasi', ''), nullif(p.data ->> 'bulan', '')::smallint, v_url, 'pengajuan mahasiswa #' || p.id)
        returning id into v_pres;
      else
        v_tabel := 'lkps_luaran_mahasiswa';
        insert into lkps_luaran_mahasiswa (tahun, bulan, jenis, judul, nama_mahasiswa, nim, bukti_url, status_hki, nomor, tkt, oleh)
        values ((p.data ->> 'tahun')::int, nullif(p.data ->> 'bulan', '')::smallint, p.data ->> 'jenis_luaran', p.data ->> 'judul',
                v_nm, v_nim, v_url, nullif(p.data ->> 'status_hki', ''), nullif(p.data ->> 'nomor', ''), nullif(p.data ->> 'tkt', '')::int,
                'pengajuan mahasiswa #' || p.id)
        returning id into v_pres;
      end if;
      insert into lkps_bukti (tabel, baris_id, judul, url, oleh)
      select v_tabel, v_pres, coalesce(nullif(b.nama, ''), b.jenis), b.url, 'pengajuan mahasiswa #' || p.id
        from pengajuan_berkas b where b.pengajuan_id = p.id;
      update pengajuan_mahasiswa set luaran_id = v_pres where id = p.id;
    end if;
  end if;

  -- 144: kabar kegiatan mahasiswa langsung terbit (beranda dan kabar.html); foto = berkas foto, maks. 6 (urut unggahan).
  if v_baru = 'disetujui' and p.jenis = 'kabar' and p.kabar_id is null then
    insert into kabar_kegiatan (judul, tanggal, jenis, tempat, ringkasan, tautan, foto, status, catatan, dilaporkan_oleh, oleh)
    values (left(btrim(p.data ->> 'judul'), 200), (p.data ->> 'tanggal')::date, coalesce(nullif(p.data ->> 'jenis_kegiatan', ''), 'lainnya'),
            nullif(left(btrim(coalesce(p.data ->> 'tempat', '')), 200), ''), left(btrim(p.data ->> 'ringkasan'), 1200),
            nullif(btrim(coalesce(p.data ->> 'tautan', '')), ''),
            coalesce((select array_agg(f.url order by f.id) from (select b.id, b.url from pengajuan_berkas b
                        where b.pengajuan_id = p.id and b.jenis = 'foto' order by b.id limit 6) f), '{}'::text[]),
            'terbit', left('Dari pengajuan mahasiswa #' || p.id || ', diverifikasi ' || coalesce(v_nama, 'prodi') || '.', 1000),
            null, 'pengajuan mahasiswa #' || p.id)
    returning id into v_pres;
    update pengajuan_mahasiswa set kabar_id = v_pres where id = p.id;
  end if;

  update pengajuan_mahasiswa set status = v_baru, diperbarui = now() where id = p.id;
  insert into pengajuan_riwayat (pengajuan_id, status, oleh, catatan, tahap)
  values (p.id, v_baru, coalesce(v_nama, 'prodi') || case when adm and p.status = 'pembimbing' and p.pembimbing_id is distinct from saya
                                                     then case when p.jenis in ('lomba', 'kabar') then ' (pembina kemahasiswaan/admin)' else ' (koordinator/admin)' end
                                                     else '' end, v_catatan, p.tahap);
  return v_baru;
end;
$$;

CREATE FUNCTION public.pengajuan_putuskan_238(p_id bigint, p_aksi text, p_catatan text DEFAULT NULL::text) RETURNS text
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare p pengajuan_mahasiswa; v_sejak timestamptz;
begin
  select * into p from pengajuan_mahasiswa where id = p_id;
  if p.id is not null and p.status = 'pembimbing' and p.jenis in ('ta', 'kp') and p.pembimbing_id is distinct from me() then
    v_sejak := pengajuan_sejak_pembimbing(p.id);
    if not pengganti_pembimbing_boleh(case p.jenis when 'ta' then 'koordinator_ta' else 'koordinator_kp' end, v_sejak) then
      raise exception 'Tahap pembimbing diputuskan dosen pembimbing. Koordinator % dapat menggantikan mulai % (7 hari menunggu).',
        upper(p.jenis), to_char((v_sejak + interval '7 days') at time zone 'Asia/Jakarta', 'DD-MM-YYYY HH24:MI'); end if;
  end if;
  return pengajuan_putuskan_218(p_id, p_aksi, p_catatan);
end $$;

CREATE FUNCTION public.pengajuan_putuskan_250(p_id bigint, p_aksi text, p_catatan text DEFAULT NULL::text) RETURNS text
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare v text; v_ket text;
begin
  v := pengajuan_putuskan_238(p_id, p_aksi, p_catatan);
  if v = 'disetujui' then
    v_ket := pengajuan_lkps_hanya_sipil(p_id);
    if v_ket is not null then
      update pengajuan_riwayat set catatan = left(concat_ws(' ', nullif(catatan, ''), v_ket), 2000)
       where id = (select max(r.id) from pengajuan_riwayat r where r.pengajuan_id = p_id);
    end if;
  end if;
  return v;
end $$;

CREATE FUNCTION public.pengajuan_sejak_pembimbing(p_id bigint) RETURNS timestamp with time zone
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  select coalesce((select max(r.waktu) from pengajuan_riwayat r where r.pengajuan_id = p_id and r.status = 'pembimbing'),
                  (select o.dibuat from pengajuan_mahasiswa o where o.id = p_id))
$$;

CREATE FUNCTION public.pengajuan_tandai_sipil() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
begin
  new.data := (coalesce(new.data, '{}'::jsonb) - 'bukan_sipil')
              || jsonb_build_object('bukan_sipil', pengajuan_bukan_sipil(new.nim, new.nama, new.data));
  return new;
end;
$$;

CREATE FUNCTION public.pengampu_evaluasi(e bigint) RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  select exists (select 1 from public.evaluasi_mk where id = e and dosen_id = public.me());
$$;

CREATE FUNCTION public.pengampu_kelas_mk(p_ta text, p_sm text, p_kode text, p_kelas text) RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  select public.me() is not null and (exists (select 1 from public.cpl_kelas k
    where k.tahun_akademik = p_ta and k.semester = p_sm and upper(k.kode_mk) = upper(p_kode)
      and (p_kelas is null or k.kelas = p_kelas) and lower(k.dosen_email) = lower(auth.jwt() ->> 'email'))
    or public.mengajar_kelas(p_ta, p_sm, p_kode, p_kelas))
$$;

CREATE FUNCTION public.pengatur_jadwal() RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  select public.is_admin() or public.koordinator_aktif('kaprodi') or public.koordinator_aktif('koordinator_ta')
      or public.koordinator_aktif('koordinator_kp')
$$;

CREATE FUNCTION public.pengatur_kelas() RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  select public.is_admin() or public.koordinator_aktif('kaprodi')
$$;

CREATE FUNCTION public.pengelola_insentif() RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  select is_admin() or koordinator_aktif('kaprodi')
$$;

CREATE FUNCTION public.pengganti_pembimbing_boleh(p_jabatan text, p_sejak timestamp with time zone) RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  select coalesce(koordinator_aktif(p_jabatan) and p_sejak <= now() - interval '7 days', false)
$$;

CREATE FUNCTION public.pengumuman_mahasiswa_aktif() RETURNS TABLE(id bigint, judul text, isi text, berlaku_sampai date, diperbarui timestamp with time zone)
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  select p.id, p.judul, p.isi, p.berlaku_sampai, p.diperbarui
    from public.pengumuman_mahasiswa p
   where p.berlaku_sampai is null or p.berlaku_sampai >= current_date
   order by p.diperbarui desc
   limit 200;
$$;

CREATE FUNCTION public.penulis_karya(k uuid) RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  select exists (select 1 from public.karya_penulis kp
    where kp.karya_id = k and kp.dosen_id = public.me())
$$;

CREATE FUNCTION public.penulis_luar_sah(a text[]) RETURNS boolean
    LANGUAGE sql IMMUTABLE
    AS $$
  select a is null or (cardinality(a) <= 20
    and not exists (select 1 from unnest(a) x where x is null or length(btrim(x)) not between 2 and 120))
$$;

CREATE FUNCTION public.perbarui_tindak_lanjut(p_id bigint, p_status text, p_catatan text) RETURNS void
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare t public.rapat_tindak;
begin
  select * into t from public.rapat_tindak where id = p_id;
  if not found then raise exception 'Tindak lanjut tidak ditemukan.'; end if;
  if not (t.pj_dosen_id = public.me() or public.rapat_editor(t.rapat_id)) then
    raise exception 'Hanya PJ atau pencatat rapat yang bisa memperbarui tindak lanjut ini.';
  end if;
  if p_status not in ('terbuka', 'proses', 'selesai', 'batal') then raise exception 'Status tidak sah.'; end if;
  update public.rapat_tindak set status = p_status,
    catatan = coalesce(nullif(trim(p_catatan), ''), catatan),
    tanggal_selesai = case when p_status = 'selesai' then coalesce(tanggal_selesai, current_date) else null end,
    diperbarui = now()
  where id = p_id;
end $$;

CREATE FUNCTION public.periksa_induk() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare kat text;
begin
  if new.induk_id is null then return new; end if;
  if new.induk_id = new.id then
    raise exception 'Karya tidak boleh menunjuk dirinya sendiri sebagai induk.';
  end if;
  select kategori into kat from public.karya where id = new.induk_id;
  if kat is null or kat not in ('penelitian', 'pkm') then
    raise exception 'Induk harus kegiatan penelitian atau PkM.';
  end if;
  return new;
end $$;

CREATE FUNCTION public.periksa_keamanan() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare
  isi jsonb := new.isi; v_n int; v_nama text;
begin
  if new.tabel = 'dosen' then
    v_nama := coalesce(isi ->> 'nama', (new.ubah -> 'nama' ->> 1), new.baris);
    if new.aksi = 'tambah' and coalesce(isi ->> 'peran', 'dosen') <> 'dosen' then
      insert into peringatan_keamanan (jenis, oleh, rinci)
      values ('akun_baru', new.oleh, format('Akun baru %s (%s) berperan %s.', isi ->> 'nama', isi ->> 'email', isi ->> 'peran'));
    elsif new.aksi = 'hapus' then
      insert into peringatan_keamanan (jenis, oleh, rinci)
      values ('akun_dihapus', new.oleh, format('Akun %s (%s, peran %s) dihapus.', isi ->> 'nama', isi ->> 'email', isi ->> 'peran'));
    elsif new.aksi = 'ubah' then
      select nama into v_nama from dosen where id::text = new.baris;
      if new.ubah ? 'peran' then
        insert into peringatan_keamanan (jenis, oleh, rinci)
        values ('peran', new.oleh, format('Peran %s berubah dari %s menjadi %s.', coalesce(v_nama, new.baris),
                new.ubah -> 'peran' ->> 0, new.ubah -> 'peran' ->> 1));
      end if;
      if new.ubah ? 'email' then
        insert into peringatan_keamanan (jenis, oleh, rinci)
        values ('email', new.oleh, format('Email login %s berubah dari %s menjadi %s.', coalesce(v_nama, new.baris),
                new.ubah -> 'email' ->> 0, new.ubah -> 'email' ->> 1));
      end if;
    end if;
  elsif new.tabel = 'koordinator' then
    select nama into v_nama from dosen where id::text = coalesce(isi ->> 'dosen_id',
      (select k.dosen_id::text from koordinator k where k.id::text = new.baris));
    insert into peringatan_keamanan (jenis, oleh, rinci)
    values ('koordinator', new.oleh, format('Penugasan koordinator %s: %s%s.',
            case new.aksi when 'tambah' then 'ditambah' when 'hapus' then 'dihapus' else 'diubah' end,
            coalesce(v_nama, 'dosen'), coalesce(' sebagai ' || coalesce(isi ->> 'jabatan',
              (select k.jabatan from koordinator k where k.id::text = new.baris)), '')));
  end if;

  if new.aksi = 'hapus' then
    select count(*) into v_n from jejak where oleh = new.oleh and aksi = 'hapus' and waktu > now() - interval '1 hour';
    if v_n >= 20 and not exists (select 1 from peringatan_keamanan where jenis = 'hapus_massal' and oleh = new.oleh
                                   and waktu > now() - interval '1 hour') then
      insert into peringatan_keamanan (jenis, oleh, rinci)
      values ('hapus_massal', new.oleh, format('%s baris dihapus dalam 1 jam terakhir oleh pelaku yang sama (terakhir di tabel %s).',
              v_n, new.tabel));
    end if;
  end if;
  return null;
end $$;

CREATE FUNCTION public.perwalian_atur_minimal(p_n integer) RETURNS text
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
begin
  if not (is_admin() or koordinator_aktif('kaprodi')) then raise exception 'Minimal pertemuan diatur admin atau Kaprodi.'; end if;
  if p_n is null or p_n not between 1 and 10 then raise exception 'Minimal pertemuan: 1 sampai 10.'; end if;
  update pengaturan set nilai = p_n where kunci = 'perwalian_minimal';
  return 'ok';
end;
$$;

CREATE FUNCTION public.perwalian_atur_wali(p_ts integer, p_sm text, p_nim text[], p_dosen uuid) RETURNS integer
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare n int;
begin
  if not is_admin() then raise exception 'Dosen wali ditetapkan admin prodi.'; end if;
  if p_dosen is not null and not exists (select 1 from dosen d where d.id = p_dosen and d.aktif) then
    raise exception 'Pilih dosen wali dari daftar.'; end if;
  if coalesce(array_length(p_nim, 1), 0) = 0 then raise exception 'Pilih mahasiswa dulu.'; end if;
  update mahasiswa_semester s set wali_id = p_dosen
   where s.nim = any(p_nim) and semester_ke(s.ts, s.semester) >= semester_ke(p_ts, p_sm);
  get diagnostics n = row_count;
  return n;
end;
$$;

CREATE FUNCTION public.perwalian_cari_dosen(p text) RETURNS uuid
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  select d.id from dosen d
   where nullif(btrim(coalesce(p, '')), '') is not null and d.aktif
     and (lower(d.email) = lower(btrim(p)) or lower(coalesce(d.email_alternatif, '')) = lower(btrim(p))
          or d.nidn = btrim(p) or lower(d.nama) = lower(btrim(p)))
   order by (lower(d.email) = lower(btrim(p))) desc, d.nama limit 1
$$;

CREATE FUNCTION public.perwalian_daftar(p_ts integer, p_sm text) RETURNS TABLE(nim text, nama text, angkatan integer, email text, sks_total integer, ipk numeric, wali_id uuid, wali text, pertemuan integer, terakhir date, minimal integer)
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  select m.nim, m.nama, m.angkatan, m.email, s.sks_total, s.ipk, s.wali_id, d.nama,
         (select count(*)::int from perwalian_catatan c where c.nim = s.nim and c.ts = s.ts and c.semester = s.semester),
         (select max(c.tanggal) from perwalian_catatan c where c.nim = s.nim and c.ts = s.ts and c.semester = s.semester),
         coalesce((select nilai::int from pengaturan where kunci = 'perwalian_minimal'), 2)
    from mahasiswa_semester s join mahasiswa m on m.nim = s.nim left join dosen d on d.id = s.wali_id
   where s.ts = p_ts and s.semester = p_sm and (boleh_perwalian_semua() or s.wali_id = me())
   order by d.nama nulls first, m.angkatan, m.nama
$$;

CREATE FUNCTION public.perwalian_impor(p_ts integer, p_sm text, p_baris jsonb, p_ganti boolean DEFAULT true) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $_$
declare x jsonb; v_nim text; v_nama text; v_wali uuid; v_teks text; v_lama uuid; v_ke int := semester_ke(p_ts, p_sm);
        n int := 0; n_baru int := 0; n_berkas int := 0; n_bawa int := 0; n_tanpa int := 0; n_hapus int := 0; n_tahan int := 0;
        tak_dikenal text[] := '{}'; salah text[] := '{}'; v_nims text[] := '{}';
begin
  if not is_admin() then raise exception 'Daftar mahasiswa diunggah admin prodi.'; end if;
  if p_sm not in ('Ganjil', 'Genap') or p_ts not between 2000 and 2100 then raise exception 'Semester tidak dikenal.'; end if;
  if jsonb_typeof(p_baris) <> 'array' or jsonb_array_length(p_baris) = 0 then raise exception 'Berkas tidak berisi mahasiswa.'; end if;
  for x in select * from jsonb_array_elements(p_baris) loop
    v_nim := regexp_replace(coalesce(x ->> 'nim', ''), '\s', '', 'g');
    v_nama := btrim(coalesce(x ->> 'nama', ''));
    if v_nim !~ '^[0-9]{6,15}$' or v_nama = '' then salah := salah || coalesce(nullif(v_nim, ''), '(kosong)'); continue; end if;
    if v_nim = any(v_nims) then continue; end if;
    v_nims := v_nims || v_nim;
    if not exists (select 1 from mahasiswa where nim = v_nim) then n_baru := n_baru + 1; end if;
    insert into mahasiswa (nim, nama, email, angkatan, diperbarui)
    values (v_nim, left(v_nama, 200), nullif(left(btrim(coalesce(x ->> 'email', '')), 200), ''),
            nullif(x ->> 'angkatan', '')::int, now())
    on conflict (nim) do update set nama = excluded.nama, email = coalesce(excluded.email, mahasiswa.email),
      angkatan = coalesce(excluded.angkatan, mahasiswa.angkatan), diperbarui = now();
    -- Wali: dari berkas; bila kosong, wali semester ini yang sudah ada; bila belum, semester terakhir sebelumnya.
    v_teks := nullif(btrim(coalesce(x ->> 'wali', '')), '');
    v_wali := perwalian_cari_dosen(v_teks);
    if v_teks is not null and v_wali is null then tak_dikenal := tak_dikenal || (v_nim || ': ' || left(v_teks, 80)); end if;
    if v_wali is not null then n_berkas := n_berkas + 1;
    else
      select wali_id into v_lama from mahasiswa_semester where nim = v_nim and ts = p_ts and semester = p_sm;
      if v_lama is null then
        select s.wali_id into v_lama from mahasiswa_semester s
         where s.nim = v_nim and s.wali_id is not null and semester_ke(s.ts, s.semester) < v_ke
         order by semester_ke(s.ts, s.semester) desc limit 1;
      end if;
      v_wali := v_lama;
      if v_wali is not null then n_bawa := n_bawa + 1; else n_tanpa := n_tanpa + 1; end if;
    end if;
    insert into mahasiswa_semester (nim, ts, semester, sks_total, ipk, wali_id, diimpor)
    values (v_nim, p_ts, p_sm, nullif(x ->> 'sks', '')::int, nullif(replace(x ->> 'ipk', ',', '.'), '')::numeric, v_wali, now())
    on conflict (nim, ts, semester) do update set sks_total = excluded.sks_total, ipk = excluded.ipk,
      wali_id = excluded.wali_id, diimpor = now();
    n := n + 1;
  end loop;
  if n = 0 then raise exception 'Tidak ada baris yang sah (NIM angka dan nama wajib).'; end if;
  -- Berkas = potret semester itu: baris semester ini yang tidak ada di berkas dihapus, kecuali sudah punya catatan.
  if p_ganti then
    select count(*) into n_tahan from mahasiswa_semester s where s.ts = p_ts and s.semester = p_sm and not (s.nim = any(v_nims))
       and exists (select 1 from perwalian_catatan c where c.nim = s.nim and c.ts = s.ts and c.semester = s.semester);
    delete from mahasiswa_semester s where s.ts = p_ts and s.semester = p_sm and not (s.nim = any(v_nims))
       and not exists (select 1 from perwalian_catatan c where c.nim = s.nim and c.ts = s.ts and c.semester = s.semester);
    get diagnostics n_hapus = row_count;
  end if;
  return jsonb_build_object('jumlah', n, 'baru', n_baru, 'wali_berkas', n_berkas, 'wali_terbawa', n_bawa, 'tanpa_wali', n_tanpa,
    'dihapus', n_hapus, 'tertahan', n_tahan, 'wali_tak_dikenal', to_jsonb(tak_dikenal), 'baris_salah', to_jsonb(salah));
end;
$_$;

CREATE FUNCTION public.perwalian_semester() RETURNS TABLE(ts integer, semester text, jumlah integer, tanpa_wali integer)
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  select s.ts, s.semester, count(*)::int, count(*) filter (where s.wali_id is null)::int
    from mahasiswa_semester s
   where boleh_perwalian_semua() or s.wali_id = me()
   group by s.ts, s.semester
   order by semester_ke(s.ts, s.semester) desc
$$;

CREATE FUNCTION public.perwalian_tugas() RETURNS jsonb
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  with kini as (
    select (now() at time zone 'Asia/Jakarta')::date as hari,
           case when extract(month from (now() at time zone 'Asia/Jakarta')) >= 9
                then extract(year from (now() at time zone 'Asia/Jakarta'))::int + 1
                else extract(year from (now() at time zone 'Asia/Jakarta'))::int end as ts,
           case when extract(month from (now() at time zone 'Asia/Jakarta')) between 3 and 8 then 'Genap' else 'Ganjil' end as sm
  ), x as (
    select s.nim, m.nama,
           (select count(*) from perwalian_catatan c where c.nim = s.nim and c.ts = s.ts and c.semester = s.semester) as n
      from mahasiswa_semester s join mahasiswa m on m.nim = s.nim, kini
     where s.ts = kini.ts and s.semester = kini.sm and s.wali_id = me()
  )
  select jsonb_build_object('ts', kini.ts, 'semester', kini.sm, 'hari', kini.hari,
           'awal', semester_awal(kini.ts, kini.sm), 'akhir', semester_akhir(kini.ts, kini.sm),
           'minimal', coalesce((select nilai::int from pengaturan where kunci = 'perwalian_minimal'), 2),
           'total', (select count(*) from x),
           'belum', coalesce((select jsonb_agg(jsonb_build_object('nim', x.nim, 'nama', x.nama, 'n', x.n) order by x.n, x.nama)
                               from x where x.n < coalesce((select nilai::int from pengaturan where kunci = 'perwalian_minimal'), 2)),
                             '[]'::jsonb))
    from kini
$$;

CREATE FUNCTION public.pintasan_saya_periksa() RETURNS trigger
    LANGUAGE plpgsql
    SET search_path TO 'public'
    AS $_$
declare h text;
begin
  foreach h in array coalesce(new.halaman, '{}') loop
    if h !~ '^[a-z0-9-]{1,60}\.html([?#][A-Za-z0-9=&_.#-]{0,60})?$' then raise exception 'Alamat pintasan tidak dikenal: %', left(h, 80); end if;
  end loop;
  if (select count(distinct x) from unnest(new.halaman) x) <> cardinality(new.halaman) then raise exception 'Pintasan ganda.'; end if;
  new.diperbarui := now();
  return new;
end $_$;

CREATE FUNCTION public.portofolio_ringkas() RETURNS jsonb
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  select jsonb_build_object(
    'kelas', coalesce((select jsonb_agg(jsonb_build_object('id', k.id, 'tahun_akademik', k.tahun_akademik, 'semester', k.semester,
        'kode_mk', k.kode_mk, 'kelas', k.kelas, 'dosen_email', k.dosen_email,
        'nilai', exists (select 1 from public.cpl_berkas c where c.kelas_id = k.id)))
      from public.cpl_kelas k
      where exists (select 1 from public.ref_mata_kuliah m where upper(m.kode) = upper(k.kode_mk)
                      and public.boleh_portofolio_baca(k.tahun_akademik, k.semester, m.kurikulum, m.kode))), '[]'::jsonb),
    'evaluasi', coalesce((select jsonb_agg(jsonb_build_object('tahun_akademik', e.tahun_akademik, 'semester', e.semester,
        'kode_mk', e.kode_mk, 'refleksi', e.rps_sesuai is not null))
      from public.evaluasi_mk e
      where exists (select 1 from public.ref_mata_kuliah m where upper(m.kode) = upper(e.kode_mk)
                      and public.boleh_portofolio_baca(e.tahun_akademik, e.semester, m.kurikulum, m.kode))), '[]'::jsonb))
$$;

CREATE FUNCTION public.portofolio_url(p_id bigint) RETURNS text
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare b public.portofolio_berkas;
begin
  select * into b from public.portofolio_berkas where id = p_id;
  if b.id is null or not public.boleh_portofolio_baca(b.tahun_akademik, b.semester, b.kurikulum, b.kode_mk) then
    raise exception 'Berkas portofolio tidak ditemukan atau Anda tidak berhak membukanya.'; end if;
  return b.url;
end $$;

CREATE FUNCTION public.prestasi_belum_verifikasi(p bigint) RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  select exists (select 1 from public.lkps_prestasi_mahasiswa r
    where r.id = p and r.status <> 'terverifikasi')
$$;

CREATE FUNCTION public.prestasi_milik(p bigint) RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  select exists (select 1 from public.lkps_prestasi_mahasiswa r
    where r.id = p and (r.dilaporkan_oleh = public.me() or public.nidn_saya() = any(r.pembimbing)))
$$;

CREATE FUNCTION public.prestasi_mirip(p_tahun integer) RETURNS TABLE(id bigint, nama_kegiatan text, capaian text, tingkat text, status text)
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  select r.id, r.nama_kegiatan, r.capaian, r.tingkat, r.status
    from public.lkps_prestasi_mahasiswa r
   where public.me() is not null and r.tahun = p_tahun and r.status <> 'ditolak'
$$;

CREATE FUNCTION public.rapat_baca(r bigint) RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  select public.me() is not null and exists (select 1 from public.rapat x where x.id = r and (
    not x.terbatas or x.dibuat_oleh = public.me() or public.lihat_semua_hibah()
    or exists (select 1 from public.rapat_peserta p where p.rapat_id = r and p.dosen_id = public.me())
    or exists (select 1 from public.rapat_tindak t where t.rapat_id = r and t.pj_dosen_id = public.me())))
$$;

CREATE FUNCTION public.rapat_buka_hadir(p_token text) RETURNS jsonb
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  select jsonb_build_object('judul', r.judul, 'tanggal', r.tanggal, 'tempat', r.tempat, 'sampai', r.hadir_sampai,
    'jumlah', (select count(*) from public.rapat_peserta p where p.rapat_id = r.id and p.hadir),
    'dosen', coalesce((select jsonb_agg(jsonb_build_object('id', d.id, 'nama', d.nama) order by d.nama)
       from public.dosen d where d.aktif and d.peran <> 'asesor'), '[]'::jsonb),
    'sudah', coalesce((select jsonb_agg(p.dosen_id) from public.rapat_peserta p
       where p.rapat_id = r.id and p.dosen_id is not null and p.hadir), '[]'::jsonb))
  from public.rapat r
  where length(coalesce(p_token, '')) >= 32 and r.token_hadir = p_token and r.hadir_sampai > now()
$$;

CREATE FUNCTION public.rapat_draf_kosong(p_id bigint) RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  select exists (select 1 from rapat r where r.id = p_id and r.status = 'draf' and coalesce(trim(r.pembahasan), '') = '')
     and not exists (select 1 from rapat_tindak t where t.rapat_id = p_id)
     and not exists (select 1 from rapat_peserta p where p.rapat_id = p_id and p.cara = 'daring');
$$;

CREATE FUNCTION public.rapat_editor(r bigint) RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  select public.is_admin() or exists (select 1 from public.rapat x where x.id = r and x.dibuat_oleh = public.me())
$$;

CREATE FUNCTION public.rapat_hadir(p_token text, p_dosen uuid, p_nama text, p_instansi text, p_klien uuid) RETURNS text
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare
  r public.rapat;
  d public.dosen;
  n text := trim(coalesce(p_nama, ''));
begin
  select * into r from public.rapat
   where length(coalesce(p_token, '')) >= 32 and token_hadir = p_token and hadir_sampai > now();
  if not found then raise exception 'Daftar hadir rapat ini tidak sedang dibuka.'; end if;
  if (select count(*) from public.rapat_peserta where rapat_id = r.id) >= 300 then
    raise exception 'Daftar hadir sudah penuh.';
  end if;
  if p_dosen is not null then
    select * into d from public.dosen where id = p_dosen and aktif and peran <> 'asesor';
    if not found then raise exception 'Nama dosen tidak dikenal.'; end if;
    if exists (select 1 from public.rapat_peserta where rapat_id = r.id and dosen_id = d.id) then
      update public.rapat_peserta set hadir = true where rapat_id = r.id and dosen_id = d.id;
      return 'sudah';
    end if;
    insert into public.rapat_peserta (rapat_id, dosen_id, nama, cara, klien)
      values (r.id, d.id, d.nama, 'daring', null);
    return 'tercatat';
  end if;
  if length(n) < 2 or length(n) > 120 then raise exception 'Isi nama lengkap.'; end if;
  if p_klien is not null and exists (select 1 from public.rapat_peserta where rapat_id = r.id and klien = p_klien) then
    return 'sudah';
  end if;
  if exists (select 1 from public.rapat_peserta where rapat_id = r.id and dosen_id is null and lower(nama) = lower(n)) then
    return 'sudah';
  end if;
  insert into public.rapat_peserta (rapat_id, nama, instansi, cara, klien)
    values (r.id, n, nullif(trim(coalesce(p_instansi, '')), ''), 'daring', p_klien);
  return 'tercatat';
end $$;

CREATE FUNCTION public.rapat_isi(p_id bigint) RETURNS jsonb
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  select case when public.rapat_isi_boleh(p_id)
    then jsonb_build_object('boleh', true, 'pembahasan', (select pembahasan from public.rapat where id = p_id))
    else jsonb_build_object('boleh', false, 'pembahasan', null) end
$$;

CREATE FUNCTION public.rapat_isi_boleh(r bigint) RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  select public.rapat_baca(r) and exists (select 1 from public.rapat x where x.id = r and (
    x.status = 'final' or x.dibuat_oleh = public.me() or public.lihat_semua_hibah()
    or exists (select 1 from public.rapat_peserta p where p.rapat_id = r and p.dosen_id = public.me())
    or exists (select 1 from public.rapat_tindak t where t.rapat_id = r and t.pj_dosen_id = public.me())))
$$;

CREATE FUNCTION public.rapikan_kata_kunci(j jsonb) RETURNS text[]
    LANGUAGE plpgsql IMMUTABLE
    SET search_path TO 'public'
    AS $$
declare
  x text;
  hasil text[] := '{}';
begin
  if j is null or jsonb_typeof(j) <> 'array' then return null; end if;
  for x in select regexp_replace(trim(v), '\s+', ' ', 'g') from jsonb_array_elements_text(j) v loop
    if x <> '' and length(x) <= 60
       and not exists (select 1 from unnest(hasil) o where lower(o) = lower(x)) then
      hasil := hasil || x;
    end if;
    exit when cardinality(hasil) >= 10;
  end loop;
  return nullif(hasil, '{}');
end $$;

CREATE FUNCTION public.rapikan_tautan_lain(x jsonb) RETURNS jsonb
    LANGUAGE sql IMMUTABLE
    SET search_path TO 'public'
    AS $_$
  select case when jsonb_typeof(x) <> 'array' then null else (
    select nullif(coalesce(jsonb_agg(jsonb_build_object('label', t.label, 'url', t.url) order by t.n), '[]'::jsonb), '[]'::jsonb)
    from (
      select n, left(trim(e ->> 'label'), 60) as label, trim(e ->> 'url') as url
      from jsonb_array_elements(x) with ordinality as a(e, n)
      where jsonb_typeof(e) = 'object'
        and length(trim(coalesce(e ->> 'label', ''))) > 0
        and trim(coalesce(e ->> 'url', '')) ~ '^https://[^[:space:]]+$'
        and length(trim(e ->> 'url')) <= 500
      order by n limit 5
    ) t) end
$_$;

CREATE FUNCTION public.rapikan_topik_keahlian(j jsonb) RETURNS text[]
    LANGUAGE plpgsql STABLE
    SET search_path TO 'public'
    AS $$
declare
  x text;
  hasil text[] := '{}';
begin
  if j is null or jsonb_typeof(j) <> 'array' then return null; end if;
  for x in select upper(trim(v)) from jsonb_array_elements_text(j) v loop
    if not (x = any(hasil))
       and exists (select 1 from public.ref_topik_keahlian t where t.kode = x and t.aktif) then
      hasil := hasil || x;
    end if;
    exit when cardinality(hasil) >= 15;
  end loop;
  return nullif(hasil, '{}');
end $$;

CREATE FUNCTION public.rbk_prodi() RETURNS TABLE(tahun_akademik text, rbk numeric, rbk_lebih numeric, n_dosen integer, n_lengkap integer)
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  with per as (
    select b.tahun_akademik as ta, b.nidn, count(*) as n,
      sum(coalesce(b.sks_pendidikan, 0) + coalesce(b.sks_ps_lain_dalam, 0) + coalesce(b.sks_ps_lain_luar, 0)
        + coalesce(b.sks_penelitian, 0) + coalesce(b.sks_pkm, 0) + coalesce(b.sks_penunjang, 0)) as sks,
      sum(coalesce(b.sks_lebih_pendidikan, 0) + coalesce(b.sks_lebih_penelitian, 0)
        + coalesce(b.sks_lebih_pkm, 0) + coalesce(b.sks_lebih_penunjang, 0)) as lebih
    from public.lkps_bkd b join public.dosen d on d.nidn = b.nidn
    where public.me() is not null and d.dtps and d.peran <> 'asesor' and b.verifikasi = 'terverifikasi'
    group by 1, 2)
  select p.ta, round(avg(p.sks / 2), 4), round(avg((p.sks + p.lebih) / 2), 4),
         count(*)::int, (count(*) filter (where p.n = 2))::int
  from per p group by 1
$$;

CREATE FUNCTION public.rekap_evaluasi() RETURNS TABLE(tahun_akademik text, semester text, jumlah integer, ber_edom integer, rerata_edom numeric, di_bawah_ambang integer, bawah_bertindak integer, rps_terisi integer, tindak integer, tindak_selesai integer)
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  with amb as (select coalesce((select nilai::numeric from public.pengaturan where kunci = 'ambang_edom'), 3.00) a)
  select e.tahun_akademik, e.semester, count(*)::int, count(e.edom)::int, round(avg(e.edom), 2),
         count(*) filter (where e.edom < (select a from amb))::int,
         count(*) filter (where e.edom < (select a from amb)
           and exists (select 1 from public.evaluasi_tindak t where t.evaluasi_id = e.id))::int,
         count(e.rps_sesuai)::int,
         coalesce(sum((select count(*) from public.evaluasi_tindak t where t.evaluasi_id = e.id)), 0)::int,
         coalesce(sum((select count(*) from public.evaluasi_tindak t where t.evaluasi_id = e.id and t.status = 'selesai')), 0)::int
  from public.evaluasi_mk e
  where public.me() is not null
  group by 1, 2 order by 1 desc, 2 desc;
$$;

CREATE FUNCTION public.rekap_masukan_publik() RETURNS jsonb
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  with m as (select * from masukan_mahasiswa where dikirim >= now() - interval '12 months')
  select jsonb_build_object(
    'dari', ((now() - interval '12 months') at time zone 'Asia/Jakarta')::date,
    'per_jenis', (select coalesce(jsonb_agg(jsonb_build_object('jenis', jenis, 'masuk', masuk, 'selesai', selesai,
                    'proses', proses, 'rerata_hari', rerata_hari) order by jenis), '[]'::jsonb) from (
                    select jenis, count(*)::int masuk, count(*) filter (where status = 'selesai')::int selesai,
                           count(*) filter (where status = 'ditindaklanjuti')::int proses,
                           round(avg(extract(epoch from selesai_pada - dikirim) / 86400) filter (where status = 'selesai'), 1) rerata_hari
                      from m group by jenis) x),
    'per_kategori', (select coalesce(jsonb_object_agg(kategori, n), '{}'::jsonb) from (
                    select kategori, count(*)::int n from m where kategori is not null group by kategori) y),
    'tindakan', (select coalesce(jsonb_agg(jsonb_build_object('tanggal', (selesai_pada at time zone 'Asia/Jakarta')::date,
                    'jenis', jenis, 'kategori', kategori, 'tindak', tindak_publik) order by selesai_pada desc), '[]'::jsonb) from (
                    select * from m where status = 'selesai' and tindak_publik is not null order by selesai_pada desc limit 30) z));
$$;

CREATE FUNCTION public.rekap_nilai_layanan_publik() RETURNS jsonb
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  with n as (select * from layanan_nilai where dinilai >= now() - interval '12 months')
  select jsonb_build_object(
    'dari', ((now() - interval '12 months') at time zone 'Asia/Jakarta')::date,
    'n', (select count(*)::int from n), 'rerata', (select round(avg(skor), 2) from n),
    'per_jenis', (select coalesce(jsonb_agg(jsonb_build_object('jenis', jenis, 'n', c, 'rerata', r, 'sebaran', s) order by jenis), '[]'::jsonb)
      from (select jenis, count(*)::int c, round(avg(skor), 2) r,
                   jsonb_build_array(count(*) filter (where skor = 1), count(*) filter (where skor = 2), count(*) filter (where skor = 3),
                                     count(*) filter (where skor = 4), count(*) filter (where skor = 5)) s
              from n group by jenis) x));
$$;

CREATE FUNCTION public.rps_ajukan(p_kurikulum text, p_kode text, p_catatan text DEFAULT NULL::text) RETURNS text
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare r mk_rps; v_catatan text := nullif(btrim(coalesce(p_catatan, '')), '');
begin
  if not boleh_susun_mk(p_kurikulum, p_kode) then raise exception 'RPS diajukan koordinator MK ini (atau Kaprodi/admin).'; end if;
  select * into r from mk_rps where kurikulum = p_kurikulum and kode_mk = p_kode for update;
  if r.kode_mk is null then raise exception 'Simpan RPS dulu.'; end if;
  if r.status = 'diajukan' then raise exception 'RPS sudah diajukan; menunggu pemeriksaan Kaprodi.'; end if;
  if r.status = 'disahkan' then raise exception 'RPS sudah disahkan dan belum diubah.'; end if;
  if r.revisi > 0 and v_catatan is null then raise exception 'Tulis ringkasan perubahan (masuk daftar revisi RPS).'; end if;
  perform set_config('rps.fungsi', '1', true);
  update mk_rps set status = 'diajukan' where kurikulum = p_kurikulum and kode_mk = p_kode;
  insert into mk_rps_pengesahan (kurikulum, kode_mk, aksi, oleh_id, oleh_nama, catatan, revisi)
  values (p_kurikulum, p_kode, 'ajukan', me(), (select coalesce(nama_gelar, nama) from dosen where id = me()), left(v_catatan, 2000), r.revisi);
  return 'diajukan';
end $$;

CREATE FUNCTION public.rps_b_berubah() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
begin
  if tg_op = 'UPDATE' and new.data is not distinct from old.data then return null; end if;
  update mk_rps set status = 'draf'
   where kurikulum = new.kurikulum and kode_mk = new.kode_mk and status = 'disahkan'
     and (sah -> 'struktur') is distinct from new.data;
  return null;
end $$;

CREATE FUNCTION public.rps_boleh_saya() RETURNS TABLE(kurikulum text, kode_mk text)
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  select m.kurikulum, m.kode from public.ref_mata_kuliah m where public.koordinator_mk_saya(m.kurikulum, m.kode)
$$;

CREATE FUNCTION public.rps_dokumen(p_kode uuid) RETURNS jsonb
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  select jsonb_build_object(
    'mk', (select jsonb_build_object('kurikulum', m.kurikulum, 'kode', m.kode, 'nama', m.nama, 'sks', m.sks, 'sks_kuliah', m.sks_kuliah,
             'sks_praktikum', m.sks_praktikum, 'semester', m.semester, 'sifat', m.sifat, 'capstone', m.capstone)
           from ref_mata_kuliah m where m.kurikulum = r.kurikulum and m.kode = r.kode_mk),
    'rps', jsonb_build_object('status', r.status, 'revisi', r.revisi, 'sah', r.sah, 'sah_pada', r.sah_pada, 'sah_oleh', r.sah_oleh,
             'sah_atas_nama', r.sah_atas_nama, 'tetap_pada', r.tetap_pada, 'tetap_oleh', r.tetap_oleh, 'tetap_atas_nama', r.tetap_atas_nama,
             'kode_verifikasi', r.kode_verifikasi),
    'log', (select coalesce(jsonb_agg(jsonb_build_object('aksi', l.aksi, 'waktu', l.waktu, 'oleh_id', l.oleh_id, 'oleh_nama', l.oleh_nama,
             'catatan', l.catatan, 'revisi', l.revisi) order by l.id), '[]'::jsonb)
           from mk_rps_pengesahan l where l.kurikulum = r.kurikulum and l.kode_mk = r.kode_mk and l.aksi in ('ajukan', 'sahkan', 'tetapkan')
             and l.waktu <= coalesce(r.tetap_pada, r.sah_pada)),
    'dosen', (select coalesce(jsonb_agg(jsonb_build_object('id', d.id, 'nama', d.nama, 'nama_gelar', d.nama_gelar, 'nip', d.nip)), '[]'::jsonb)
           from dosen d where d.id::text in (r.sah -> 'rps' ->> 'pengembang', r.sah_oleh::text, r.sah_atas_nama::text, r.tetap_oleh::text,
             r.tetap_atas_nama::text)),
    'cpl', (select coalesce(jsonb_agg(jsonb_build_object('kurikulum', c.kurikulum, 'kode', c.kode, 'rumusan', c.rumusan, 'indikator', c.indikator,
             'urutan', c.urutan)), '[]'::jsonb) from ref_cpl c where c.kurikulum = r.kurikulum),
    'peta_cpl', (select coalesce(jsonb_agg(jsonb_build_object('kurikulum', p.kurikulum, 'kode_mk', p.kode_mk, 'cpl', p.cpl, 'indikator', p.indikator)),
             '[]'::jsonb) from ref_mk_cpl p where p.kurikulum = r.kurikulum and p.kode_mk = r.kode_mk),
    'sebutan', jsonb_build_object('kaprodi', sebutan_pada(r.sah_atas_nama, 'kaprodi', r.sah_pada),
             'dekan', case when r.tetap_pada is null then null else sebutan_pada(r.tetap_atas_nama, 'dekan', r.tetap_pada) end),
    'tanggal', jsonb_build_object('ganjil', (select nilai from pengaturan where kunci = 'rps_tanggal_ganjil'),
             'genap', (select nilai from pengaturan where kunci = 'rps_tanggal_genap')),
    'dekan_aktif', pejabat_aktif('dekan') is not null)
  from mk_rps r where r.kode_verifikasi = p_kode and r.sah is not null
$$;

CREATE FUNCTION public.rps_pasang_tautan(p_kurikulum text, p_kode text, p_situs text) RETURNS text
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $_$
declare r mk_rps;
begin
  if not (koordinator_aktif('kaprodi') or koordinator_aktif('dekan') or is_admin()) then
    raise exception 'Tautan dokumen RPS dipasang Kaprodi, Dekan, atau admin.'; end if;
  if coalesce(p_situs, '') !~ '^https://\S+/$' then raise exception 'Alamat situs tidak sah (harus https://.../).'; end if;
  select * into r from mk_rps where kurikulum = p_kurikulum and kode_mk = p_kode;
  if r.kode_mk is null or r.status <> 'disahkan' or r.kode_verifikasi is null then return 'belum_disahkan'; end if;
  if r.tetap_pada is null and pejabat_aktif('dekan') is not null then return 'menunggu_dekan'; end if;
  update ref_mata_kuliah set rps_url = p_situs || 'verifikasi-rps.html?k=' || r.kode_verifikasi, rps_ada = true,
         oleh = coalesce(auth.jwt() ->> 'email', oleh), diperbarui = now()
   where kurikulum = p_kurikulum and kode = p_kode;
  return 'terpasang';
end $_$;

CREATE FUNCTION public.rps_putuskan(p_kurikulum text, p_kode text, p_aksi text, p_catatan text DEFAULT NULL::text, p_url text DEFAULT NULL::text) RETURNS text
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $_$
declare r mk_rps; v_catatan text := nullif(btrim(coalesce(p_catatan, '')), ''); v_url text := nullif(btrim(coalesce(p_url, '')), '');
  v_sendiri boolean; v_kaprodi uuid;
begin
  v_kaprodi := coalesce(pejabat_pada('kaprodi', rps_tanggal_acuan(p_kurikulum, p_kode)), pejabat_aktif('kaprodi'));
  if not (koordinator_aktif('kaprodi') or is_admin() or me() = v_kaprodi) then
    raise exception 'RPS diperiksa dan disahkan Kaprodi pada periode tanggal RPS, Kaprodi aktif, atau admin atas nama Kaprodi (Penugasan koordinator).'; end if;
  if v_kaprodi is null then raise exception 'Kaprodi aktif belum ditetapkan (Admin › Penugasan koordinator).'; end if;
  select * into r from mk_rps where kurikulum = p_kurikulum and kode_mk = p_kode for update;
  if r.kode_mk is null or r.status <> 'diajukan' then raise exception 'RPS tidak sedang diajukan.'; end if;
  if p_aksi not in ('sahkan', 'kembalikan') then raise exception 'Aksi tidak dikenal.'; end if;
  if p_aksi = 'kembalikan' and v_catatan is null then raise exception 'Tulis catatan untuk dosen.'; end if;
  if v_url is not null and v_url !~* '^https://\S+$' then raise exception 'Tautan RPS harus diawali https://'; end if;
  -- 114: Kaprodi yang juga penyusun ditandai (dihitung terhadap Kaprodi tercantum, bukan pelaku admin).
  v_sendiri := case when me() = v_kaprodi then boleh_rps(p_kurikulum, p_kode)
                    else coalesce((select (m.pengampu @> array[(select nidn from dosen where id = v_kaprodi)]) from ref_mata_kuliah m
                                    where m.kurikulum = p_kurikulum and m.kode = p_kode), false) end
            or coalesce((select l.oleh_id = v_kaprodi from mk_rps_pengesahan l
                          where l.kurikulum = p_kurikulum and l.kode_mk = p_kode and l.aksi = 'ajukan' order by l.id desc limit 1), false);
  perform set_config('rps.fungsi', '1', true);
  if p_aksi = 'kembalikan' then
    update mk_rps set status = 'dikembalikan' where kurikulum = p_kurikulum and kode_mk = p_kode;
  else
    update mk_rps set status = 'disahkan', revisi = r.revisi + 1, sah_pada = now(), sah_oleh = me(), sah_atas_nama = v_kaprodi,
           tetap_pada = null, tetap_oleh = null, tetap_atas_nama = null, kode_verifikasi = gen_random_uuid(),
           sah = jsonb_build_object('rps', r.data, 'struktur', (select s.data from mk_struktur s where s.kurikulum = p_kurikulum and s.kode_mk = p_kode),
                               'kaprodi_penyusun', v_sendiri)
     where kurikulum = p_kurikulum and kode_mk = p_kode;
    update ref_mata_kuliah set rps_ada = true, rps_9_komponen = true,
           oleh = coalesce(auth.jwt() ->> 'email', oleh), diperbarui = now()
     where kurikulum = p_kurikulum and kode = p_kode;
  end if;
  insert into mk_rps_pengesahan (kurikulum, kode_mk, aksi, oleh_id, oleh_nama, catatan, revisi, penyusun_sendiri, atas_nama_id, atas_nama_nama)
  values (p_kurikulum, p_kode, p_aksi, me(), (select coalesce(nama_gelar, nama) from dosen where id = me()), left(v_catatan, 2000),
          case when p_aksi = 'sahkan' then r.revisi + 1 else r.revisi end, p_aksi = 'sahkan' and v_sendiri,
          v_kaprodi, (select coalesce(nama_gelar, nama) from dosen where id = v_kaprodi));
  return case when p_aksi = 'sahkan' then 'disahkan' else 'dikembalikan' end;
end $_$;

CREATE FUNCTION public.rps_review_batal(p_kurikulum text, p_kode text, p_dosen uuid) RETURNS text
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
begin
  if not (koordinator_aktif('kaprodi') or is_admin()) then
    raise exception 'Penunjukan reviewer diubah Kaprodi aktif atau admin.'; end if;
  if exists (select 1 from mk_rps_review where kurikulum = p_kurikulum and kode_mk = p_kode and reviewer_id = p_dosen
               and kirim_pada is not null) then
    raise exception 'Review sudah dikirim; penunjukan tidak dapat dibatalkan.'; end if;
  delete from mk_rps_review where kurikulum = p_kurikulum and kode_mk = p_kode and reviewer_id = p_dosen;
  return 'dibatalkan';
end $$;

CREATE FUNCTION public.rps_review_hari() RETURNS integer
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  select coalesce((select nilai::int from pengaturan where kunci = 'rps_review_hari' and nilai > 0 and nilai <= 365), 14)
$$;

CREATE FUNCTION public.rps_review_mk(p_kurikulum text, p_kode text) RETURNS jsonb
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  select case when me() is null then '[]'::jsonb else coalesce(jsonb_agg(jsonb_build_object(
      'reviewer_id', v.reviewer_id, 'nama', coalesce(d.nama_gelar, d.nama), 'saya', v.reviewer_id = me(),
      'ditunjuk_pada', v.ditunjuk_pada, 'kirim_pada', v.kirim_pada, 'diperbarui', v.diperbarui, 'revisi', v.revisi,
      'dikabari_pada', v.dikabari_pada,
      'tenggat', ((v.ditunjuk_pada at time zone 'Asia/Jakarta')::date + rps_review_hari())::text,
      'sama', v.sidik is not null and v.sidik = (select md5(r.data::text) from mk_rps r where r.kurikulum = v.kurikulum and r.kode_mk = v.kode_mk),
      'kesimpulan', case when v.kirim_pada is not null or v.reviewer_id = me() then v.kesimpulan end,
      'skor', case when v.kirim_pada is not null or v.reviewer_id = me() then v.skor end,
      'catatan', case when v.kirim_pada is not null or v.reviewer_id = me() then v.catatan end,
      'umum', case when v.kirim_pada is not null or v.reviewer_id = me() then v.umum end,
      'tanggapan', case when v.kirim_pada is not null then v.tanggapan end,
      'tanggapan_umum', case when v.kirim_pada is not null then v.tanggapan_umum end,
      'tanggapan_pada', v.tanggapan_pada,
      'tanggapan_oleh', (select coalesce(t.nama_gelar, t.nama) from dosen t where t.id = v.tanggapan_oleh))
      order by v.ditunjuk_pada), '[]'::jsonb) end
    from mk_rps_review v join dosen d on d.id = v.reviewer_id
   where v.kurikulum = p_kurikulum and v.kode_mk = p_kode
$$;

CREATE FUNCTION public.rps_review_rekap() RETURNS jsonb
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  select case when me() is null then '[]'::jsonb else coalesce((select jsonb_agg(jsonb_build_object(
      'kurikulum', x.kurikulum, 'kode_mk', x.kode_mk, 'ditunjuk', x.n, 'terkirim', x.k, 'kesimpulan', x.kes, 'rerata', x.rr, 'ditanggapi', x.t))
    from (select v.kurikulum, v.kode_mk, count(*) as n, count(v.kirim_pada) as k,
                 coalesce(jsonb_agg(v.kesimpulan) filter (where v.kirim_pada is not null), '[]'::jsonb) as kes,
                 round(avg((select avg(e.value::numeric) from jsonb_each_text(v.skor) e)) filter (where v.kirim_pada is not null), 2) as rr,
                 count(*) filter (where v.kirim_pada is not null and v.tanggapan_pada >= v.kirim_pada) as t
            from mk_rps_review v group by v.kurikulum, v.kode_mk) x), '[]'::jsonb) end
$$;

CREATE FUNCTION public.rps_review_simpan(p_kurikulum text, p_kode text, p_skor jsonb, p_catatan jsonb, p_umum text, p_kesimpulan text, p_kirim boolean) RETURNS text
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare r mk_rps;
begin
  if not exists (select 1 from mk_rps_review where kurikulum = p_kurikulum and kode_mk = p_kode and reviewer_id = me()) then
    raise exception 'Anda tidak ditunjuk sebagai reviewer RPS ini.'; end if;
  if jsonb_typeof(coalesce(p_skor, '{}')) <> 'object' or exists (select 1 from jsonb_each(coalesce(p_skor, '{}')) e
       where jsonb_typeof(e.value) <> 'number' or (e.value)::text not in ('1', '2', '3', '4')) then
    raise exception 'Skor tiap butir harus 1, 2, 3, atau 4.'; end if;
  if jsonb_typeof(coalesce(p_catatan, '{}')) <> 'object' or exists (select 1 from jsonb_each(coalesce(p_catatan, '{}')) e
       where jsonb_typeof(e.value) <> 'string') then
    raise exception 'Catatan per butir harus teks.'; end if;
  select * into r from mk_rps where kurikulum = p_kurikulum and kode_mk = p_kode;
  if p_kirim then
    if r.kode_mk is null then raise exception 'RPS MK ini belum diisi; belum ada yang direview.'; end if;
    if p_kesimpulan is null then raise exception 'Pilih kesimpulan review sebelum mengirim.'; end if;
    if coalesce(p_skor, '{}') = '{}'::jsonb then raise exception 'Isi skor butir penilaian sebelum mengirim.'; end if;
  end if;
  update mk_rps_review set skor = coalesce(p_skor, '{}'), catatan = coalesce(p_catatan, '{}'), umum = nullif(btrim(p_umum), ''),
         kesimpulan = p_kesimpulan, diperbarui = now(),
         kirim_pada = case when p_kirim then now() else kirim_pada end,
         revisi = case when p_kirim then r.revisi else revisi end,
         sidik = case when p_kirim then md5(r.data::text) else sidik end
   where kurikulum = p_kurikulum and kode_mk = p_kode and reviewer_id = me();
  return case when p_kirim then 'dikirim' else 'disimpan' end;
end $$;

CREATE FUNCTION public.rps_review_tanggapi(p_kurikulum text, p_kode text, p_reviewer uuid, p_tanggapan jsonb, p_umum text) RETURNS text
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
begin
  if not boleh_rps(p_kurikulum, p_kode) then
    raise exception 'Review ditanggapi dosen penyusun RPS ini (koordinator MK atau dosen pengampu).'; end if;
  if not exists (select 1 from mk_rps_review where kurikulum = p_kurikulum and kode_mk = p_kode and reviewer_id = p_reviewer
                   and kirim_pada is not null) then
    raise exception 'Review ini belum dikirim reviewer.'; end if;
  if jsonb_typeof(coalesce(p_tanggapan, '{}')) <> 'object' or exists (select 1 from jsonb_each(coalesce(p_tanggapan, '{}')) e
       where jsonb_typeof(e.value) <> 'object'
          or coalesce(e.value ->> 'status', '') not in ('diperbaiki', 'sebagian', 'tidak_diubah')
          or jsonb_typeof(coalesce(e.value -> 'teks', '""')) <> 'string') then
    raise exception 'Tanggapan tiap butir: status diperbaiki, sebagian, atau tidak_diubah, dengan uraian teks.'; end if;
  update mk_rps_review set tanggapan = coalesce(p_tanggapan, '{}'), tanggapan_umum = nullif(btrim(p_umum), ''),
         tanggapan_pada = now(), tanggapan_oleh = me()
   where kurikulum = p_kurikulum and kode_mk = p_kode and reviewer_id = p_reviewer;
  return 'ditanggapi';
end $$;

CREATE FUNCTION public.rps_review_tunjuk(p_kurikulum text, p_kode text, p_dosen uuid) RETURNS text
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
begin
  if not (koordinator_aktif('kaprodi') or is_admin()) then
    raise exception 'Reviewer RPS ditunjuk Kaprodi aktif atau admin.'; end if;
  if not exists (select 1 from ref_mata_kuliah where kurikulum = p_kurikulum and kode = p_kode) then
    raise exception 'Mata kuliah % % tidak ada.', p_kurikulum, p_kode; end if;
  if not exists (select 1 from dosen where id = p_dosen) then raise exception 'Dosen tidak dikenal.'; end if;
  if exists (select 1 from mk_rps where kurikulum = p_kurikulum and kode_mk = p_kode and data ->> 'pengembang' = p_dosen::text) then
    raise exception 'Dosen pengembang RPS ini tidak dapat menjadi reviewernya.'; end if;
  insert into mk_rps_review (kurikulum, kode_mk, reviewer_id, ditunjuk_oleh)
  values (p_kurikulum, p_kode, p_dosen, me()) on conflict (kurikulum, kode_mk, reviewer_id) do nothing;
  return 'ditunjuk';
end $$;

CREATE FUNCTION public.rps_review_undangan(p_kurikulum text, p_kode text, p_reviewer uuid) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare v mk_rps_review; d dosen; nm text;
begin
  if not (koordinator_aktif('kaprodi') or is_admin()) then
    raise exception 'Email undangan reviewer dikirim Kaprodi aktif atau admin.'; end if;
  select * into v from mk_rps_review where kurikulum = p_kurikulum and kode_mk = p_kode and reviewer_id = p_reviewer;
  if v.id is null then raise exception 'Dosen ini tidak ditunjuk sebagai reviewer RPS ini.'; end if;
  if v.kirim_pada is not null then raise exception 'Review sudah dikirim; undangan tidak perlu dikirim lagi.'; end if;
  select * into d from dosen where id = p_reviewer;
  if coalesce(btrim(d.email), '') = '' then raise exception 'Reviewer belum punya email di data dosen.'; end if;
  select m.nama into nm from ref_mata_kuliah m where m.kurikulum = p_kurikulum and m.kode = p_kode;
  update mk_rps_review set dikabari_pada = now() where id = v.id;
  return jsonb_build_object('email', d.email, 'nama', coalesce(d.nama_gelar, d.nama), 'kurikulum', p_kurikulum, 'kode_mk', p_kode,
    'nama_mk', nm, 'tenggat', ((v.ditunjuk_pada at time zone 'Asia/Jakarta')::date + rps_review_hari())::text,
    'penunjuk', (select coalesce(x.nama_gelar, x.nama) from dosen x where x.id = me()));
end $$;

CREATE FUNCTION public.rps_tanggal_acuan(p_kurikulum text, p_kode text) RETURNS date
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $_$
declare v_sem text; v_par text; v_n numeric; v_t text;
begin
  select coalesce((select m.semester::text from ref_mata_kuliah m where m.kurikulum = p_kurikulum and m.kode = p_kode),
                  (select r.data -> 'identitas' ->> 'semester' from mk_rps r where r.kurikulum = p_kurikulum and r.kode_mk = p_kode))
    into v_sem;
  v_sem := btrim(coalesce(v_sem, ''));
  v_par := case when v_sem ~ '^[1-8]$' then case when v_sem::int % 2 = 1 then 'ganjil' else 'genap' end
                when lower(v_sem) in ('ganjil', 'genap') then lower(v_sem) end;
  if v_par is not null then
    select p.nilai into v_n from pengaturan p where p.kunci = 'rps_tanggal_' || v_par;
    if v_n is not null and v_n::bigint::text ~ '^\d{8}$' then
      begin return to_date(v_n::bigint::text, 'YYYYMMDD'); exception when others then null; end;
    end if;
  end if;
  select r.data -> 'identitas' ->> 'tanggal' into v_t from mk_rps r where r.kurikulum = p_kurikulum and r.kode_mk = p_kode;
  if v_t ~ '^\d{4}-\d{2}-\d{2}' then
    begin return left(v_t, 10)::date; exception when others then null; end;
  end if;
  return (now() at time zone 'Asia/Jakarta')::date;
end $_$;

CREATE FUNCTION public.rps_tetapkan(p_kurikulum text, p_kode text) RETURNS text
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare r mk_rps; v_dekan uuid;
begin
  v_dekan := coalesce(pejabat_pada('dekan', rps_tanggal_acuan(p_kurikulum, p_kode)), pejabat_aktif('dekan'));
  if not (koordinator_aktif('dekan') or is_admin() or me() = v_dekan) then
    raise exception 'RPS ditetapkan Dekan pada periode tanggal RPS, Dekan aktif, atau admin atas nama Dekan (Penugasan koordinator).'; end if;
  if v_dekan is null then raise exception 'Dekan aktif belum ditetapkan (Admin › Penugasan koordinator).'; end if;
  select * into r from mk_rps where kurikulum = p_kurikulum and kode_mk = p_kode for update;
  if r.kode_mk is null or r.status <> 'disahkan' then raise exception 'RPS belum disahkan Kaprodi.'; end if;
  if r.tetap_pada is not null then raise exception 'RPS ini sudah ditetapkan.'; end if;
  perform set_config('rps.fungsi', '1', true);
  update mk_rps set tetap_pada = now(), tetap_oleh = me(), tetap_atas_nama = v_dekan,
         kode_verifikasi = coalesce(kode_verifikasi, gen_random_uuid())
   where kurikulum = p_kurikulum and kode_mk = p_kode;
  insert into mk_rps_pengesahan (kurikulum, kode_mk, aksi, oleh_id, oleh_nama, revisi, atas_nama_id, atas_nama_nama)
  values (p_kurikulum, p_kode, 'tetapkan', me(), (select coalesce(nama_gelar, nama) from dosen where id = me()), r.revisi,
          v_dekan, (select coalesce(nama_gelar, nama) from dosen where id = v_dekan));
  return 'ditetapkan';
end $$;

CREATE FUNCTION public.rps_unggah_ttd(p_kurikulum text, p_kode text, p_url text, p_nama text DEFAULT NULL::text) RETURNS text
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $_$
declare r mk_rps; v_url text := nullif(btrim(coalesce(p_url, '')), '');
begin
  if not (boleh_rps(p_kurikulum, p_kode) or is_admin()) then
    raise exception 'RPS bertanda tangan Dekan diunggah koordinator MK, dosen pengampu MK ini, atau admin prodi.'; end if;
  if v_url is null or v_url !~* '^https://\S+$' then raise exception 'Tautan berkas harus diawali https://'; end if;
  if not exists (select 1 from ref_mata_kuliah where kurikulum = p_kurikulum and kode = p_kode) then raise exception 'Mata kuliah tidak ditemukan.'; end if;
  select * into r from mk_rps where kurikulum = p_kurikulum and kode_mk = p_kode;
  if r.kode_mk is not null and r.revisi = 0 then raise exception 'RPS di situs belum disahkan Kaprodi; unggah setelah disahkan dan ditandatangani Dekan.'; end if;
  insert into mk_rps_ttd (kurikulum, kode_mk, url, nama, revisi, oleh)
  values (p_kurikulum, p_kode, v_url, left(nullif(btrim(coalesce(p_nama, '')), ''), 200), r.revisi, auth.jwt() ->> 'email');
  update ref_mata_kuliah set rps_url = v_url, rps_ada = true, oleh = coalesce(auth.jwt() ->> 'email', oleh), diperbarui = now()
   where kurikulum = p_kurikulum and kode = p_kode;
  return 'ok';
end $_$;

CREATE FUNCTION public.rps_verifikasi(p_kode uuid) RETURNS jsonb
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  select coalesce((
    select jsonb_build_object(
      'ditemukan', true, 'kurikulum', r.kurikulum, 'kode_mk', r.kode_mk,
      'nama_mk', (select m.nama from ref_mata_kuliah m where m.kurikulum = r.kurikulum and m.kode = r.kode_mk),
      'revisi', r.revisi, 'status', r.status, 'berlaku', r.status = 'disahkan',
      'sidik', md5(coalesce(r.sah::text, '')),
      'diajukan', (select jsonb_build_object('nama', l.oleh_nama, 'waktu', l.waktu) from mk_rps_pengesahan l
                    where l.kurikulum = r.kurikulum and l.kode_mk = r.kode_mk and l.aksi = 'ajukan' and l.waktu <= r.sah_pada
                    order by l.id desc limit 1),
      'disahkan', jsonb_build_object('waktu', r.sah_pada,
                    'atas_nama', (select coalesce(d.nama_gelar, d.nama) from dosen d where d.id = r.sah_atas_nama),
                    'sebutan', sebutan_pada(r.sah_atas_nama, 'kaprodi', r.sah_pada),
                    'oleh', (select coalesce(d.nama_gelar, d.nama) from dosen d where d.id = r.sah_oleh),
                    'diwakilkan', r.sah_oleh is distinct from r.sah_atas_nama),
      'ditetapkan', case when r.tetap_pada is null then null else jsonb_build_object('waktu', r.tetap_pada,
                    'atas_nama', (select coalesce(d.nama_gelar, d.nama) from dosen d where d.id = r.tetap_atas_nama),
                    'sebutan', sebutan_pada(r.tetap_atas_nama, 'dekan', r.tetap_pada),
                    'oleh', (select coalesce(d.nama_gelar, d.nama) from dosen d where d.id = r.tetap_oleh),
                    'diwakilkan', r.tetap_oleh is distinct from r.tetap_atas_nama) end)
      from mk_rps r where r.kode_verifikasi = p_kode), jsonb_build_object('ditemukan', false))
$$;

CREATE FUNCTION public.satukan_berkas(simpan text, buang text[]) RETURNS integer
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare
  k bigint; d bigint; n integer := 0; m integer;
begin
  if not public.is_admin() then raise exception 'Hanya admin.'; end if;
  if simpan is null or simpan !~* '^https?://' then raise exception 'Tautan yang dipertahankan tidak sah.'; end if;
  buang := array_remove(coalesce(buang, '{}'), simpan);
  if cardinality(buang) = 0 then return 0; end if;

  -- Catatan pustaka yang dipertahankan: yang sudah memakai `simpan`, yang paling lama.
  select id into k from public.dokumen where url = simpan order by id limit 1;
  for d in select id from public.dokumen
            where (url = any(buang) or url = simpan) and id is distinct from k order by id loop
    if k is null then
      update public.dokumen set url = simpan where id = d;
      k := d; n := n + 1;
      continue;
    end if;
    delete from public.lkps_bukti a where a.dokumen_id = d and exists (
      select 1 from public.lkps_bukti b where b.dokumen_id = k and b.tabel = a.tabel and b.baris_id = a.baris_id);
    update public.lkps_bukti set dokumen_id = k where dokumen_id = d;
    delete from public.butir_bukti a where a.dokumen_id = d and exists (
      select 1 from public.butir_bukti b where b.dokumen_id = k and b.butir = a.butir);
    update public.butir_bukti set dokumen_id = k where dokumen_id = d;
    update public.lkps_spmi_ppepp set dokumen_id = k             where dokumen_id = d;
    update public.lkps_spmi_ppepp set audit_dokumen_id = k       where audit_dokumen_id = d;
    update public.lkps_spmi_ppepp set rtm_dokumen_id = k         where rtm_dokumen_id = d;
    update public.lkps_spmi_ppepp set peningkatan_dokumen_id = k where peningkatan_dokumen_id = d;
    delete from public.dokumen where id = d;
    n := n + 1;
  end loop;

  update public.butir_bukti set url = simpan where url = any(buang); get diagnostics m = row_count; n := n + m;
  update public.karya_bukti set url = simpan where url = any(buang); get diagnostics m = row_count; n := n + m;
  update public.lkps_bukti  set url = simpan where url = any(buang); get diagnostics m = row_count; n := n + m;
  update public.karya set bukti_url = simpan where bukti_url = any(buang); get diagnostics m = row_count; n := n + m;
  return n;
end $$;

CREATE FUNCTION public.saya_dtps() RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  select coalesce((select d.dtps from public.dosen d where d.id = public.me()), false)
$$;

CREATE FUNCTION public.saya_masuk() RETURNS jsonb
    LANGUAGE sql STABLE
    SET search_path TO 'public'
    AS $$
  with i as (select public.id_dosen_login() as id)
  select jsonb_build_object(
    'dosen', (select to_jsonb(d) from public.dosen d, i where d.id = i.id),
    'koordinator', coalesce((select jsonb_agg(jsonb_build_object('jabatan', k.jabatan, 'laboratorium_id', k.laboratorium_id,
                                                                 'mulai', k.mulai, 'selesai', k.selesai))
                               from public.koordinator k, i where k.dosen_id = i.id), '[]'::jsonb))
$$;

CREATE FUNCTION public.sdm_kelola() RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  select public.is_admin() or public.koordinator_aktif('kaprodi')
$$;

CREATE FUNCTION public.sdm_rencana_rapikan() RETURNS trigger
    LANGUAGE plpgsql
    SET search_path TO 'public'
    AS $$
begin
  new.uraian := btrim(new.uraian);
  new.catatan := nullif(btrim(coalesce(new.catatan, '')), '');
  new.bukti_url := nullif(btrim(coalesce(new.bukti_url, '')), '');
  if new.status <> 'selesai' then new.selesai_pada := null; end if;
  new.diperbarui := now();
  new.oleh := coalesce(auth.jwt() ->> 'email', new.oleh);
  return new;
end;
$$;

CREATE FUNCTION public.sdm_tendik_daftar() RETURNS TABLE(id bigint, nama text, jabatan text, unit_kerja text)
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  select t.id, t.nama, t.jabatan, t.unit_kerja from lkps_tendik t
   where (public.sdm_kelola() or public.koordinator_aktif('gkm')) and coalesce(t.aktif, true) order by t.nama
$$;

CREATE FUNCTION public.sebutan_pada(p_dosen uuid, p_jabatan text, p_waktu timestamp with time zone) RETURNS text
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  select nullif(btrim(k.sebutan), '') from koordinator k
   where k.dosen_id = p_dosen and k.jabatan = p_jabatan and k.mulai <= p_waktu::date and (k.selesai is null or k.selesai >= p_waktu::date)
   order by k.mulai desc limit 1
$$;

CREATE FUNCTION public.semester_akhir(p_ts integer, p_sm text) RETURNS date
    LANGUAGE sql IMMUTABLE
    AS $$
  select case p_sm when 'Ganjil' then make_date(p_ts, 3, 1) when 'Genap' then make_date(p_ts, 9, 1) end
$$;

CREATE FUNCTION public.semester_awal(p_ts integer, p_sm text) RETURNS date
    LANGUAGE sql IMMUTABLE
    AS $$
  select case p_sm when 'Ganjil' then make_date(p_ts - 1, 9, 1) when 'Genap' then make_date(p_ts, 3, 1) end
$$;

CREATE FUNCTION public.semester_ke(p_ts integer, p_sm text) RETURNS integer
    LANGUAGE sql IMMUTABLE
    AS $$ select p_ts * 2 + case p_sm when 'Genap' then 1 else 0 end $$;

CREATE FUNCTION public.semester_kini_teks(OUT tahun_akademik text, OUT semester text) RETURNS record
    LANGUAGE sql STABLE
    AS $$
  select case when m >= 9 then y || '/' || (y + 1) else (y - 1) || '/' || y end,
         case when m >= 9 or m <= 2 then 'Ganjil' else 'Genap' end
    from (select extract(year from (now() at time zone 'Asia/Jakarta'))::int as y,
                 extract(month from (now() at time zone 'Asia/Jakarta'))::int as m) t
$$;

CREATE FUNCTION public.semester_kini_urut() RETURNS integer
    LANGUAGE sql STABLE
    AS $$
  select case when extract(month from current_date) >= 9 then extract(year from current_date)::int * 10 + 1
              when extract(month from current_date) <= 2 then (extract(year from current_date)::int - 1) * 10 + 1
              else (extract(year from current_date)::int - 1) * 10 + 2 end
$$;

CREATE FUNCTION public.semester_tanggal(d date) RETURNS TABLE(ta text, sm text)
    LANGUAGE sql IMMUTABLE
    AS $$
  select case when extract(month from d) >= 9 then extract(year from d)::int || '/' || (extract(year from d)::int + 1)
              else (extract(year from d)::int - 1) || '/' || extract(year from d)::int end,
         case when extract(month from d) >= 9 or extract(month from d) <= 2 then 'Ganjil' else 'Genap' end
$$;

CREATE FUNCTION public.semester_urut(p_ta text, p_sm text) RETURNS integer
    LANGUAGE sql IMMUTABLE
    AS $$
  select split_part(p_ta, '/', 1)::int * 10 + case p_sm when 'Ganjil' then 1 when 'Genap' then 2 else 3 end
$$;

CREATE FUNCTION public.setujui_ajuan_bkd(a bigint) RETURNS void
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $_$
declare
  boleh constant text[] := array['sks_pendidikan', 'sks_ps_lain_dalam', 'sks_ps_lain_luar', 'sks_penelitian',
    'sks_pkm', 'sks_penunjang', 'sks_lebih_pendidikan', 'sks_lebih_penelitian', 'sks_lebih_pkm',
    'sks_lebih_penunjang', 'bukti_url'];
  aj    public.ajuan_bkd;
  r     public.lkps_bkd;
  kolom text[];
begin
  if not public.is_admin() then raise exception 'Hanya admin.'; end if;
  select * into aj from public.ajuan_bkd where id = a and status = 'menunggu';
  if not found then raise exception 'Ajuan tidak ditemukan atau sudah diputuskan.'; end if;
  r := jsonb_populate_record(null::public.lkps_bkd, aj.data);
  select array_agg(x) into kolom from jsonb_object_keys(aj.data) x where x = any(boleh);
  if kolom is not null then
    execute format('update public.lkps_bkd set %s, diperbarui = now() where id = $2',
      (select string_agg(format('%1$I = ($1).%1$I', c), ', ') from unnest(kolom) c))
      using r, aj.bkd_id;
  end if;
  delete from public.ajuan_bkd where id = a;
end $_$;

CREATE FUNCTION public.setujui_ajuan_prestasi(a bigint) RETURNS void
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $_$
declare
  boleh constant text[] := array['nama_mahasiswa', 'nim', 'nama_kegiatan', 'penyelenggara',
    'bidang', 'bulan', 'tingkat', 'capaian', 'tahun', 'pembimbing', 'tampil_nama', 'cerita'];
  aj    public.ajuan_prestasi;
  r     public.lkps_prestasi_mahasiswa;
  kolom text[];
begin
  if not public.is_admin() then raise exception 'Hanya admin.'; end if;
  select * into aj from public.ajuan_prestasi where id = a and status = 'menunggu';
  if not found then raise exception 'Ajuan tidak ditemukan atau sudah diputuskan.'; end if;

  if aj.hapus then
    delete from public.lkps_prestasi_mahasiswa where id = aj.prestasi_id;   -- bukti dan ajuan ikut terhapus
    return;
  end if;

  r := jsonb_populate_record(null::public.lkps_prestasi_mahasiswa, aj.data);
  select array_agg(x) into kolom from jsonb_object_keys(aj.data) x where x = any(boleh);
  if kolom is not null then
    execute format('update public.lkps_prestasi_mahasiswa set %s, diperbarui = now() where id = $2',
      (select string_agg(format('%1$I = ($1).%1$I', c), ', ') from unnest(kolom) c))
      using r, aj.prestasi_id;
  end if;
  delete from public.ajuan_prestasi where id = a;
end $_$;

CREATE FUNCTION public.setujui_ajuan_ubah(a bigint) RETURNS void
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare
  aj public.ajuan_ubah;
  d  jsonb;
begin
  if not public.is_admin() then raise exception 'Hanya admin.'; end if;
  select * into aj from public.ajuan_ubah where id = a and status = 'menunggu';
  if not found then raise exception 'Ajuan tidak ditemukan atau sudah diputuskan.'; end if;

  if aj.jenis = 'karya' then
    perform public._terapkan_karya(aj.karya_id, aj.data);
  else
    d := aj.data;
    if d ? 'nama' and length(trim(coalesce(d ->> 'nama', ''))) = 0 then
      raise exception 'Nama tidak boleh kosong.';
    end if;
    if d ? 'riwayat_pendidikan' and jsonb_typeof(d -> 'riwayat_pendidikan') <> 'array' then
      raise exception 'Riwayat pendidikan tidak sah.';
    end if;
    if d ? 'sertifikat' and jsonb_typeof(d -> 'sertifikat') <> 'array' then
      raise exception 'Daftar sertifikat tidak sah.';
    end if;
    if d ? 'kata_kunci' and jsonb_typeof(d -> 'kata_kunci') not in ('array', 'null') then
      raise exception 'Kata kunci keahlian tidak sah.';
    end if;
    if d ? 'topik_keahlian' and jsonb_typeof(d -> 'topik_keahlian') not in ('array', 'null') then
      raise exception 'Topik keahlian tidak sah.';
    end if;
    -- 275: pangkat/golongan dari daftar baku
    if d ? 'pangkat_golongan' and nullif(d ->> 'pangkat_golongan', '') is not null
       and d ->> 'pangkat_golongan' not in ('III/a', 'III/b', 'III/c', 'III/d', 'IV/a', 'IV/b', 'IV/c', 'IV/d', 'IV/e') then
      raise exception 'Pangkat/golongan tidak sah.';
    end if;
    -- 146: tautan lain
    if d ? 'tautan_lain' and jsonb_typeof(d -> 'tautan_lain') not in ('array', 'null') then
      raise exception 'Tautan lain tidak sah.';
    end if;
    update public.dosen set
      nama       = case when d ? 'nama'       then trim(d ->> 'nama')                 else nama       end,
      sinta_id   = case when d ? 'sinta_id'   then nullif(trim(d ->> 'sinta_id'), '')  else sinta_id   end,
      scopus_id  = case when d ? 'scopus_id'  then nullif(trim(d ->> 'scopus_id'), '') else scopus_id  end,
      orcid      = case when d ? 'orcid'      then nullif(trim(d ->> 'orcid'), '')     else orcid      end,
      pendidikan = case when d ? 'pendidikan' then nullif(d ->> 'pendidikan', '')      else pendidikan end,
      jabatan    = case when d ? 'jabatan'    then nullif(d ->> 'jabatan', '')         else jabatan    end,
      pangkat_golongan = case when d ? 'pangkat_golongan' then nullif(d ->> 'pangkat_golongan', '') else pangkat_golongan end,   -- 275
      riwayat_pendidikan = case when d ? 'riwayat_pendidikan' then d -> 'riwayat_pendidikan' else riwayat_pendidikan end,
      bidang_keahlian = case when d ? 'bidang_keahlian' then nullif(trim(d ->> 'bidang_keahlian'), '') else bidang_keahlian end,
      perusahaan   = case when d ? 'perusahaan'   then nullif(trim(d ->> 'perusahaan'), '')   else perusahaan   end,
      nomor_serdos = case when d ? 'nomor_serdos' then nullif(trim(d ->> 'nomor_serdos'), '') else nomor_serdos end,
      sertifikat   = case when d ? 'sertifikat'   then d -> 'sertifikat'                      else sertifikat   end,
      skip         = case when d ? 'skip'         then nullif(d ->> 'skip', '')               else skip         end,
      stri         = case when d ? 'stri'         then nullif(trim(d ->> 'stri'), '')         else stri         end,
      mk_ps_lain   = case when d ? 'mk_ps_lain'   then nullif(trim(d ->> 'mk_ps_lain'), '')   else mk_ps_lain   end,
      kata_kunci   = case when d ? 'kata_kunci'   then public.rapikan_kata_kunci(d -> 'kata_kunci')   else kata_kunci   end,
      topik_keahlian = case when d ? 'topik_keahlian' then public.rapikan_topik_keahlian(d -> 'topik_keahlian') else topik_keahlian end,
      email_alternatif = case when d ? 'email_alternatif' then nullif(trim(d ->> 'email_alternatif'), '') else email_alternatif end,
      tautan_lain  = case when d ? 'tautan_lain'  then public.rapikan_tautan_lain(d -> 'tautan_lain') else tautan_lain end,   -- 146
      diubah_pada = now()
    where id = aj.dosen_id;
  end if;

  delete from public.ajuan_ubah where id = a;
end $$;

CREATE FUNCTION public.sidik_catat(p_sumber text, p_kode text, p_sidik text) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $_$
declare v_kode text := lower(btrim(coalesce(p_kode, ''))); v_sidik text := lower(btrim(coalesce(p_sidik, '')));
        q ttd_qr; p pengajuan_mahasiswa; v_ket text; v_form text;
begin
  if me() is null then raise exception 'Masuk dulu.'; end if;
  if v_sidik !~ '^[0-9a-f]{64}$' then raise exception 'Sidik berkas tidak sah.'; end if;
  if v_kode !~ '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$' then raise exception 'Kode QR tidak sah.'; end if;
  if p_sumber = 'ttd' then
    select * into q from ttd_qr where kode = v_kode::uuid and dicabut is null;
    if q.kode is not null and q.jenis = 'insentif' and q.ditandatangani is not null
       and (q.penanda_id = me() or pengelola_insentif()) then v_ket := 'insentif';
    elsif q.kode is not null and q.jenis = 'dokumen' and q.penanda_id = me() then v_ket := 'dokumen';
    else raise exception 'Sidik berkas dicatat penanda tangannya (atau pemeriksa insentif) selama tanda tangannya berlaku.'; end if;
  elsif p_sumber = 'mhs' then
    select * into p from pengajuan_mahasiswa where data ->> 'kode_verifikasi' = v_kode and jenis in ('cuti', 'undur_diri');
    v_ket := case when p.id is not null then formulir_peran(p) end;
    if v_ket is null then
      raise exception 'Sidik formulir dicatat dosen wali (tahap dosen wali) atau Kaprodi yang sedang menjabat (tahap Kaprodi).'; end if;
  elsif p_sumber = 'yudisium' then
    select f.form into v_form from pengajuan_mahasiswa y cross join (values ('hapus_mk'), ('fpi')) f(form)
     where y.jenis = 'yudisium' and y.data #>> array[f.form, 'kode'] = v_kode;
    select y.* into p from pengajuan_mahasiswa y where y.jenis = 'yudisium' and y.data #>> array[v_form, 'kode'] = v_kode;
    if p.id is null or yud_form_boleh_simpan(p, v_form) is not null then
      raise exception 'Sidik form yudisium dicatat yang berhak menyimpan PDF form itu.'; end if;
    v_ket := v_form;
  else raise exception 'Sumber berkas tidak dikenal.'; end if;
  insert into sidik_pdf (sidik, sumber, kode, ket, oleh) values (v_sidik, p_sumber, v_kode, v_ket, me())
  on conflict (sidik) do nothing;
  return jsonb_build_object('ok', true, 'ket', v_ket);
end $_$;

CREATE FUNCTION public.sidik_cek(p_kode text, p_sidik text) RETURNS jsonb
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  select jsonb_build_object(
    'ada', exists (select 1 from sidik_pdf where kode = lower(btrim(coalesce(p_kode, '')))),
    'cocok', s.sidik is not null, 'ket', s.ket, 'dibuat', s.dibuat)
  from (select 1) satu
  left join sidik_pdf s on s.kode = lower(btrim(coalesce(p_kode, ''))) and s.sidik = lower(btrim(coalesce(p_sidik, '')))
$$;

CREATE FUNCTION public.silabus_ajukan(p_kurikulum text, p_kode text, p_catatan text DEFAULT NULL::text) RETURNS text
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare r mk_silabus; v_catatan text := nullif(btrim(coalesce(p_catatan, '')), ''); kurang text[];
begin
  if not boleh_susun_mk(p_kurikulum, p_kode) then raise exception 'Silabus diajukan koordinator mata kuliah ini, Kaprodi, atau admin.'; end if;
  select * into r from mk_silabus where kurikulum = p_kurikulum and kode_mk = p_kode for update;
  if r.kode_mk is null then raise exception 'Simpan silabus dulu.'; end if;
  if r.status = 'diajukan' then raise exception 'Silabus sudah diajukan; menunggu Kaprodi.'; end if;
  if r.status = 'disahkan' then raise exception 'Silabus sudah disahkan dan belum diubah.'; end if;
  select array_agg(n order by o) into kurang from (values (1, 'nama_en', 'nama MK (Inggris)'), (2, 'tujuan', 'tujuan umum'),
      (3, 'tujuan_en', 'tujuan umum (Inggris)'), (4, 'deskripsi', 'deskripsi'), (5, 'deskripsi_en', 'deskripsi (Inggris)'),
      (6, 'pustaka', 'pustaka')) t(o, k, n)
   where coalesce(r.data ->> k, '') = '';
  if kurang is not null then raise exception 'Lengkapi dulu: %.', array_to_string(kurang, ', '); end if;
  if coalesce(r.data ->> 'catatan_impor', '') <> '' then
    raise exception 'Periksa isi awal hasil impor, lalu hapus catatan impor sebelum diajukan.'; end if;
  if r.revisi > 0 and v_catatan is null then raise exception 'Tulis ringkasan perubahan dari versi yang disahkan.'; end if;
  update mk_silabus set status = 'diajukan', diperbarui = now() where kurikulum = p_kurikulum and kode_mk = p_kode;
  insert into mk_silabus_log (kurikulum, kode_mk, aksi, oleh_id, oleh_nama, catatan, revisi)
  values (p_kurikulum, p_kode, 'ajukan', me(), (select coalesce(nama_gelar, nama) from dosen where id = me()), left(v_catatan, 2000), r.revisi);
  return 'diajukan';
end $$;

CREATE FUNCTION public.silabus_impor(p_kurikulum text, p_baris jsonb) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare b jsonb; v_kode text; masuk int := 0; ada int := 0; tidak text[] := '{}';
begin
  if not is_admin() then raise exception 'Impor silabus hanya oleh admin.'; end if;
  if p_baris is null or jsonb_typeof(p_baris) <> 'array' then raise exception 'Isi impor harus daftar silabus.'; end if;
  if jsonb_array_length(p_baris) > 300 then raise exception 'Paling banyak 300 silabus sekali impor.'; end if;
  for b in select * from jsonb_array_elements(p_baris) loop
    v_kode := btrim(coalesce(b ->> 'kode', ''));
    if not exists (select 1 from ref_mata_kuliah where kurikulum = p_kurikulum and kode = v_kode) then
      tidak := tidak || v_kode; continue; end if;
    if exists (select 1 from mk_silabus where kurikulum = p_kurikulum and kode_mk = v_kode) then ada := ada + 1; continue; end if;
    insert into mk_silabus (kurikulum, kode_mk, data, status, oleh) values (p_kurikulum, v_kode, silabus_rapikan(b -> 'data'), 'draf', auth.jwt() ->> 'email');
    insert into mk_silabus_log (kurikulum, kode_mk, aksi, oleh_id, oleh_nama, catatan)
    values (p_kurikulum, v_kode, 'impor', me(), (select coalesce(nama_gelar, nama) from dosen where id = me()), left(b -> 'data' ->> 'catatan_impor', 2000));
    masuk := masuk + 1;
  end loop;
  return jsonb_build_object('masuk', masuk, 'sudah_ada', ada, 'tidak_ada', to_jsonb(tidak));
end $$;

CREATE FUNCTION public.silabus_putuskan(p_kurikulum text, p_kode text, p_aksi text, p_catatan text DEFAULT NULL::text) RETURNS text
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare r mk_silabus; v_catatan text := nullif(btrim(coalesce(p_catatan, '')), '');
begin
  if not koordinator_aktif('kaprodi') then raise exception 'Silabus disahkan Kaprodi aktif (Penugasan koordinator).'; end if;
  if p_aksi not in ('sahkan', 'kembalikan') then raise exception 'Aksi tidak dikenal.'; end if;
  select * into r from mk_silabus where kurikulum = p_kurikulum and kode_mk = p_kode for update;
  if r.kode_mk is null or r.status <> 'diajukan' then raise exception 'Silabus tidak sedang diajukan.'; end if;
  if p_aksi = 'kembalikan' and v_catatan is null then raise exception 'Tulis catatan untuk penyusun.'; end if;
  if p_aksi = 'kembalikan' then
    update mk_silabus set status = 'dikembalikan', diperbarui = now() where kurikulum = p_kurikulum and kode_mk = p_kode;
  else
    update mk_silabus set status = 'disahkan', revisi = r.revisi + 1, sah = r.data, sah_pada = now(), sah_oleh = me(), diperbarui = now()
     where kurikulum = p_kurikulum and kode_mk = p_kode;
  end if;
  insert into mk_silabus_log (kurikulum, kode_mk, aksi, oleh_id, oleh_nama, catatan, revisi)
  values (p_kurikulum, p_kode, p_aksi, me(), (select coalesce(nama_gelar, nama) from dosen where id = me()), left(v_catatan, 2000),
          case when p_aksi = 'sahkan' then r.revisi + 1 else r.revisi end);
  return case when p_aksi = 'sahkan' then 'disahkan' else 'dikembalikan' end;
end $$;

CREATE FUNCTION public.silabus_rapikan(p jsonb) RETURNS jsonb
    LANGUAGE plpgsql IMMUTABLE
    SET search_path TO 'public'
    AS $$
declare k text; batas int; v text; hasil jsonb := jsonb_build_object('versi', '1');
begin
  if p is null or jsonb_typeof(p) <> 'object' then raise exception 'Isian silabus tidak sah.'; end if;
  for k, batas in select * from (values ('nama_en', 200), ('tujuan', 4000), ('tujuan_en', 4000), ('deskripsi', 8000),
      ('deskripsi_en', 8000), ('prasyarat', 500), ('bersamaan', 500), ('pustaka', 8000), ('catatan_impor', 2000)) t(k, b) loop
    v := btrim(coalesce(p ->> k, ''));
    if length(v) > batas then raise exception 'Silabus: % paling panjang % karakter.', k, batas; end if;
    hasil := hasil || jsonb_build_object(k, v);
  end loop;
  return hasil;
end $$;

CREATE FUNCTION public.silabus_simpan(p_kurikulum text, p_kode text, p_data jsonb) RETURNS text
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare r mk_silabus; d jsonb := silabus_rapikan(p_data);
begin
  if not boleh_susun_mk(p_kurikulum, p_kode) then raise exception 'Silabus diisi koordinator mata kuliah ini, Kaprodi, atau admin.'; end if;
  if not exists (select 1 from ref_mata_kuliah where kurikulum = p_kurikulum and kode = p_kode) then
    raise exception 'Mata kuliah % % tidak ada.', p_kurikulum, p_kode; end if;
  select * into r from mk_silabus where kurikulum = p_kurikulum and kode_mk = p_kode for update;
  if r.kode_mk is not null and r.status = 'diajukan' then raise exception 'Silabus sedang diajukan; tunggu keputusan Kaprodi.'; end if;
  if r.kode_mk is not null and r.data = d then return r.status; end if;   -- tidak berubah
  insert into mk_silabus (kurikulum, kode_mk, data, status, oleh, diperbarui)
  values (p_kurikulum, p_kode, d, 'draf', auth.jwt() ->> 'email', now())
  on conflict (kurikulum, kode_mk) do update
    set data = excluded.data, status = 'draf', oleh = excluded.oleh, diperbarui = now();
  return 'draf';
end $$;

CREATE FUNCTION public.sinkron_tim_penyusun() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
begin
  if tg_op <> 'INSERT' and old.dosen_id is not null then
    update public.dosen set tim_penyusun = false where id = old.dosen_id;
  end if;
  if tg_op <> 'DELETE' and new.dosen_id is not null then
    update public.dosen set tim_penyusun = true where id = new.dosen_id;
  end if;
  return null;
end $$;

CREATE FUNCTION public.sistem_kesehatan() RETURNS jsonb
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
begin
  if not (is_admin() or exists (select 1 from dosen d where d.id = me() and d.peran = 'pimpinan')) then
    raise exception 'Khusus admin dan pimpinan.'; end if;
  return sistem_periksa() || jsonb_build_object('apps_script_versi',
    (select nullif(s.isi ->> 'versi', '') from status_sistem s where s.kunci = 'apps_script'));
end;
$$;

CREATE FUNCTION public.sistem_kesehatan_kunci(p_kunci text) RETURNS jsonb
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
begin
  if not mhs_kunci_sah(p_kunci) then raise exception 'Kunci layanan salah.'; end if;
  return sistem_periksa() || jsonb_build_object('admin', (select coalesce(jsonb_agg(distinct lower(d.email)), '[]'::jsonb)
    from dosen d where d.peran = 'admin' and coalesce(d.email, '') like '%@%'));
end;
$$;

CREATE FUNCTION public.sistem_lapor(p_kunci text, p_status text, p_ok boolean, p_isi jsonb DEFAULT '{}'::jsonb) RETURNS text
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
begin
  if not mhs_kunci_sah(p_kunci) then raise exception 'Kunci layanan salah.'; end if;
  if p_status not in ('apps_script', 'ringkasan_mingguan', 'cadangan_drive') then raise exception 'Status tidak dikenal.'; end if;
  insert into status_sistem (kunci, waktu, ok, isi) values (p_status, now(), coalesce(p_ok, true), coalesce(p_isi, '{}'::jsonb))
  on conflict (kunci) do update set waktu = excluded.waktu, ok = excluded.ok, isi = excluded.isi;
  return 'ok';
end;
$$;

CREATE FUNCTION public.sistem_pemakaian() RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare
  v_db numeric := round(pg_database_size(current_database()) / 1048576.0, 2);
  v_st numeric; v_bucket jsonb := '[]'::jsonb; v_auth jsonb := null; v_hari date := (now() at time zone 'Asia/Jakarta')::date;
begin
  if not public.is_admin() then raise exception 'Rincian pemakaian hanya untuk admin.'; end if;
  if exists (select 1 from pg_attribute where attrelid = to_regclass('storage.objects') and attname = 'metadata' and not attisdropped) then
    execute 'select round(coalesce(sum((metadata ->> ''size'')::bigint), 0) / 1048576.0, 2) from storage.objects' into v_st;
    execute 'select coalesce(jsonb_agg(jsonb_build_object(''bucket'', bucket_id, ''berkas'', n, ''mb'', mb) order by mb desc), ''[]''::jsonb)
               from (select bucket_id, count(*) as n, round(coalesce(sum((metadata ->> ''size'')::bigint), 0) / 1048576.0, 2) as mb
                       from storage.objects group by bucket_id) t' into v_bucket;
  end if;
  if exists (select 1 from pg_attribute where attrelid = to_regclass('auth.users') and attname = 'last_sign_in_at' and not attisdropped) then
    execute 'select jsonb_build_object(''pengguna'', count(*), ''aktif_30_hari'', count(*) filter (where last_sign_in_at > now() - interval ''30 days''))
               from auth.users' into v_auth;
  end if;
  insert into pemakaian_harian (tanggal, db_mb, storage_mb) values (v_hari, v_db, v_st)
  on conflict (tanggal) do update set db_mb = excluded.db_mb, storage_mb = excluded.storage_mb, dicatat = now();
  return jsonb_build_object(
    'dibuat', now(), 'batas', jsonb_build_object('db_mb', 500, 'storage_mb', 1024, 'ambang', 0.5),
    'db_mb', v_db, 'storage_mb', v_st,
    'skema', (select coalesce(jsonb_agg(jsonb_build_object('skema', skema, 'mb', mb) order by mb desc), '[]'::jsonb)
                from (select n.nspname as skema, round(sum(pg_total_relation_size(c.oid)) / 1048576.0, 2) as mb
                        from pg_class c join pg_namespace n on n.oid = c.relnamespace
                       where c.relkind in ('r', 'm', 'p') group by n.nspname) t where mb > 0),
    'tabel', (select coalesce(jsonb_agg(jsonb_build_object('nama', relname, 'baris', n_live_tup,
                'mb', round(pg_total_relation_size(relid) / 1048576.0, 3), 'mb_data', round(pg_relation_size(relid) / 1048576.0, 3),
                'mb_indeks', round(pg_indexes_size(relid) / 1048576.0, 3)) order by pg_total_relation_size(relid) desc), '[]'::jsonb)
                from pg_stat_user_tables where schemaname = 'public'),
    'bucket', v_bucket, 'akun', v_auth,
    'riwayat', (select coalesce(jsonb_agg(jsonb_build_object('tanggal', tanggal, 'db_mb', db_mb, 'storage_mb', storage_mb) order by tanggal), '[]'::jsonb)
                  from (select * from pemakaian_harian order by tanggal desc limit 366) t));
end;
$$;

CREATE FUNCTION public.sistem_periksa() RETURNS jsonb
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare
  v jsonb := sistem_periksa_170();
  v_buka int; v_kejadian bigint; v_akhir timestamptz; v_contoh text; v_status text;
begin
  select count(*), coalesce(sum(jumlah), 0), max(terakhir) into v_buka, v_kejadian, v_akhir
    from galat_halaman where not selesai and terakhir > now() - interval '7 days';
  select halaman || ': ' || left(pesan, 80) into v_contoh
    from galat_halaman where not selesai and terakhir > now() - interval '7 days' order by jumlah desc, terakhir desc limit 1;
  v_status := case when v_buka > 0 then 'perlu_dicek' else 'baik' end;
  v := jsonb_set(v, '{butir}', (v -> 'butir') || jsonb_build_object('kunci', 'galat_halaman',
    'label', 'Galat di halaman situs (7 hari terakhir)', 'waktu', coalesce(v_akhir, now()), 'status', v_status,
    'rinci', case when v_buka = 0 then 'tidak ada galat baru'
      else v_buka || ' galat berbeda, ' || v_kejadian || ' kejadian · terbanyak ' || v_contoh || ' · rincian di Dasbor' end));
  return jsonb_set(v, '{perlu_dicek}', to_jsonb((v ->> 'perlu_dicek')::int + case when v_status = 'baik' then 0 else 1 end));
end $$;

CREATE FUNCTION public.sistem_periksa_170() RETURNS jsonb
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare
  hasil jsonb := '[]'::jsonb; r record; s status_sistem; v_status text; v_rinci text; v_kuota int; v_pakai numeric; v_batas numeric;
  v_batas_db_mb constant numeric := 500;        -- paket gratis Supabase, per proyek
  v_batas_storage_mb constant numeric := 1024;  -- paket gratis Supabase, 1 GB
  v_ambang constant numeric := 0.5;             -- perlu dicek mulai 50%
  v_db_mb numeric; v_st_mb numeric; v_besar text;
begin
  for r in select * from (values
      ('bangun_situs', 'Bangun situs (tiap jam)', interval '2 hours'),
      ('situs_terbit', 'Situs terakhir terbit (hanya bila ada perubahan)', null::interval),
      ('cadangan', 'Cadangan basis data (harian)', interval '26 hours'),
      ('jaga_hidup', 'Jaga-hidup Supabase (tiap 3 hari)', interval '4 days'),
      ('hitung_cpl', 'Hitung CPL (harian)', interval '26 hours'),
      ('apps_script', 'Pemicu Apps Script (tiap jam)', interval '2 hours'),
      ('cadangan_drive', 'Cadangan berkas Drive ke komputer prodi', interval '8 days')) as t(kunci, label, batas)
  loop
    select * into s from status_sistem where kunci = r.kunci;
    v_rinci := null;
    if s.kunci is null then v_status := case when r.batas is null then 'info' else 'belum_ada' end;
    elsif not s.ok then v_status := 'gagal';
    elsif r.batas is null then v_status := 'info';
    elsif s.waktu < now() - r.batas then v_status := 'terlambat';
    else v_status := 'baik';
    end if;
    if r.kunci = 'apps_script' and s.kunci is not null then
      v_kuota := nullif(s.isi ->> 'kuota_email', '')::int;
      v_pakai := nullif(s.isi ->> 'drive_terpakai', '')::numeric;
      v_batas := nullif(s.isi ->> 'drive_batas', '')::numeric;
      v_rinci := concat_ws(' · ',
        case when v_kuota is not null then 'sisa kuota email hari ini ' || v_kuota end,
        case when v_pakai is not null and v_batas > 0 then 'Drive ' || round(v_pakai / v_batas * 100) || '% ('
          || round(v_pakai / 1073741824, 1) || ' dari ' || round(v_batas / 1073741824, 1) || ' GB)' end);
      if v_status = 'baik' and ((v_kuota is not null and v_kuota < 20) or (v_pakai is not null and v_batas > 0 and v_pakai / v_batas > 0.9)) then
        v_status := 'perlu_dicek'; end if;
    elsif r.kunci = 'cadangan_drive' and s.kunci is not null then
      v_rinci := concat_ws(' · ', (s.isi ->> 'berkas') || ' berkas', (s.isi ->> 'megabita') || ' MB',
        case when coalesce((s.isi ->> 'baru')::int, 0) + coalesce((s.isi ->> 'berubah')::int, 0) > 0
          then 'baru/berubah ' || (coalesce((s.isi ->> 'baru')::int, 0) + coalesce((s.isi ->> 'berubah')::int, 0)) end,
        case when coalesce((s.isi ->> 'hilang')::int, 0) > 0 then 'hilang dari Drive ' || (s.isi ->> 'hilang') end,
        case when coalesce((s.isi ->> 'gagal')::int, 0) > 0 then 'gagal ' || (s.isi ->> 'gagal') end);
    elsif r.kunci = 'bangun_situs' and s.kunci is not null then
      v_rinci := case when s.isi ->> 'terbit' = 'ya' then 'terbit pada jalan terakhir' else 'tanpa perubahan pada jalan terakhir' end;
    end if;
    hasil := hasil || jsonb_build_object('kunci', r.kunci, 'label', r.label, 'waktu', s.waktu, 'status', v_status, 'rinci', v_rinci);
  end loop;

  -- 170: kapasitas paket.
  v_db_mb := round(pg_database_size(current_database()) / 1048576.0, 1);
  select relname || ' ' || round(pg_total_relation_size(relid) / 1048576.0, 1) || ' MB' into v_besar
    from pg_statio_user_tables where schemaname = 'public' order by pg_total_relation_size(relid) desc limit 1;
  hasil := hasil || jsonb_build_object('kunci', 'kapasitas_basis_data', 'label', 'Ukuran basis data (paket gratis ' || v_batas_db_mb || ' MB)',
    'waktu', now(), 'status', case when v_db_mb >= v_batas_db_mb * v_ambang then 'perlu_dicek' else 'baik' end,
    'rinci', concat_ws(' · ', v_db_mb || ' MB dari ' || v_batas_db_mb || ' MB (' || round(v_db_mb / v_batas_db_mb * 100) || '%)',
      case when v_besar is not null then 'tabel terbesar ' || v_besar end));
  if not exists (select 1 from pg_attribute where attrelid = to_regclass('storage.objects') and attname = 'metadata' and not attisdropped) then
    hasil := hasil || jsonb_build_object('kunci', 'kapasitas_storage', 'label', 'Storage berkas (paket gratis 1 GB)',
      'waktu', now(), 'status', 'info', 'rinci', 'skema storage tidak ada');
  else
    execute 'select round(coalesce(sum((metadata ->> ''size'')::bigint), 0) / 1048576.0, 1) from storage.objects' into v_st_mb;
    hasil := hasil || jsonb_build_object('kunci', 'kapasitas_storage', 'label', 'Storage berkas (paket gratis 1 GB)',
      'waktu', now(), 'status', case when v_st_mb >= v_batas_storage_mb * v_ambang then 'perlu_dicek' else 'baik' end,
      'rinci', v_st_mb || ' MB dari ' || v_batas_storage_mb || ' MB (' || round(v_st_mb / v_batas_storage_mb * 100) || '%)');
  end if;

  return jsonb_build_object('dibuat', now(), 'butir', hasil,
    'perlu_dicek', (select count(*) from jsonb_array_elements(hasil) x where x ->> 'status' not in ('baik', 'info')),
    'basis_data_mb', v_db_mb,
    'ringkasan_terakhir', (select waktu from status_sistem where kunci = 'ringkasan_mingguan'));
end;
$$;