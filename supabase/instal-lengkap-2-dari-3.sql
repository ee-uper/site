-- instal-lengkap bagian 2 dari 3 (paket f38a7bec). Jalankan berurutan mulai bagian 1, masing-masing SEKALI, tiap bagian di tab New query baru (panduan tahap 4).
SELECT pg_catalog.set_config('search_path', '', false);
SET check_function_bodies = false;
SET client_min_messages = warning;

CREATE FUNCTION public.soal_ajukan(p_ta text, p_sm text, p_kurikulum text, p_kode text, p_asesmen text) RETURNS bigint
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare v_as text := btrim(coalesce(p_asesmen, '')); v_id bigint; v_lama text;
begin
  if not public.boleh_mk(p_kurikulum, p_kode) then raise exception 'Hanya penyusun mata kuliah ini yang bisa mengajukan validasi soal.'; end if;
  if v_as = '' then raise exception 'Pilih asesmen (mis. UTS, UAS).'; end if;
  if not exists (select 1 from portofolio_berkas b where b.tahun_akademik = p_ta and b.semester = p_sm
                    and b.kurikulum = p_kurikulum and b.kode_mk = p_kode and b.komponen = 'soal'
                    and lower(btrim(coalesce(b.asesmen, ''))) = lower(v_as)) then
    raise exception 'Unggah dulu berkas soal % di Portofolio mata kuliah.', v_as;
  end if;
  select id, status into v_id, v_lama from soal_validasi
   where tahun_akademik = p_ta and semester = p_sm and kurikulum = p_kurikulum and kode_mk = p_kode and lower(asesmen) = lower(v_as);
  if v_lama = 'layak' then raise exception 'Soal % sudah dinyatakan layak.', v_as; end if;
  if v_id is null then
    insert into soal_validasi (tahun_akademik, semester, kurikulum, kode_mk, asesmen, diajukan_oleh, riwayat)
    values (p_ta, p_sm, p_kurikulum, p_kode, v_as, auth.jwt() ->> 'email',
            jsonb_build_array(jsonb_build_object('waktu', now(), 'status', 'diajukan', 'oleh', auth.jwt() ->> 'email')))
    returning id into v_id;
  else
    update soal_validasi set status = 'diajukan', diajukan_oleh = auth.jwt() ->> 'email', diajukan_pada = now(),
           riwayat = riwayat || jsonb_build_array(jsonb_build_object('waktu', now(), 'status', 'diajukan', 'oleh', auth.jwt() ->> 'email'))
     where id = v_id;
  end if;
  return v_id;
end;
$$;

CREATE FUNCTION public.soal_putuskan(p_id bigint, p_status text, p_cek jsonb, p_catatan text DEFAULT NULL::text) RETURNS text
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare v soal_validasi; v_cat text := nullif(btrim(coalesce(p_catatan, '')), '');
        k text; kunci text[] := array['cpmk', 'bloom', 'bobot', 'jelas', 'waktu', 'kunci'];
begin
  select * into v from soal_validasi where id = p_id;
  if v.id is null then raise exception 'Pengajuan validasi tidak ditemukan.'; end if;
  if not public.soal_validator(v.kurikulum, v.kode_mk) then
    raise exception 'Validator adalah GKM, Kaprodi, atau admin yang bukan pengampu mata kuliah ini.';
  end if;
  if v.status <> 'diajukan' then raise exception 'Soal ini tidak sedang menunggu validasi.'; end if;
  if p_status not in ('layak', 'revisi') then raise exception 'Keputusan harus layak atau revisi.'; end if;
  if p_cek is null or jsonb_typeof(p_cek) <> 'object' then raise exception 'Daftar periksa tidak sah.'; end if;
  if p_status = 'layak' then
    foreach k in array kunci loop
      if coalesce((p_cek ->> k)::boolean, false) is not true then
        raise exception 'Soal layak bila semua butir daftar periksa terpenuhi (belum: %).', k;
      end if;
    end loop;
  end if;
  if p_status = 'revisi' and v_cat is null then raise exception 'Tulis catatan revisi untuk penyusun.'; end if;
  update soal_validasi set status = p_status, cek = p_cek, catatan = v_cat, validator_id = public.me(), divalidasi_pada = now(),
         riwayat = riwayat || jsonb_build_array(jsonb_build_object('waktu', now(), 'status', p_status, 'oleh', auth.jwt() ->> 'email',
                                                                   'catatan', v_cat))
   where id = p_id;
  return p_status;
end;
$$;

CREATE FUNCTION public.soal_validator(p_kurikulum text, p_kode text) RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  select public.me() is not null
     and (public.is_admin() or public.koordinator_aktif('gkm') or public.koordinator_aktif('kaprodi'))
     and not exists (select 1 from public.ref_mata_kuliah m join public.dosen d on d.id = public.me()
                      where m.kurikulum = p_kurikulum and m.kode = p_kode and d.nidn = any(m.pengampu))
     and not public.mengajar_mk(p_kurikulum, p_kode)
$$;

CREATE FUNCTION public.surat_ajukan(p_id bigint, p_tarik boolean DEFAULT false) RETURNS text
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare s surat;
begin
  if not public.surat_kelola() then raise exception 'Surat disusun admin atau Kaprodi aktif.'; end if;
  select * into s from surat where id = p_id for update;
  if s.id is null then raise exception 'Surat tidak ditemukan.'; end if;
  perform set_config('surat.fungsi', '1', true);
  if p_tarik then
    if s.status <> 'diajukan' then raise exception 'Hanya surat yang sedang diajukan yang bisa ditarik.'; end if;
    update surat set status = 'draf' where id = p_id;
    perform surat_catat(p_id, 'tarik', null);
    return 'draf';
  end if;
  if s.status not in ('draf', 'dikembalikan') then raise exception 'Surat ini tidak dalam draf.'; end if;
  if (select not aktif from surat_jenis where kode = s.jenis) then raise exception 'Jenis surat ini tidak aktif.'; end if;
  update surat set status = 'diajukan', penandatangan = (select penandatangan from surat_jenis where kode = s.jenis) where id = p_id;
  perform surat_catat(p_id, 'ajukan', null);
  return 'diajukan';
end $$;

CREATE FUNCTION public.surat_baca_semua() RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  select public.surat_kelola() or public.koordinator_aktif('dekan')
      or exists (select 1 from public.dosen d where d.id = public.me() and d.peran = 'pimpinan')
$$;

CREATE FUNCTION public.surat_batalkan(p_id bigint, p_alasan text) RETURNS text
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare s surat; v_alasan text := nullif(btrim(coalesce(p_alasan, '')), '');
begin
  select * into s from surat where id = p_id for update;
  if s.id is null then raise exception 'Surat tidak ditemukan.'; end if;
  if not (public.surat_kelola() or public.surat_boleh_tanda(s.jenis)) then raise exception 'Tidak berwenang membatalkan surat ini.'; end if;
  if s.status <> 'disahkan' then raise exception 'Hanya surat yang sudah disahkan yang dibatalkan.'; end if;
  if v_alasan is null or length(v_alasan) < 5 then raise exception 'Tulis alasan pembatalan.'; end if;
  perform set_config('surat.fungsi', '1', true);
  update surat set status = 'dibatalkan', alasan_batal = left(v_alasan, 1000), batal_pada = now() where id = p_id;
  perform surat_catat(p_id, 'batalkan', v_alasan);
  return 'dibatalkan';
end $$;

CREATE FUNCTION public.surat_boleh_tanda(p_jenis text) RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  select coalesce((select case j.penandatangan
                            when 'dekan' then public.koordinator_aktif('dekan') and public.me() = public.pejabat_aktif('dekan')
                            else public.koordinator_aktif('kaprodi') and public.me() = public.pejabat_aktif('kaprodi') end
                     from public.surat_jenis j where j.kode = p_jenis), false)
$$;

CREATE FUNCTION public.surat_catat(p_id bigint, p_aksi text, p_catatan text) RETURNS void
    LANGUAGE sql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  insert into public.surat_jejak (surat_id, aksi, oleh_id, oleh_nama, catatan)
  values (p_id, p_aksi, public.me(), (select coalesce(d.nama_gelar, d.nama) from public.dosen d where d.id = public.me()), left(p_catatan, 2000))
$$;

CREATE FUNCTION public.surat_format_nomor(p_pola text, p_urut integer, p_lebar integer, p_kode text, p_tanggal date) RETURNS text
    LANGUAGE sql IMMUTABLE
    SET search_path TO 'public'
    AS $$
  select replace(replace(replace(replace(replace(p_pola,
    '{urut}', lpad(p_urut::text, greatest(p_lebar, length(p_urut::text)), '0')),
    '{kode}', coalesce(p_kode, '')),
    '{bulan_romawi}', (array['I','II','III','IV','V','VI','VII','VIII','IX','X','XI','XII'])[extract(month from p_tanggal)::int]),
    '{bulan}', to_char(p_tanggal, 'MM')),
    '{tahun}', to_char(p_tanggal, 'YYYY'))
$$;

CREATE FUNCTION public.surat_kabar_antrean(p_kunci text, p_menit integer DEFAULT 240) RETURNS jsonb
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
begin
  if not mhs_kunci_sah(p_kunci) then raise exception 'Kunci layanan salah.'; end if;
  return (select coalesce(jsonb_agg(q.x), '[]'::jsonb) from (
    select jsonb_build_object('dosen_id', d.id, 'ke', jsonb_build_object('nama', coalesce(d.nama_gelar, d.nama), 'email', d.email),
             'lewat', coalesce(d.email, '') not like '%@%' or d.aktif is false,
             'sk', jsonb_agg(jsonb_build_object('id', s.id, 'nomor', s.nomor, 'tanggal', s.tanggal, 'perihal', s.perihal,
                                                'kategori', s.kategori) order by s.tanggal, s.id)) as x
      from surat_kabar k join surat s on s.id = k.surat_id join dosen d on d.id = k.dosen_id
     where k.dikabari is null and s.status in ('disahkan', 'arsip')
       and k.dibuat > now() - interval '14 days'
       and k.dibuat <= now() - make_interval(mins => greatest(coalesce(p_menit, 240), 0))
     group by d.id, d.nama_gelar, d.nama, d.email, d.aktif
     order by min(k.dibuat) limit 50) q);
end $$;

CREATE FUNCTION public.surat_kabar_isi() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
begin
  if new.status not in ('disahkan', 'arsip') or coalesce(new.tanggal, current_date) < current_date - 60
     or new.jenis not in (select j.kode from surat_jenis j where j.urutan = 'sk') then
    return new;
  end if;
  if tg_op = 'INSERT' or old.status not in ('disahkan', 'arsip') then
    insert into surat_kabar (surat_id, dosen_id)
      select new.id, x from unnest(new.dosen_ids) x where exists (select 1 from dosen d where d.id = x)
      on conflict do nothing;
  elsif new.dosen_ids is distinct from old.dosen_ids then   -- nama ditambahkan pada SK yang sudah sah: hanya yang baru
    insert into surat_kabar (surat_id, dosen_id)
      select new.id, x from unnest(new.dosen_ids) x
       where not (x = any (coalesce(old.dosen_ids, '{}'))) and exists (select 1 from dosen d where d.id = x)
      on conflict do nothing;
  end if;
  return new;
end $$;

CREATE FUNCTION public.surat_kabar_tandai(p_kunci text, p_dosen uuid, p_surat bigint[]) RETURNS void
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
begin
  if not mhs_kunci_sah(p_kunci) then raise exception 'Kunci layanan salah.'; end if;
  update surat_kabar set dikabari = now() where dosen_id = p_dosen and surat_id = any (p_surat) and dikabari is null;
end $$;

CREATE FUNCTION public.surat_kelola() RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  select public.is_admin() or public.koordinator_aktif('kaprodi')
$$;

CREATE FUNCTION public.surat_putuskan(p_id bigint, p_aksi text, p_catatan text DEFAULT NULL::text) RETURNS text
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare s surat; j surat_jenis; v_tgl date := (now() at time zone 'Asia/Jakarta')::date; v_urut integer; v_nomor text;
  v_catatan text := nullif(btrim(coalesce(p_catatan, '')), ''); v_jabatan text;
begin
  select * into s from surat where id = p_id for update;
  if s.id is null then raise exception 'Surat tidak ditemukan.'; end if;
  select * into j from surat_jenis where kode = s.jenis;
  v_jabatan := case j.penandatangan when 'dekan' then 'Dekan' else 'Kaprodi' end;
  if not public.surat_boleh_tanda(s.jenis) then
    raise exception '% ditandatangani % aktif sendiri (Penugasan koordinator); tidak bisa diwakilkan.', j.nama, v_jabatan; end if;
  if s.status <> 'diajukan' then raise exception 'Surat tidak sedang diajukan.'; end if;
  if p_aksi not in ('sahkan', 'kembalikan') then raise exception 'Aksi tidak dikenal.'; end if;
  perform set_config('surat.fungsi', '1', true);
  if p_aksi = 'kembalikan' then
    if v_catatan is null then raise exception 'Tulis catatan untuk penyusun surat.'; end if;
    update surat set status = 'dikembalikan', catatan = left(v_catatan, 2000) where id = p_id;
    perform surat_catat(p_id, 'kembalikan', v_catatan);
    return 'dikembalikan';
  end if;
  if j.kode_nomor is null then
    raise exception 'Kode nomor jenis "%" belum diatur admin (Surat dan SK › Pengaturan nomor).', j.nama; end if;
  insert into surat_nomor_urut (urutan, tahun, terakhir) values (j.urutan, extract(year from v_tgl)::int, 1)
  on conflict (urutan, tahun) do update set terakhir = surat_nomor_urut.terakhir + 1
  returning terakhir into v_urut;
  v_nomor := surat_format_nomor(j.pola, v_urut, j.lebar_urut, j.kode_nomor, v_tgl);
  if exists (select 1 from surat where nomor = v_nomor) then
    raise exception 'Nomor % sudah dipakai surat lain; periksa nomor urut terakhir di Pengaturan nomor.', v_nomor; end if;
  update surat set status = 'disahkan', nomor = v_nomor, urut = v_urut, tanggal = v_tgl, penandatangan = j.penandatangan,
         sah_pada = now(), sah_oleh = me(), kode_verifikasi = gen_random_uuid(), catatan = null,
         sah = jsonb_build_object('jenis', j.kode, 'jenis_nama', j.nama, 'nomor', v_nomor, 'tanggal', v_tgl, 'perihal', s.perihal,
                 'tujuan', s.tujuan, 'isi', s.isi,
                 'dosen', coalesce((select jsonb_agg(jsonb_build_object('nama', coalesce(d.nama_gelar, d.nama), 'nidn', d.nidn) order by d.nama)
                                      from dosen d where d.id = any (s.dosen_ids)), '[]'::jsonb),
                 'penandatangan', jsonb_build_object('jabatan', j.penandatangan,
                    'nama', (select coalesce(d.nama_gelar, d.nama) from dosen d where d.id = me()),
                    'nip', (select d.nip from dosen d where d.id = me()),
                    'sebutan', sebutan_pada(me(), j.penandatangan, now())))
   where id = p_id;
  perform surat_catat(p_id, 'sahkan', v_nomor);
  return v_nomor;
end $$;

CREATE FUNCTION public.surat_rapikan() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare v_arsip text; v_kat text; v_ta text; v_sem text;
begin
  if tg_table_name = 'surat_jenis' or tg_table_name = 'surat_nomor_urut' then
    new.oleh := coalesce(auth.jwt() ->> 'email', new.oleh); new.diperbarui := now();
    if tg_table_name = 'surat_jenis' then new.kode_nomor := nullif(btrim(coalesce(new.kode_nomor, '')), ''); end if;
    return new;
  end if;
  new.oleh := coalesce(auth.jwt() ->> 'email', new.oleh);
  new.diperbarui := now();
  if current_setting('surat.fungsi', true) = '1' then return new; end if;   -- surat_ajukan / surat_putuskan / surat_batalkan
  new.perihal := btrim(new.perihal);
  new.tujuan := nullif(btrim(coalesce(new.tujuan, '')), '');
  new.nomor := nullif(btrim(coalesce(new.nomor, '')), '');
  new.dosen_ids := coalesce((select array_agg(distinct x) from unnest(new.dosen_ids) x where x is not null), '{}');
  -- 203: semester hanya bersama tahun akademiknya.
  if new.semester is not null and new.tahun_akademik is null then raise exception 'Isi tahun akademik untuk semester SK.'; end if;
  if tg_op = 'INSERT' then
    new.dibuat_oleh := public.me();
    if new.status = 'arsip' then
      if new.nomor is null or new.tanggal is null then raise exception 'Surat arsip perlu nomor dan tanggal surat.'; end if;
    else
      new.status := 'draf'; new.nomor := null; new.tanggal := null;
    end if;
    new.urut := null; new.penandatangan := null; new.sah_pada := null; new.sah_oleh := null; new.sah := null;
    new.kode_verifikasi := null; new.catatan := null; new.alasan_batal := null; new.batal_pada := null;
    return new;
  end if;
  new.id := old.id; new.dibuat_oleh := old.dibuat_oleh;
  if old.status = 'arsip' then
    new.status := 'arsip';
    if new.nomor is null or new.tanggal is null then raise exception 'Surat arsip perlu nomor dan tanggal surat.'; end if;
    new.urut := null; new.penandatangan := null; new.sah_pada := null; new.sah_oleh := null; new.sah := null; new.kode_verifikasi := null;
    return new;
  end if;
  if old.status in ('diajukan', 'disahkan', 'dibatalkan') then
    -- Terkunci: hanya berkas akhir dan metadata kategori/semester (203) yang boleh diubah.
    v_arsip := new.arsip_url; v_kat := new.kategori; v_ta := new.tahun_akademik; v_sem := new.semester;
    new := old; new.arsip_url := v_arsip; new.kategori := v_kat; new.tahun_akademik := v_ta; new.semester := v_sem;
    new.oleh := coalesce(auth.jwt() ->> 'email', old.oleh); new.diperbarui := now();
    return new;
  end if;
  new.status := old.status; new.nomor := old.nomor; new.urut := old.urut; new.tanggal := old.tanggal;
  new.penandatangan := old.penandatangan; new.sah_pada := old.sah_pada; new.sah_oleh := old.sah_oleh; new.sah := old.sah;
  new.kode_verifikasi := old.kode_verifikasi; new.catatan := old.catatan; new.alasan_batal := old.alasan_batal; new.batal_pada := old.batal_pada;
  return new;
end;
$$;

CREATE FUNCTION public.surat_sah_rincian() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
begin
  if new.sah is not null and old.sah is null and new.rincian is not null then
    new.sah := new.sah || jsonb_build_object('rincian', new.rincian);
  end if;
  return new;
end $$;

CREATE FUNCTION public.surat_sk_tercatat(p_id bigint, p_nomor text, p_tanggal date, p_arsip_url text, p_dosen_ids uuid[]) RETURNS text
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $_$
declare s surat; v_nomor text := nullif(btrim(coalesce(p_nomor, '')), ''); v_url text := nullif(btrim(coalesce(p_arsip_url, '')), '');
begin
  if not public.surat_kelola() then raise exception 'SK dicatat admin atau Kaprodi aktif.'; end if;
  select * into s from surat where id = p_id for update;
  if s.id is null then raise exception 'Surat tidak ditemukan.'; end if;
  if s.jenis not in (select j.kode from surat_jenis j where j.urutan = 'sk') then raise exception 'Hanya untuk SK.'; end if;
  if s.status not in ('draf', 'dikembalikan') then raise exception 'SK ini bukan draf lampiran.'; end if;
  if v_nomor is null or p_tanggal is null then raise exception 'Isi nomor dan tanggal SK dari fakultas.'; end if;
  if v_url is null or v_url !~* '^https://\S+$' then raise exception 'Berkas SK bertanda tangan wajib (tautan https).'; end if;
  perform set_config('surat.fungsi', '1', true);
  update surat set status = 'arsip', nomor = left(v_nomor, 120), tanggal = p_tanggal, arsip_url = v_url,
         dosen_ids = coalesce((select array_agg(distinct x) from unnest(p_dosen_ids) x
                                where x is not null and exists (select 1 from dosen d where d.id = x)), '{}'),
         urut = null, penandatangan = null, sah_pada = null, sah_oleh = null, sah = null, kode_verifikasi = null
   where id = p_id;
  perform set_config('surat.fungsi', '', true);
  perform surat_catat(p_id, 'unggah', 'SK bertanda tangan ' || v_nomor);
  return 'arsip';
end $_$;

CREATE FUNCTION public.surat_verifikasi(p_kode uuid) RETURNS jsonb
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  select coalesce((
    select jsonb_build_object('ditemukan', true, 'nomor', s.nomor, 'tanggal', s.tanggal, 'jenis', s.sah ->> 'jenis_nama',
      'perihal', s.sah ->> 'perihal', 'berlaku', s.status = 'disahkan', 'status', s.status, 'batal_pada', s.batal_pada,
      'penandatangan', jsonb_build_object('nama', s.sah -> 'penandatangan' ->> 'nama', 'sebutan', s.sah -> 'penandatangan' ->> 'sebutan',
                                          'jabatan', s.penandatangan, 'waktu', s.sah_pada),
      'sidik', md5(coalesce(s.sah::text, '')))
      from surat s where s.kode_verifikasi = p_kode and s.status in ('disahkan', 'dibatalkan')), jsonb_build_object('ditemukan', false))
$$;

CREATE FUNCTION public.survei_buka(p_token text) RETURNS jsonb
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  select jsonb_build_object('judul', s.judul, 'judul_en', s.judul_en, 'kelompok', s.kelompok, 'tahun_ts', s.tahun_ts,
    'mulai', s.mulai, 'selesai', s.selesai, 'pengantar', s.pengantar, 'pengantar_en', s.pengantar_en,
    'pertanyaan', s.pertanyaan, 'identitas', s.identitas,
    'buka', (now() at time zone 'Asia/Jakarta')::date between s.mulai and s.selesai)
  from public.survei s
  where length(coalesce(p_token, '')) >= 32 and s.token = p_token and not s.dicabut
$$;

CREATE FUNCTION public.survei_kirim(p_token text, p_klien uuid, p_jawaban jsonb, p_identitas jsonb DEFAULT NULL::jsonb) RETURNS boolean
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $_$
declare
  s public.survei;
  q jsonb;
  v jsonb;
  jenis text;
  wajib boolean;
  aktif boolean;
  sy jsonb;
  judul text;
  hari date := (now() at time zone 'Asia/Jakarta')::date;
  nm text := nullif(btrim(coalesce(p_identitas->>'nama', '')), '');
  ni text := nullif(btrim(coalesce(p_identitas->>'nim', '')), '');
  em text := nullif(btrim(coalesce(p_identitas->>'email', '')), '');
begin
  select * into s from public.survei where length(coalesce(p_token, '')) >= 32 and token = p_token;
  if not found or s.dicabut or hari < s.mulai or hari > s.selesai then
    raise exception 'Survei ini tidak sedang dibuka.';
  end if;
  if p_klien is null or p_jawaban is null or jsonb_typeof(p_jawaban) <> 'object'
     or pg_column_size(p_jawaban) > 20000 then
    raise exception 'Isian tidak sah.';
  end if;
  if exists (select 1 from jsonb_object_keys(p_jawaban) k
             where not exists (select 1 from jsonb_array_elements(s.pertanyaan) x where x->>'id' = k)) then
    raise exception 'Isian memuat pertanyaan yang tidak ada.';
  end if;
  for q in select * from jsonb_array_elements(s.pertanyaan) loop
    jenis := coalesce(q->>'jenis', 'skala');
    judul := left(coalesce(q->>'teks', q->>'id'), 80);
    v := p_jawaban -> (q->>'id');
    if v = 'null'::jsonb then v := null; end if;
    sy := q->'syarat';
    aktif := sy is null or jsonb_typeof(sy) <> 'object' or coalesce((p_jawaban ->> (sy->>'q')) in
      (select jsonb_array_elements_text(coalesce(sy->'nilai', '[]'::jsonb))), false);
    wajib := coalesce((q->>'wajib')::boolean, jenis in ('skala', 'pilihan'));
    if not aktif then
      if v is not null then raise exception 'Pertanyaan "%" tidak berlaku untuk jawaban Anda sebelumnya.', judul; end if;
      continue;
    end if;
    if v is null or (jenis = 'centang' and jsonb_typeof(v) = 'array' and jsonb_array_length(v) = 0) then
      if wajib then raise exception 'Pertanyaan wajib belum dijawab: %', judul; end if;
      continue;
    end if;
    if jenis = 'skala' then
      if jsonb_typeof(v) <> 'number' or (v #>> '{}') not in ('1', '2', '3', '4') then
        raise exception 'Jawaban "%" harus 1–4.', judul;
      end if;
    elsif jenis = 'pilihan' then
      if jsonb_typeof(v) <> 'string' or not exists
         (select 1 from jsonb_array_elements_text(coalesce(q->'opsi', '[]'::jsonb)) o where o = v #>> '{}') then
        raise exception 'Pilihan untuk "%" tidak dikenal.', judul;
      end if;
    elsif jenis = 'centang' then
      if jsonb_typeof(v) <> 'array' or exists (select 1 from jsonb_array_elements(v) x
           where jsonb_typeof(x) <> 'string' or not exists
             (select 1 from jsonb_array_elements_text(coalesce(q->'opsi', '[]'::jsonb)) o where o = x #>> '{}')) then
        raise exception 'Pilihan untuk "%" tidak dikenal.', judul;
      end if;
    elsif jenis = 'angka' then
      if jsonb_typeof(v) <> 'number'
         or (q->>'min' is not null and (v #>> '{}')::numeric < (q->>'min')::numeric)
         or (q->>'max' is not null and (v #>> '{}')::numeric > (q->>'max')::numeric) then
        raise exception 'Angka untuk "%" di luar rentang.', judul;
      end if;
    elsif jenis = 'singkat' then
      if jsonb_typeof(v) <> 'string' or length(v #>> '{}') > 200 then
        raise exception 'Isian "%" paling panjang 200 karakter.', judul;
      end if;
    else
      if jsonb_typeof(v) <> 'string' or length(v #>> '{}') > 2000 then
        raise exception 'Isian "%" paling panjang 2000 karakter.', judul;
      end if;
    end if;
  end loop;
  if s.identitas = 'tidak' then
    nm := null; ni := null; em := null;
  elsif s.identitas = 'wajib' and (nm is null or (ni is null and em is null)) then
    raise exception 'Isi nama serta NIM atau email.';
  end if;
  if length(nm) > 120 or length(ni) > 30 or length(em) > 120
     or (em is not null and em !~* '^[^@\s]+@[^@\s]+\.[^@\s]+$') then
    raise exception 'Identitas tidak sah (periksa panjang isian dan alamat email).';
  end if;
  insert into public.survei_jawaban (survei_id, klien, jawaban, nama, nim, email)
    values (s.id, p_klien, p_jawaban, nm, ni, em);
  return true;
exception when unique_violation then
  raise exception 'Survei ini sudah Anda isi dari perangkat ini. Terima kasih.';
end
$_$;

CREATE FUNCTION public.survei_rekap() RETURNS jsonb
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  select coalesce(jsonb_agg(x order by (x->>'mulai') desc, (x->>'id')::bigint desc), '[]'::jsonb) from (
    select s.rekap_terbit || jsonb_build_object('id', s.id, 'judul', s.judul, 'kelompok', s.kelompok, 'tahun_ts', s.tahun_ts,
      'mulai', s.mulai, 'selesai', s.selesai, 'terbit_pada', s.terbit_pada) x
    from public.survei s
    where s.publik and s.rekap_terbit is not null and s.mulai <= (now() at time zone 'Asia/Jakarta')::date) z
$$;

CREATE FUNCTION public.survei_rekap_hitung(p_id bigint) RETURNS jsonb
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  select jsonb_build_object(
      'n', (select count(*) from public.survei_jawaban j where j.survei_id = s.id),
      'pertanyaan', (select coalesce(jsonb_agg(jsonb_build_object('id', p->>'id', 'aspek', p->>'aspek', 'teks', p->>'teks',
                       'jenis', coalesce(p->>'jenis', 'skala'), 'opsi', p->'opsi')), '[]'::jsonb)
                     from jsonb_array_elements(s.pertanyaan) p
                     where coalesce(p->>'jenis', 'skala') in ('skala', 'pilihan', 'centang', 'angka')),
      'hitung', (select coalesce(jsonb_object_agg(t.k, t.arr), '{}'::jsonb) from (
          select e.key k, jsonb_build_array(
            count(*) filter (where e.value #>> '{}' = '1'), count(*) filter (where e.value #>> '{}' = '2'),
            count(*) filter (where e.value #>> '{}' = '3'), count(*) filter (where e.value #>> '{}' = '4')) arr
          from public.survei_jawaban j, jsonb_each(j.jawaban) e
          where j.survei_id = s.id and jsonb_typeof(e.value) = 'number'
            and e.key in (select p->>'id' from jsonb_array_elements(s.pertanyaan) p where coalesce(p->>'jenis', 'skala') = 'skala')
          group by e.key) t),
      'opsi', (select coalesce(jsonb_object_agg(u.k, u.o), '{}'::jsonb) from (
          select w.k, jsonb_object_agg(w.val, w.c) o from (
            select e.key k, v.val, count(*) c
            from public.survei_jawaban j, jsonb_each(j.jawaban) e,
              lateral (select e.value #>> '{}' val where jsonb_typeof(e.value) = 'string'
                       union all
                       select a from jsonb_array_elements_text(case when jsonb_typeof(e.value) = 'array' then e.value else '[]'::jsonb end) a) v
            where j.survei_id = s.id
              and e.key in (select p->>'id' from jsonb_array_elements(s.pertanyaan) p where p->>'jenis' in ('pilihan', 'centang'))
            group by e.key, v.val) w group by w.k) u),
      'angka', (select coalesce(jsonb_object_agg(t.k, t.arr), '{}'::jsonb) from (
          select e.key k, jsonb_build_array(count(*), round(avg((e.value #>> '{}')::numeric), 2)) arr
          from public.survei_jawaban j, jsonb_each(j.jawaban) e
          where j.survei_id = s.id and jsonb_typeof(e.value) = 'number'
            and e.key in (select p->>'id' from jsonb_array_elements(s.pertanyaan) p where p->>'jenis' = 'angka')
          group by e.key) t))
  from public.survei s where s.id = p_id
$$;

CREATE FUNCTION public.survei_tarik_terbit(p_id bigint) RETURNS void
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
begin
  if not (is_admin() or boleh_mutu()) then raise exception 'Rekap survei ditarik admin atau GKM.'; end if;
  update survei set rekap_terbit = null, terbit_pada = null, terbit_oleh = null where id = p_id;
end $$;

CREATE FUNCTION public.survei_terbitkan(p_id bigint) RETURNS integer
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare r jsonb;
begin
  if not (is_admin() or boleh_mutu()) then raise exception 'Rekap survei diterbitkan admin atau GKM.'; end if;
  r := survei_rekap_hitung(p_id);
  if r is null then raise exception 'Survei tidak ada.'; end if;
  update survei set rekap_terbit = r, terbit_pada = now(), terbit_oleh = auth.jwt() ->> 'email' where id = p_id;
  return (r ->> 'n')::int;
end $$;

CREATE FUNCTION public.ta_arsip_boleh(p_nim text) RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  select ta_bimbingan_boleh(p_nim) or exists (
    select 1 from jadwal_ta t, dosen d
     where upper(btrim(coalesce(t.nim, ''))) = upper(btrim(p_nim)) and d.id = me() and d.nidn is not null and d.nidn = any(t.pembimbing))
$$;

CREATE FUNCTION public.ta_arsip_catat(p_nim text, p_url text) RETURNS text
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $_$
declare v_nim text := upper(btrim(coalesce(p_nim, ''))); v_nama text; v_oleh text; v_lama text;
begin
  if not boleh_pengajuan('ta') then raise exception 'Arsip TA disimpan koordinator TA atau admin.'; end if;
  if ta_lulus_ta(v_nim) is null then raise exception 'Mahasiswa % belum lulus sidang akhir (atau revisinya belum selesai).', v_nim; end if;
  if coalesce(p_url, '') !~ '^https://(drive|docs)\.google\.com/\S+$' then raise exception 'Tautan arsip harus tautan Google Drive.'; end if;
  select t.nama_mahasiswa into v_nama from jadwal_ta t
   where upper(btrim(coalesce(t.nim, ''))) = v_nim and t.tahap = 'sidang_akhir' order by t.tanggal desc limit 1;
  select nama into v_oleh from dosen where id = me();
  select url into v_lama from ta_arsip where nim = v_nim;
  insert into ta_arsip (nim, nama, url, oleh) values (v_nim, v_nama, p_url, v_oleh)
  on conflict (nim) do update set nama = excluded.nama, url = excluded.url, oleh = excluded.oleh, dibuat = now();
  return v_lama;
end;
$_$;

CREATE FUNCTION public.ta_arsip_siap() RETURNS TABLE(nim text, nama text, judul text, lulus date, arsip_url text, arsip_dibuat timestamp with time zone, arsip_oleh text)
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  with s as (
    select upper(btrim(t.nim)) as nim, (array_agg(t.nama_mahasiswa order by t.tanggal desc))[1] as nama,
           (array_agg(t.judul order by t.tanggal desc))[1] as judul
      from jadwal_ta t
     where t.nim is not null and t.tahap = 'sidang_akhir' and t.status = 'selesai' and not t.riwayat
       and (t.hasil = 'lulus' or (t.hasil = 'lulus_revisi' and t.revisi_selesai is not null))
     group by 1)
  select s.nim, s.nama, s.judul, ta_lulus_ta(s.nim), a.url, a.dibuat, a.oleh
    from s left join ta_arsip a on a.nim = s.nim
   where boleh_pengajuan('ta')
   order by 4 desc, 2
$$;

CREATE FUNCTION public.ta_arsip_url(p_nim text) RETURNS text
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare v_url text;
begin
  if not ta_arsip_boleh(p_nim) then raise exception 'Arsip TA dibuka koordinator TA, admin, atau pembimbingnya.'; end if;
  select url into v_url from ta_arsip where nim = upper(btrim(p_nim));
  if v_url is null then raise exception 'Arsip TA mahasiswa ini belum disimpan.'; end if;
  return v_url;
end;
$$;

CREATE FUNCTION public.ta_atur_kuota(p_ts integer, p_sm text, p_dosen uuid, p_kuota integer) RETURNS text
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
begin
  if not boleh_pengajuan('ta') then raise exception 'Kuota TA diatur koordinator TA atau admin.'; end if;
  if p_ts is null or p_ts < 2000 or p_ts > 2100 then raise exception 'TS tidak sah.'; end if;
  if p_sm is null or p_sm not in ('Ganjil', 'Genap') then raise exception 'Semester harus Ganjil atau Genap.'; end if;
  if p_kuota is not null and (p_kuota < 0 or p_kuota > 100) then raise exception 'Kuota 0 sampai 100.'; end if;
  delete from ta_kuota where ts = p_ts and semester = p_sm and dosen_id is not distinct from p_dosen;
  if p_kuota is not null then insert into ta_kuota (ts, semester, dosen_id, kuota) values (p_ts, p_sm, p_dosen, p_kuota); end if;
  return 'ok';
end;
$$;

CREATE FUNCTION public.ta_ba_buka(p_jadwal bigint, p_alasan text) RETURNS text
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare j jadwal_ta; v_alasan text := btrim(coalesce(p_alasan, '')); v_oleh text;
begin
  if not boleh_tabel('jadwal_ta') then raise exception 'Berita acara dibuka kembali oleh koordinator TA atau admin.'; end if;
  if length(v_alasan) not between 5 and 500 then raise exception 'Tulis alasan membuka kembali (5–500 huruf).'; end if;
  select * into j from jadwal_ta where id = p_jadwal for update;
  if j.id is null then raise exception 'Jadwal seminar/sidang tidak ditemukan.'; end if;
  if j.ba_ditetapkan is null then raise exception 'Berita acara seminar ini belum ditetapkan.'; end if;
  select nama into v_oleh from dosen where id = me();
  update jadwal_ta set ba_ditetapkan = null, ba_oleh = null, nilai_akhir = null, hasil = null, revisi_selesai = null,
         siup_diunggah = null, siup_oleh = null,
         ba_dibuka = to_char(now() at time zone 'Asia/Jakarta', 'YYYY-MM-DD HH24:MI') || ' WIB, ' || coalesce(v_oleh, '?') || ': ' || v_alasan,
         oleh = v_oleh, diperbarui = now()
   where id = j.id;
  return 'dibuka';
end;
$$;

CREATE FUNCTION public.ta_ba_tetapkan(p_jadwal bigint, p_hasil text DEFAULT NULL::text, p_batas_revisi date DEFAULT NULL::date, p_catatan_revisi text DEFAULT NULL::text) RETURNS text
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare j jadwal_ta; r ta_rubrik; h jsonb; v_akhir numeric; v_hasil text; v_oleh text;
  angka constant text := 'FM990.00';
begin
  if not boleh_tabel('jadwal_ta') then raise exception 'Berita acara ditetapkan koordinator TA atau admin.'; end if;
  select * into j from jadwal_ta where id = p_jadwal for update;
  if j.id is null then raise exception 'Jadwal seminar/sidang tidak ditemukan.'; end if;
  if j.ba_ditetapkan is not null then raise exception 'Berita acara seminar ini sudah ditetapkan.'; end if;
  if j.status not in ('terjadwal', 'selesai') then
    raise exception 'Seminar/sidang ini berstatus %; ubah statusnya dulu di Data prodi.', j.status; end if;
  if not exists (select 1 from ta_nilai where jadwal_id = j.id) then raise exception 'Belum ada nilai untuk seminar ini.'; end if;
  h := ta_nilai_hitung(j.id);
  if jsonb_array_length(h -> 'kurang') > 0 then
    raise exception 'Nilai belum lengkap: % belum menilai.',
      (select string_agg((x ->> 'nama') || case when x ->> 'bagian' = 'bimbingan' then ' (proses bimbingan)' else '' end, ', ')
         from jsonb_array_elements(h -> 'kurang') x); end if;
  select * into r from ta_rubrik where id = (h ->> 'rubrik_id')::bigint;
  v_akhir := (h ->> 'nilai_akhir')::numeric;
  if v_akhir < r.batas_lulus then
    if coalesce(p_hasil, 'mengulang') <> 'mengulang' then
      raise exception 'Nilai akhir % di bawah batas lulus %: hasilnya mengulang.',
        replace(to_char(v_akhir, angka), '.', ','), replace(to_char(r.batas_lulus, angka), '.', ','); end if;
    v_hasil := 'mengulang';
  else
    if p_hasil is null or p_hasil not in ('lulus', 'lulus_revisi') then
      raise exception 'Nilai akhir % mencapai batas lulus %: pilih lulus atau lulus dengan revisi.',
        replace(to_char(v_akhir, angka), '.', ','), replace(to_char(r.batas_lulus, angka), '.', ','); end if;
    v_hasil := p_hasil;
  end if;
  if v_hasil = 'lulus_revisi' then
    if p_batas_revisi is null then raise exception 'Isi tenggat revisi.'; end if;
    if p_batas_revisi < j.tanggal then raise exception 'Tenggat revisi tidak boleh sebelum tanggal seminar.'; end if;
  end if;
  if length(coalesce(p_catatan_revisi, '')) > 2000 then raise exception 'Catatan revisi paling banyak 2000 huruf.'; end if;
  select nama into v_oleh from dosen where id = me();
  update jadwal_ta set status = 'selesai', hasil = v_hasil, nilai_akhir = v_akhir, rubrik_id = r.id,
         ba_ditetapkan = now(), ba_oleh = v_oleh, oleh = v_oleh, diperbarui = now(),
         batas_revisi = case when v_hasil = 'lulus_revisi' then p_batas_revisi end,
         catatan_revisi = case when v_hasil = 'lulus_revisi' then nullif(btrim(coalesce(p_catatan_revisi, '')), '') end,
         revisi_selesai = case when v_hasil = 'lulus_revisi' then revisi_selesai end
   where id = j.id;
  return v_hasil;
end;
$$;

CREATE FUNCTION public.ta_beban(p_ts integer, p_sm text) RETURNS TABLE(dosen_id uuid, nama text, kk text, kuota integer, kuota_sendiri boolean, beban integer, dibimbing integer)
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  select * from (
  select d.id, d.nama, ds.kelompok_keahlian as kk,
         coalesce(k.kuota, b.kuota) as kuota, k.kuota is not null as kuota_sendiri,
         (select count(*)::int from pengajuan_mahasiswa p
           where p.jenis = 'ta' and p.data ->> 'tahap_ta' = 'penetapan_pembimbing'
             and coalesce(nullif(p.data ->> 'pembimbing_awal', ''), p.pembimbing_id::text) = d.id::text
             and p.status not in ('draf', 'ditolak')
             and (p.dibuat at time zone 'Asia/Jakarta')::date >= semester_awal(p_ts, p_sm)
             and (p.dibuat at time zone 'Asia/Jakarta')::date < semester_akhir(p_ts, p_sm)) as beban,
         (select count(distinct upper(btrim(p.nim)))::int from pengajuan_mahasiswa p
           where p.jenis = 'ta' and p.data ->> 'tahap_ta' = 'penetapan_pembimbing' and p.pembimbing_id = d.id
             and p.status not in ('draf', 'ditolak')
             and (p.dibuat at time zone 'Asia/Jakarta')::date < semester_awal(p_ts, p_sm)
             and ta_lulus_ta(p.nim) is null) as dibimbing
    from pembimbing_pilihan() d
    join dosen ds on ds.id = d.id
    left join ta_kuota k on k.ts = p_ts and k.semester = p_sm and k.dosen_id = d.id
    left join ta_kuota b on b.ts = p_ts and b.semester = p_sm and b.dosen_id is null
   where me() is not null and p_sm in ('Ganjil', 'Genap')
  ) z
  -- 222 (pemilik 2026-11-30): DTPS saja; dosen bukan DTPS hanya bila sedang punya beban atau mahasiswa bimbingan lama.
  where z.beban > 0 or z.dibimbing > 0 or exists (select 1 from dosen x where x.id = z.id and coalesce(x.dtps, false))
  order by z.nama
$$;

CREATE FUNCTION public.ta_berkas_daftar() RETURNS jsonb
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  select coalesce(jsonb_agg(jsonb_build_object('tahap', tahap, 'kode', kode, 'label', label, 'keterangan', keterangan, 'wajib', wajib)
                            order by tahap, urut, kode), '[]'::jsonb)
    from ta_berkas where aktif
$$;

CREATE FUNCTION public.ta_bimbingan_boleh(p_nim text) RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  select boleh_pengajuan('ta') or exists (select 1 from ta_pembimbing_nim(p_nim) x where x.id = me())
$$;

CREATE FUNCTION public.ta_bimbingan_konfirmasi(p_ids bigint[], p_setuju boolean, p_catatan text DEFAULT NULL::text) RETURNS integer
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare b ta_bimbingan; v_nama text; v_n int := 0; v_catatan text := nullif(btrim(coalesce(p_catatan, '')), ''); v_pb boolean;
begin
  select nama into v_nama from dosen where id = me();
  if v_nama is null then raise exception 'Masuk sebagai dosen terdaftar dulu.'; end if;
  if p_setuju is null then raise exception 'Pilih konfirmasi atau kembalikan.'; end if;
  if not p_setuju and length(coalesce(v_catatan, '')) < 3 then raise exception 'Tulis alasan mengembalikan (minimal 3 huruf).'; end if;
  if length(coalesce(v_catatan, '')) > 1000 then raise exception 'Catatan paling banyak 1000 huruf.'; end if;
  for b in select * from ta_bimbingan where id = any(coalesce(p_ids, '{}')) order by id for update loop
    v_pb := exists (select 1 from ta_pembimbing_nim(b.nim) x where x.id = me());
    if not v_pb and not pengganti_pembimbing_boleh('koordinator_ta', b.diajukan) then
      raise exception 'Catatan bimbingan % dikonfirmasi dosen pembimbingnya. Koordinator TA dapat menggantikan mulai % (7 hari menunggu).',
        b.nama, to_char((b.diajukan + interval '7 days') at time zone 'Asia/Jakarta', 'DD-MM-YYYY HH24:MI'); end if;
    update ta_bimbingan set status = case when p_setuju then 'dikonfirmasi' else 'dikembalikan' end,
           catatan_pembimbing = v_catatan,
           konfirmasi_oleh = v_nama || case when v_pb then '' else ' (Koordinator TA, pengganti pembimbing)' end,
           konfirmasi_pada = now(), diperbarui = now()
     where id = b.id;
    v_n := v_n + 1;
  end loop;
  if v_n = 0 then raise exception 'Pilih catatan bimbingan dulu.'; end if;
  return v_n;
end;
$$;

CREATE FUNCTION public.ta_bimbingan_menunggu() RETURNS TABLE(nim text, nama text, n integer, tertua timestamp with time zone)
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  select upper(btrim(b.nim)), (array_agg(b.nama order by b.id desc))[1], count(*)::int, min(b.diajukan)
    from ta_bimbingan b
   where b.status = 'menunggu' and not ta_bimbingan_sah(b.status, b.diajukan)
     and exists (select 1 from ta_pembimbing_nim(b.nim) x where x.id = me())
   group by 1 order by 4
$$;

CREATE FUNCTION public.ta_bimbingan_rekap() RETURNS TABLE(nim text, nama text, pembimbing text, sah integer, menunggu integer, dikembalikan integer, terakhir date, tahap_lulus text)
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  with m as (
    select upper(btrim(o.nim)) as nim, o.nama, o.diperbarui as waktu from pengajuan_mahasiswa o
     where o.jenis = 'ta' and o.status not in ('draf', 'ditolak', 'dibatalkan')
    union all
    select upper(btrim(b.nim)), b.nama, b.dibuat from ta_bimbingan b),
  u as (select m.nim, (array_agg(m.nama order by m.waktu desc))[1] as nama from m group by m.nim)
  select u.nim, u.nama,
    (select string_agg(x.nama, ', ' order by x.ke) from ta_pembimbing_nim(u.nim) x),
    (select count(*) from ta_bimbingan b where upper(btrim(b.nim)) = u.nim and ta_bimbingan_sah(b.status, b.diajukan))::int,
    (select count(*) from ta_bimbingan b where upper(btrim(b.nim)) = u.nim and b.status = 'menunggu' and not ta_bimbingan_sah(b.status, b.diajukan))::int,
    (select count(*) from ta_bimbingan b where upper(btrim(b.nim)) = u.nim and b.status = 'dikembalikan')::int,
    (select max(b.tanggal) from ta_bimbingan b where upper(btrim(b.nim)) = u.nim),
    (select t.tahap from jadwal_ta t where upper(btrim(coalesce(t.nim, ''))) = u.nim and t.status = 'selesai' and t.hasil in ('lulus', 'lulus_revisi')
      order by case t.tahap when 'sidang_akhir' then 3 when 'seminar_kemajuan' then 2 else 1 end desc limit 1)
  from u
  where boleh_pengajuan('ta') or exists (select 1 from ta_pembimbing_nim(u.nim) x where x.id = me())
  order by 2
$$;

CREATE FUNCTION public.ta_bimbingan_sah(p_status text, p_diajukan timestamp with time zone) RETURNS boolean
    LANGUAGE sql STABLE
    SET search_path TO 'public'
    AS $$
  select p_status = 'dikonfirmasi' or (p_status = 'menunggu' and p_diajukan <= now() - interval '14 days')
$$;

CREATE FUNCTION public.ta_ganti_batal_ulang(p_id bigint, p_alasan text) RETURNS text
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare p pengajuan_mahasiswa; v_oleh text; v_alasan text := nullif(btrim(coalesce(p_alasan, '')), '');
begin
  if not boleh_pengajuan('ta') then raise exception 'Tanda pergantian dibatalkan koordinator TA atau admin.'; end if;
  select * into p from pengajuan_mahasiswa where id = p_id for update;
  if p.id is null or p.jenis <> 'ta' or coalesce(p.data ->> 'tahap_ta', '') <> 'penetapan_pembimbing' or p.status <> 'disetujui' then
    raise exception 'Hanya untuk penetapan pembimbing TA yang sudah disetujui.'; end if;
  if coalesce(p.data ->> 'ganti_pada', '') = '' then raise exception 'Penetapan ini tidak bertanda pembimbing/judul diganti.'; end if;
  if length(coalesce(v_alasan, '')) not between 5 and 300 then raise exception 'Tulis alasan (5–300 huruf), mis. "perbaikan ejaan judul".'; end if;
  select nama into v_oleh from dosen where id = me();
  update pengajuan_mahasiswa set diperbarui = now(),
         data = (data - 'ganti_pada') || jsonb_build_object('ganti_dibatalkan', jsonb_build_object(
           'tanggal', p.data ->> 'ganti_pada', 'oleh', coalesce(v_oleh, 'prodi'), 'pada', now(), 'alasan', v_alasan))
   where id = p.id;
  insert into pengajuan_riwayat (pengajuan_id, status, oleh, catatan, tahap)
  values (p.id, p.status, coalesce(v_oleh, 'prodi'),
          'Tanda "pembimbing/judul diganti" (' || to_char((p.data ->> 'ganti_pada')::date, 'DD-MM-YYYY')
          || ') dibatalkan: perbaikan data, bimbingan dan seminar tidak diulang. Alasan: ' || v_alasan, p.tahap);
  return 'dibatalkan';
end;
$$;

CREATE FUNCTION public.ta_ganti_pembimbing(p_id bigint, p_dosen uuid, p_dosen2 uuid, p_judul text, p_alasan text, p_hapus_lain boolean DEFAULT false) RETURNS text
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare p pengajuan_mahasiswa; v_luar boolean; v_lama text; v_lama2 text; v_baru text; v_dua text; v_oleh text; v_cocok boolean; v_n int; v_ulang boolean;
        v_alasan text := nullif(btrim(coalesce(p_alasan, '')), ''); v_judul text := nullif(btrim(coalesce(p_judul, '')), '');
begin
  if not boleh_pengajuan('ta') then raise exception 'Pembimbing TA diganti koordinator TA atau admin.'; end if;
  select * into p from pengajuan_mahasiswa where id = p_id for update;
  if p.id is null or p.jenis <> 'ta' or coalesce(p.data ->> 'tahap_ta', '') <> 'penetapan_pembimbing' then
    raise exception 'Pengajuan pembimbing TA tidak ditemukan.'; end if;
  if p.status <> 'disetujui' then
    raise exception 'Ganti pembimbing hanya pada penetapan yang sudah disahkan; sebelum itu pakai Tetapkan pembimbing.'; end if;
  if v_alasan is null or length(v_alasan) < 5 then raise exception 'Tulis alasan penggantian (bimbingan dibatalkan).'; end if;
  if v_judul is not null and length(v_judul) < 3 then raise exception 'Judul terlalu pendek.'; end if;
  if not exists (select 1 from pembimbing_pilihan() x where x.id = p_dosen) then raise exception 'Pilih pembimbing 1 dari daftar.'; end if;
  if p_dosen2 is not null and not exists (select 1 from pembimbing_pilihan() x where x.id = p_dosen2) then
    raise exception 'Pilih pembimbing 2 dari daftar.'; end if;
  if p_dosen2 = p_dosen then raise exception 'Pembimbing 2 harus berbeda dari pembimbing 1.'; end if;
  if p.pembimbing_id = p_dosen and (p.data ->> 'pembimbing_2') is not distinct from p_dosen2::text
     and (v_judul is null or v_judul = p.data ->> 'judul')
     and not (coalesce(p_hapus_lain, false) and p.data ? 'pembimbing_2_lain') then raise exception 'Pembimbing dan judul tidak berubah.'; end if;   -- 219
  v_ulang := p.pembimbing_id is distinct from p_dosen or (v_judul is not null and v_judul is distinct from p.data ->> 'judul');   -- 185
  v_cocok := ta_kk_cocok(p.data ->> 'kk_ta', (select d.kelompok_keahlian from dosen d where d.id = p_dosen));
  select nama into v_lama from dosen where id = p.pembimbing_id;
  select nama into v_lama2 from dosen where id::text = p.data ->> 'pembimbing_2';
  v_lama2 := coalesce(v_lama2, case when coalesce(p.data ->> 'pembimbing_2_lain', '') <> '' then (p.data ->> 'pembimbing_2_lain') || coalesce(', ' || (p.data ->> 'pembimbing_2_instansi'), '') || ' (di luar daftar)' end);   -- 219
  v_luar := p_dosen2 is not null or coalesce(p_hapus_lain, false);   -- 219: pembimbing 2 ketikan dibuang
  select nama into v_baru from dosen where id = p_dosen;
  select nama into v_dua from dosen where id = p_dosen2;
  select nama into v_oleh from dosen where id = me();
  update pengajuan_mahasiswa set pembimbing_id = p_dosen, diperbarui = now(),
         data = ((case when v_luar then data - 'pembimbing_2_lain' - 'pembimbing_2_instansi' - 'pembimbing_2_jabatan' else data end) - 'pembimbing_2')   -- 219
                || jsonb_build_object('pembimbing_awal', coalesce(nullif(data ->> 'pembimbing_awal', ''), p.pembimbing_id::text))
                || jsonb_strip_nulls(jsonb_build_object('pembimbing_2', p_dosen2::text, 'judul', v_judul,
                     'ganti_pada', case when v_ulang then to_char(now() at time zone 'Asia/Jakarta', 'YYYY-MM-DD') end))
   where id = p.id;
  update pengajuan_mahasiswa set pembimbing_id = p_dosen, diperbarui = now(),
         data = ((case when v_luar then data - 'pembimbing_2_lain' - 'pembimbing_2_instansi' - 'pembimbing_2_jabatan' else data end) - 'pembimbing_2')   -- 219
                || jsonb_strip_nulls(jsonb_build_object('pembimbing_2', p_dosen2::text))
   where upper(btrim(nim)) = upper(btrim(p.nim)) and jenis = 'ta' and id <> p.id
     and coalesce(data ->> 'tahap_ta', '') <> 'penetapan_pembimbing' and status in ('draf', 'pembimbing', 'admin', 'dikembalikan');
  get diagnostics v_n = row_count;
  insert into pengajuan_riwayat (pengajuan_id, status, oleh, catatan, tahap)
  values (p.id, p.status, coalesce(v_oleh, 'prodi') || ' (koordinator TA/admin)',
          'Bimbingan dibatalkan, pembimbing diganti. Pembimbing 1: ' || coalesce(v_lama, '-') || ' -> ' || v_baru
          || '; pembimbing 2: ' || coalesce(v_lama2, 'tidak ada') || ' -> ' || coalesce(v_dua, case when not v_luar and coalesce(p.data ->> 'pembimbing_2_lain', '') <> '' then (p.data ->> 'pembimbing_2_lain') || coalesce(', ' || (p.data ->> 'pembimbing_2_instansi'), '') || ' (di luar daftar)' end, 'tidak ada')
          || case when v_judul is not null and v_judul is distinct from p.data ->> 'judul'
                  then '; judul: ' || left(coalesce(p.data ->> 'judul', '-'), 300) || ' -> ' || left(v_judul, 300) else '' end
          || case when v_cocok then '' else '; di luar kelompok keahlian TA' end
          || case when v_n > 0 then '; ' || v_n || ' pengajuan TA berjalan ikut dipindah' else '' end
          || case when v_ulang then '; seminar proposal diulang' else '' end
          || '. Alasan: ' || left(v_alasan, 600), p.tahap);
  return 'diganti';
end;
$$;

CREATE FUNCTION public.ta_ganti_terakhir(p_nim text) RETURNS date
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  select nullif(o.data ->> 'ganti_pada', '')::date
    from pengajuan_mahasiswa o
   where upper(btrim(o.nim)) = upper(btrim(coalesce(p_nim, ''))) and o.jenis = 'ta'
     and o.data ->> 'tahap_ta' = 'penetapan_pembimbing' and o.status = 'disetujui'
   order by o.diperbarui desc, o.id desc limit 1
$$;

CREATE FUNCTION public.ta_jaga_ba() RETURNS trigger
    LANGUAGE plpgsql
    SET search_path TO 'public'
    AS $$
declare v_pesan constant text := 'Nilai, berita acara, dan tanda unggah SIUP diisi lewat halaman Penilaian seminar dan sidang TA.';
begin
  -- Hanya peran klien; fungsi security definer, SQL Editor, dan pemulihan cadangan berjalan sebagai pemilik.
  if current_user not in ('authenticated', 'anon') then return coalesce(new, old); end if;
  if tg_op = 'DELETE' then
    if old.ba_ditetapkan is not null then
      raise exception 'Berita acara seminar ini sudah ditetapkan; jadwalnya tidak bisa dihapus.'; end if;
    return old;
  end if;
  if tg_op = 'INSERT' then
    if new.rubrik_id is not null or new.nilai_akhir is not null or new.ba_ditetapkan is not null
       or new.ba_oleh is not null or new.ba_dibuka is not null or new.siup_diunggah is not null or new.siup_oleh is not null then
      raise exception '%', v_pesan; end if;
    return new;
  end if;
  if (new.rubrik_id, new.nilai_akhir, new.ba_ditetapkan, new.ba_oleh, new.ba_dibuka, new.siup_diunggah, new.siup_oleh)
     is distinct from (old.rubrik_id, old.nilai_akhir, old.ba_ditetapkan, old.ba_oleh, old.ba_dibuka, old.siup_diunggah, old.siup_oleh) then
    raise exception '%', v_pesan; end if;
  if old.ba_ditetapkan is not null
     and (new.tahap, new.nim, new.nama_mahasiswa, new.judul, new.pembimbing, new.penguji, new.penguji_luar, new.tanggal, new.status, new.hasil)
         is distinct from
         (old.tahap, old.nim, old.nama_mahasiswa, old.judul, old.pembimbing, old.penguji, old.penguji_luar, old.tanggal, old.status, old.hasil) then
    raise exception 'Berita acara seminar ini sudah ditetapkan; data seminar dan hasilnya dikunci. Koordinator TA bisa membukanya kembali di Penilaian seminar dan sidang TA.';
  end if;
  if old.ba_ditetapkan is null and new.hasil is distinct from old.hasil
     and exists (select 1 from ta_nilai t where t.jadwal_id = old.id) then
    raise exception 'Seminar ini sudah dinilai di situs; hasilnya ditetapkan di Penilaian seminar dan sidang TA.'; end if;
  return new;
end;
$$;

CREATE FUNCTION public.ta_jaga_kemiripan() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
begin
  if new.jenis = 'ta' and coalesce(new.data ->> 'tahap_ta', '') = 'sidang_akhir'
     and ((old.status = 'pembimbing' and new.status = 'admin') or (old.status = 'admin' and new.status = 'disetujui')) then
    if not (new.data ? 'kemiripan_cek') then
      raise exception 'Periksa laporan cek kemiripan dulu (isi persennya menurut laporan, lalu centang sudah diperiksa).'; end if;
    if (new.data -> 'kemiripan_cek' ->> 'persen')::numeric > ta_kemiripan_batas() then
      raise exception 'Kemiripan di atas batas: kembalikan ke mahasiswa untuk diperbaiki.'; end if;
  end if;
  return new;
end;
$$;

CREATE FUNCTION public.ta_jaga_urutan() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare v_pesan text;
begin
  if new.jenis = 'ta' and coalesce(new.data ->> 'tahap_ta', '') in ('seminar_kemajuan', 'sidang_akhir')
     and old.status in ('draf', 'dikembalikan') and new.status in ('pembimbing', 'admin') then
    v_pesan := ta_syarat_urutan(new.nim, new.data ->> 'tahap_ta');
    if v_pesan is not null then raise exception '%', v_pesan; end if;
  end if;
  return new;
end;
$$;

CREATE FUNCTION public.ta_kecualikan_urutan(p_nim text, p_tahap text, p_alasan text DEFAULT NULL::text) RETURNS text
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare v_nim text := btrim(coalesce(p_nim, '')); v_alasan text := nullif(btrim(coalesce(p_alasan, '')), ''); v_oleh text;
begin
  if not boleh_pengajuan('ta') then raise exception 'Pengecualian urutan tahap dicatat koordinator TA atau admin.'; end if;
  if length(v_nim) not between 3 and 30 then raise exception 'Isi NIM mahasiswa.'; end if;
  if p_tahap not in ('seminar_kemajuan', 'sidang_akhir') then raise exception 'Pilih tahap: seminar kemajuan atau sidang akhir.'; end if;
  if v_alasan is null then
    delete from ta_kecuali_urutan where upper(btrim(nim)) = upper(v_nim) and tahap = p_tahap;
    return 'dihapus';
  end if;
  if length(v_alasan) < 5 then raise exception 'Tulis alasan pengecualian (minimal 5 huruf).'; end if;
  select nama into v_oleh from dosen where id = me();
  update ta_kecuali_urutan set alasan = v_alasan, oleh = v_oleh, dibuat = now()
   where upper(btrim(nim)) = upper(v_nim) and tahap = p_tahap;
  if not found then
    insert into ta_kecuali_urutan (nim, tahap, alasan, oleh) values (v_nim, p_tahap, v_alasan, v_oleh);
  end if;
  return 'dicatat';
end;
$$;

CREATE FUNCTION public.ta_kemiripan_atur(p_batas numeric) RETURNS text
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
begin
  if not boleh_pengajuan('ta') then raise exception 'Batas kemiripan diatur koordinator TA atau admin.'; end if;
  if p_batas is null or p_batas not between 1 and 100 then raise exception 'Batas kemiripan: 1 sampai 100 persen.'; end if;
  update pengaturan set nilai = p_batas where kunci = 'ta_batas_kemiripan';
  return 'ok';
end;
$$;

CREATE FUNCTION public.ta_kemiripan_batas() RETURNS numeric
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  select coalesce((select nilai::numeric from pengaturan where kunci = 'ta_batas_kemiripan'), 25)
$$;

CREATE FUNCTION public.ta_kemiripan_periksa(p_id bigint, p_persen numeric) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare p pengajuan_mahasiswa; v_batas numeric := ta_kemiripan_batas(); v_nama text; v_cek jsonb;
begin
  if me() is null then raise exception 'Perlu masuk.'; end if;
  select * into p from pengajuan_mahasiswa where id = p_id for update;
  if p.id is null or p.jenis <> 'ta' or coalesce(p.data ->> 'tahap_ta', '') <> 'sidang_akhir' then
    raise exception 'Pengajuan sidang akhir tidak ditemukan.'; end if;
  if not (boleh_pengajuan('ta') or coalesce(p.pembimbing_id = me(), false)) then
    raise exception 'Cek kemiripan diperiksa pembimbing 1, koordinator TA, atau admin.'; end if;
  if p.status not in ('pembimbing', 'admin') then raise exception 'Pengajuan tidak sedang diperiksa.'; end if;
  if p_persen is null or p_persen < 0 or p_persen > 100 then raise exception 'Isi persen kemiripan menurut laporan (0 sampai 100).'; end if;
  if not exists (select 1 from pengajuan_berkas b where b.pengajuan_id = p.id and b.jenis = 'ta_kemiripan') then
    raise exception 'Laporan cek kemiripan belum diunggah mahasiswa: kembalikan dengan catatan.'; end if;
  if p_persen > v_batas then
    raise exception 'Kemiripan % %% di atas batas % %%: kembalikan ke mahasiswa untuk diperbaiki.', round(p_persen, 2), v_batas; end if;
  select nama into v_nama from dosen where id = me();
  v_cek := jsonb_build_object('persen', round(p_persen, 2), 'batas', v_batas, 'oleh', coalesce(v_nama, 'prodi'), 'waktu', now());
  update pengajuan_mahasiswa set data = data || jsonb_build_object('kemiripan_cek', v_cek) where id = p.id;
  insert into pengajuan_riwayat (pengajuan_id, status, oleh, catatan, tahap)
  values (p.id, p.status, coalesce(v_nama, 'prodi'),
          'Cek kemiripan diperiksa: ' || round(p_persen, 2) || ' % (batas ' || v_batas || ' %).', p.tahap);
  return v_cek;
end;
$$;

CREATE FUNCTION public.ta_kk_cocok(p_kk_ta text, p_kk_dosen text) RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  select coalesce((select nilai from pengaturan where kunci = 'ta_kk_wajib'), 0) = 0   -- 224: lintas KK boleh
      or (coalesce(p_kk_ta, '') <> '' and coalesce(p_kk_dosen, '') <> ''
          and (p_kk_ta = p_kk_dosen or exists (select 1 from ta_kk_dekat k
               where (k.kk_a = p_kk_ta and k.kk_b = p_kk_dosen) or (k.kk_a = p_kk_dosen and k.kk_b = p_kk_ta))))
$$;

CREATE FUNCTION public.ta_koordinasi_catat(p_id bigint, p_tembusan integer) RETURNS void
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare p pengajuan_mahasiswa; v_nama text;
begin
  perform ta_koordinasi_siapkan(p_id);   -- hak dan keadaan sama
  select * into p from pengajuan_mahasiswa where id = p_id;
  select nama into v_nama from dosen where id = me();
  insert into pengajuan_riwayat (pengajuan_id, status, oleh, catatan, tahap)
  values (p.id, p.status, coalesce(v_nama, 'prodi'),
          'Email koordinasi jadwal dikirim ke mahasiswa' || case when coalesce(p_tembusan, 0) > 0
            then ' (tembusan ke ' || p_tembusan || ' dosen)' else '' end || '.', p.tahap);
end;
$$;

CREATE FUNCTION public.ta_koordinasi_siapkan(p_id bigint) RETURNS jsonb
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare p pengajuan_mahasiswa; v_dosen jsonb;
begin
  if not boleh_pengajuan('ta') then raise exception 'Email koordinasi dikirim Koordinator TA atau admin prodi.'; end if;
  select * into p from pengajuan_mahasiswa where id = p_id;
  if p.id is null or p.jenis <> 'ta' or coalesce(p.data ->> 'tahap_ta', '') not in ('seminar_proposal', 'seminar_kemajuan', 'sidang_akhir') then
    raise exception 'Pengajuan seminar/sidang TA tidak ditemukan.'; end if;
  if p.status not in ('admin', 'disetujui') then raise exception 'Pembimbing belum menyatakan mahasiswa layak maju.'; end if;
  if not ta_penguji_lengkap(p) then raise exception 'Penguji belum ditetapkan Koordinator TA.'; end if;
  if exists (select 1 from jadwal_ta j where j.pengajuan_id = p.id and j.status = 'selesai') then
    raise exception 'Seminar/sidang ini sudah selesai.'; end if;
  select coalesce(jsonb_agg(jsonb_build_object('id', x.id, 'nama', x.nama, 'email', x.email, 'peran', x.peran) order by x.u), '[]'::jsonb)
    into v_dosen
    from (select d.id, d.nama, d.email, 'Pembimbing 1' peran, 1 u from dosen d where d.id = p.pembimbing_id
          union all
          select d.id, d.nama, d.email, 'Pembimbing 2', 2 from dosen d where d.id = nullif(p.data ->> 'pembimbing_2', '')::uuid
          union all
          select d.id, d.nama, d.email, 'Penguji ' || o.n || case when o.n = 1 and p.data ->> 'tahap_ta' = 'sidang_akhir' then ' (ketua sidang)' else '' end,
                 2 + o.n::int
            from unnest(p.ta_penguji) with ordinality o(nidn, n) join dosen d on d.nidn = o.nidn) x;
  return jsonb_build_object('id', p.id, 'nim', p.nim, 'nama', p.nama, 'email', p.email, 'tahap_ta', p.data ->> 'tahap_ta',
    'judul', p.data ->> 'judul', 'dosen', v_dosen, 'pembimbing_2_lain', nullif(p.data ->> 'pembimbing_2_lain', ''),
    'penguji_luar', p.ta_penguji_luar);
end;
$$;

CREATE FUNCTION public.ta_lampiran_dihapus(p_kunci text, p_id bigint) RETURNS text
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
begin
  if not mhs_kunci_sah(p_kunci) then raise exception 'Kunci layanan salah.'; end if;
  update ta_bimbingan set lampiran_url = null, lampiran_dihapus = now(), diperbarui = now()
   where id = p_id and lampiran_url is not null and ta_lulus_pada(nim) + 30 <= (now() at time zone 'Asia/Jakarta')::date;
  return case when found then 'dihapus' else 'tidak' end;
end;
$$;

CREATE FUNCTION public.ta_lampiran_kedaluwarsa(p_kunci text) RETURNS TABLE(id bigint, url text)
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
begin
  if not mhs_kunci_sah(p_kunci) then raise exception 'Kunci layanan salah.'; end if;
  return query
    select b.id, b.lampiran_url from ta_bimbingan b
     where b.lampiran_url is not null and ta_lulus_pada(b.nim) + 30 <= (now() at time zone 'Asia/Jakarta')::date
     order by b.id limit 200;
end;
$$;

CREATE FUNCTION public.ta_lulus_pada(p_nim text) RETURNS date
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  select max(case when t.hasil = 'lulus' then t.tanggal when t.hasil = 'lulus_revisi' then t.revisi_selesai end)
    from jadwal_ta t
   where upper(btrim(coalesce(t.nim, ''))) = upper(btrim(p_nim)) and t.tahap = 'sidang_akhir' and t.status = 'selesai'
     and (t.hasil = 'lulus' or (t.hasil = 'lulus_revisi' and t.revisi_selesai is not null))
$$;

CREATE FUNCTION public.ta_lulus_ta(p_nim text) RETURNS date
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  select max(t.tanggal) from jadwal_ta t
   where upper(btrim(coalesce(t.nim, ''))) = upper(btrim(p_nim)) and t.tahap = 'sidang_akhir' and t.status = 'selesai'
     and (t.hasil = 'lulus' or (t.hasil = 'lulus_revisi' and t.revisi_selesai is not null))
$$;

CREATE FUNCTION public.ta_metopen() RETURNS TABLE(pengajuan_id bigint, nim text, nama text, judul text, pembimbing text, dibuat timestamp with time zone, status text, tanggal date, status_jadwal text, hasil text, nilai_akhir numeric, ba_ditetapkan timestamp with time zone)
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
begin
  if me() is null or coalesce((select d.peran from dosen d where d.id = me()), '') = 'asesor' then
    raise exception 'Khusus dosen dan admin prodi.'; end if;
  return query
  select o.id, o.nim, o.nama, o.data ->> 'judul',
         (select string_agg(t.nama, ', ' order by t.ke) from ta_pembimbing_nim(o.nim) t),
         o.dibuat, o.status, j.tanggal, j.status, j.hasil, j.nilai_akhir::numeric, j.ba_ditetapkan
    from pengajuan_mahasiswa o
    left join lateral (select * from jadwal_ta t where t.pengajuan_id = o.id and t.status <> 'batal'
                        order by t.tanggal desc, t.id desc limit 1) j on true
   where o.jenis = 'ta' and o.data ->> 'tahap_ta' = 'seminar_proposal' and coalesce((o.data ->> 'metopen')::boolean, false)
     and o.status not in ('dibatalkan', 'ditolak')
   order by o.dibuat desc, o.id desc;
end;
$$;

CREATE FUNCTION public.ta_mk_pilihan_galat(p_data jsonb) RETURNS text
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare v_kk text := coalesce(p_data ->> 'kk_ta', ''); v jsonb := p_data -> 'mk_pilihan_ta'; n int;
begin
  if coalesce(p_data ->> 'kurikulum_ta', '') <> 'K26' then return null; end if;
  if v_kk = '' then return 'Pilih kelompok keahlian topik TA.'; end if;
  if v is null or jsonb_typeof(v) <> 'array' or jsonb_array_length(v) <> 2 then
    return 'Pilih 2 mata kuliah pilihan sesuai bidang TA yang telah, sedang, atau akan Anda ambil.'; end if;
  select count(distinct m.kode) into n from ref_mata_kuliah m
   where m.kurikulum = 'K26' and m.sifat = 'pilihan' and m.peminatan = v_kk
     and m.kode in (select jsonb_array_elements_text(v));
  if n <> 2 then return 'Kedua mata kuliah pilihan harus MK pilihan K26 bidang ' || v_kk || ' dan berbeda.'; end if;
  return null;
end;
$$;

CREATE FUNCTION public.ta_nilai_hapus(p_id bigint) RETURNS text
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare n ta_nilai; j jadwal_ta;
begin
  select * into n from ta_nilai where id = p_id;
  if n.id is null then raise exception 'Nilai tidak ditemukan.'; end if;
  select * into j from jadwal_ta where id = n.jadwal_id for update;
  if j.ba_ditetapkan is not null then raise exception 'Berita acara sudah ditetapkan; nilai tidak bisa dihapus.'; end if;
  if not (boleh_tabel('jadwal_ta') or (n.penilai_nidn is not null and n.penilai_nidn = (select nidn from dosen where id = me()))) then
    raise exception 'Nilai dihapus penilainya sendiri, koordinator TA, atau admin.'; end if;
  delete from ta_nilai where id = n.id;
  -- Tanpa nilai lagi: jadwal kembali memakai versi form terbaru.
  if not exists (select 1 from ta_nilai where jadwal_id = j.id) then update jadwal_ta set rubrik_id = null where id = j.id; end if;
  return 'dihapus';
end;
$$;

CREATE FUNCTION public.ta_nilai_hitung(p_jadwal bigint) RETURNS jsonb
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare j jadwal_ta; r ta_rubrik; v_rp numeric; v_rb numeric; v_rm numeric; v_akhir numeric; v_kurang jsonb; v_luar boolean;
  v_wp numeric; v_wm numeric; v_wb numeric; v_jml numeric := 0; v_w numeric := 0;
begin
  select * into j from jadwal_ta where id = p_jadwal;
  r := ta_rubrik_jadwal(j);
  v_luar := nullif(btrim(coalesce(j.penguji_luar, '')), '') is not null;
  v_wp := coalesce(r.bobot_penguji, 0); v_wm := coalesce(r.bobot_bimbingan, 0); v_wb := 100 - v_wp - v_wm;
  select round(avg(t.total), 2) into v_rp from ta_nilai t where t.jadwal_id = j.id and t.bagian = 'seminar'
     and (t.penilai_nidn = any(j.penguji) or (t.penilai_nidn is null and v_luar));
  select round(avg(t.total), 2) into v_rb from ta_nilai t where t.jadwal_id = j.id and t.bagian = 'seminar' and t.penilai_nidn = any(j.pembimbing);
  if v_wm > 0 then
    select round(avg(t.total), 2) into v_rm from ta_nilai t where t.jadwal_id = j.id and t.bagian = 'bimbingan' and t.penilai_nidn = any(j.pembimbing);
  end if;
  if v_rp is not null and v_wp > 0 then v_jml := v_jml + v_rp * v_wp; v_w := v_w + v_wp; end if;
  if v_rb is not null and v_wb > 0 then v_jml := v_jml + v_rb * v_wb; v_w := v_w + v_wb; end if;
  if v_rm is not null and v_wm > 0 then v_jml := v_jml + v_rm * v_wm; v_w := v_w + v_wm; end if;
  v_akhir := case when v_w > 0 then round(v_jml / v_w, 2) end;
  select coalesce(jsonb_agg(jsonb_build_object('peran', x.peran, 'bagian', x.bagian, 'nidn', x.nidn, 'nama', coalesce(d.nama, x.nidn))
                            order by x.urut), '[]')
    into v_kurang
    from (select 'pembimbing' as peran, 'seminar' as bagian, u.n as nidn, u.o as urut from unnest(j.pembimbing) with ordinality u(n, o)
          union all select 'penguji', 'seminar', u.n, 100 + u.o from unnest(j.penguji) with ordinality u(n, o)
          union all select 'pembimbing', 'bimbingan', u.n, 200 + u.o from unnest(j.pembimbing) with ordinality u(n, o) where v_wm > 0) x
    left join dosen d on d.nidn = x.nidn
   where not exists (select 1 from ta_nilai t where t.jadwal_id = j.id and t.bagian = x.bagian and t.penilai_nidn = x.nidn);
  if v_luar and not exists (select 1 from ta_nilai t where t.jadwal_id = j.id and t.penilai_nidn is null) then
    v_kurang := v_kurang || jsonb_build_array(jsonb_build_object('peran', 'penguji', 'bagian', 'seminar', 'nidn', null, 'nama', btrim(j.penguji_luar)));
  end if;
  return jsonb_build_object('rubrik_id', r.id, 'rata_penguji', v_rp, 'rata_pembimbing', v_rb, 'rata_bimbingan', v_rm,
    'nilai_akhir', v_akhir, 'kurang', v_kurang,
    'saran', case when v_akhir is null then null when v_akhir < r.batas_lulus then 'mengulang' else 'lulus' end);
end;
$$;

CREATE FUNCTION public.ta_nilai_rekap(p_jadwal bigint) RETURNS jsonb
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare j jadwal_ta; r ta_rubrik; v_koor boolean := boleh_tabel('jadwal_ta'); v_luar boolean;
begin
  select * into j from jadwal_ta where id = p_jadwal;
  if j.id is null then raise exception 'Jadwal seminar/sidang tidak ditemukan.'; end if;
  if not (v_koor or ta_panel_saya(j.id) is not null) then
    raise exception 'Rekap nilai dibuka pembimbing/penguji seminar ini, koordinator TA, atau admin.'; end if;
  r := ta_rubrik_jadwal(j);
  v_luar := nullif(btrim(coalesce(j.penguji_luar, '')), '') is not null;
  return jsonb_build_object(
    'jadwal', jsonb_build_object('id', j.id, 'tahap', j.tahap, 'nama_mahasiswa', j.nama_mahasiswa, 'nim', j.nim, 'judul', j.judul,
      'tanggal', j.tanggal, 'jam', j.jam, 'ruang', j.ruang, 'status', j.status, 'hasil', j.hasil, 'batas_revisi', j.batas_revisi,
      'catatan_revisi', j.catatan_revisi, 'penguji_luar', j.penguji_luar, 'nilai_akhir', j.nilai_akhir,
      'ba_ditetapkan', j.ba_ditetapkan, 'ba_oleh', j.ba_oleh, 'ba_dibuka', j.ba_dibuka),
    'rubrik', case when r.id is null then null else to_jsonb(r) end,
    'panel', (select coalesce(jsonb_agg(jsonb_build_object('peran', x.peran, 'nidn', x.nidn, 'nama', coalesce(d.nama, x.nidn)) order by x.urut), '[]')
                from (select 'pembimbing' as peran, u.n as nidn, u.o as urut from unnest(j.pembimbing) with ordinality u(n, o)
                      union all select 'penguji', u.n, 100 + u.o from unnest(j.penguji) with ordinality u(n, o)) x
                left join dosen d on d.nidn = x.nidn),
    'nilai', (select coalesce(jsonb_agg(jsonb_build_object('id', t.id, 'bagian', t.bagian, 'peran', t.peran, 'nidn', t.penilai_nidn,
                'nama', t.penilai_nama, 'nilai', t.nilai, 'total', t.total, 'catatan', t.catatan, 'diisi_oleh', t.diisi_oleh,
                'diwakilkan', t.diwakilkan, 'diperbarui', t.diperbarui, 'rubrik_id', t.rubrik_id,
                'di_panel', case when t.bagian = 'bimbingan' then t.penilai_nidn = any(j.pembimbing)
                                 else t.penilai_nidn = any(j.pembimbing) or t.penilai_nidn = any(j.penguji) or (t.penilai_nidn is null and v_luar) end)
                order by t.bagian desc, t.peran, t.penilai_nama), '[]') from ta_nilai t where t.jadwal_id = j.id),
    'hitung', ta_nilai_hitung(j.id),
    'saya', jsonb_build_object('peran', ta_panel_saya(j.id), 'koordinator', v_koor));
end;
$$;

CREATE FUNCTION public.ta_nilai_simpan(p_jadwal bigint, p_nilai jsonb, p_catatan text DEFAULT NULL::text, p_nidn text DEFAULT NULL::text, p_nama_luar text DEFAULT NULL::text, p_bagian text DEFAULT 'seminar'::text) RETURNS numeric
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare j jadwal_ta; r ta_rubrik; k jsonb; v numeric; v_bersih jsonb := '{}'; v_total numeric := 0; v_jumlah numeric := 0;
  v_saya dosen; v_peran text; v_nidn text; v_nama text; v_wakil boolean := false; v_kunci text;
  v_bagian text := coalesce(p_bagian, 'seminar'); v_komp jsonb;
begin
  if v_bagian not in ('seminar', 'bimbingan') then raise exception 'Bagian nilai: seminar atau bimbingan.'; end if;
  select * into j from jadwal_ta where id = p_jadwal for update;
  if j.id is null then raise exception 'Jadwal seminar/sidang tidak ditemukan.'; end if;
  if j.ba_ditetapkan is not null then
    raise exception 'Berita acara sudah ditetapkan; nilai tidak bisa diubah. Minta koordinator TA membukanya kembali.'; end if;
  if j.status not in ('terjadwal', 'selesai') then
    raise exception 'Seminar/sidang ini berstatus %; nilai tidak bisa diisi.', j.status; end if;
  select * into v_saya from dosen where id = me();
  if v_saya.id is null then raise exception 'Masuk sebagai dosen terdaftar dulu.'; end if;

  if p_nidn is null and nullif(btrim(coalesce(p_nama_luar, '')), '') is null then
    v_nidn := v_saya.nidn; v_nama := v_saya.nama;                                  -- nilai saya sendiri
  else
    if not boleh_tabel('jadwal_ta') then
      raise exception 'Nilai atas nama penilai lain diisikan koordinator TA atau admin.'; end if;
    v_wakil := true;
    if p_nidn is not null then
      v_nidn := btrim(p_nidn);
      select nama into v_nama from dosen where nidn = v_nidn;
      v_nama := coalesce(v_nama, v_nidn);
      if v_nidn = v_saya.nidn then v_wakil := false; end if;
    else
      if nullif(btrim(coalesce(j.penguji_luar, '')), '') is null then
        raise exception 'Seminar ini tidak punya penguji luar; isi dulu di Data prodi › Jadwal seminar/sidang TA.'; end if;
      v_nama := btrim(p_nama_luar);
      if length(v_nama) not between 2 and 200 then raise exception 'Nama penguji luar 2–200 huruf.'; end if;
      v_peran := 'penguji';
    end if;
  end if;
  if v_peran is null then
    v_peran := case when v_nidn = any(j.pembimbing) then 'pembimbing' when v_nidn = any(j.penguji) then 'penguji' end;
    if v_peran is null then
      raise exception '% bukan pembimbing atau penguji seminar ini.', case when v_wakil then v_nama else 'Anda' end; end if;
  end if;

  r := ta_rubrik_jadwal(j);
  if r.id is null then raise exception 'Form penilaian tahap ini belum ada.'; end if;
  if v_bagian = 'bimbingan' then
    if v_peran <> 'pembimbing' then raise exception 'Nilai proses bimbingan diisi pembimbing.'; end if;
    if coalesce(r.bobot_bimbingan, 0) = 0 then raise exception 'Form penilaian tahap ini tidak memakai nilai proses bimbingan.'; end if;
    v_komp := r.komponen_bimbingan;
  else
    v_komp := r.komponen;
  end if;
  if jsonb_typeof(p_nilai) is distinct from 'object' then raise exception 'Isi nilai tiap komponen.'; end if;
  for k in select x from jsonb_array_elements(v_komp) x loop
    if jsonb_typeof(p_nilai -> (k ->> 'kode')) is distinct from 'number' then
      raise exception 'Isi nilai "%" (0–100).', k ->> 'label'; end if;
    v := (p_nilai ->> (k ->> 'kode'))::numeric;
    if v < 0 or v > 100 then raise exception 'Nilai "%" harus 0–100.', k ->> 'label'; end if;
    v := round(v, 2);
    v_bersih := v_bersih || jsonb_build_object(k ->> 'kode', v);
    v_total := v_total + v * (k ->> 'bobot')::numeric;
    v_jumlah := v_jumlah + (k ->> 'bobot')::numeric;
  end loop;
  if exists (select 1 from jsonb_object_keys(p_nilai) x where not (v_bersih ? x)) then
    raise exception 'Ada nilai untuk komponen yang tidak ada di form penilaian; muat ulang halaman.'; end if;
  if length(coalesce(p_catatan, '')) > 2000 then raise exception 'Catatan paling banyak 2000 huruf.'; end if;
  v_total := round(v_total / v_jumlah, 2);

  if j.rubrik_id is null then update jadwal_ta set rubrik_id = r.id where id = j.id; end if;
  v_kunci := coalesce(v_nidn, 'luar:' || lower(v_nama));
  update ta_nilai set peran = v_peran, penilai_nama = v_nama, rubrik_id = r.id, nilai = v_bersih, total = v_total,
         catatan = nullif(btrim(coalesce(p_catatan, '')), ''), diisi_oleh = v_saya.nama, diwakilkan = v_wakil, diperbarui = now()
   where jadwal_id = j.id and bagian = v_bagian and coalesce(penilai_nidn, 'luar:' || lower(btrim(penilai_nama))) = v_kunci;
  if not found then
    insert into ta_nilai (jadwal_id, rubrik_id, bagian, peran, penilai_nidn, penilai_nama, nilai, total, catatan, diisi_oleh, diwakilkan)
    values (j.id, r.id, v_bagian, v_peran, v_nidn, v_nama, v_bersih, v_total, nullif(btrim(coalesce(p_catatan, '')), ''), v_saya.nama, v_wakil);
  end if;
  return v_total;
end;
$$;

CREATE FUNCTION public.ta_nilai_tugas() RETURNS TABLE(jadwal_id bigint, tahap text, nama_mahasiswa text, tanggal date, tugas text)
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  with saya as (select nidn from dosen where id = me()),
       kini as (select (now() at time zone 'Asia/Jakarta')::date as hari)
  select j.id, j.tahap, j.nama_mahasiswa, j.tanggal, 'nilai'
    from jadwal_ta j, saya, kini
   where saya.nidn is not null and (saya.nidn = any(j.pembimbing) or saya.nidn = any(j.penguji)) and not j.riwayat
     and j.status in ('terjadwal', 'selesai') and j.ba_ditetapkan is null and j.tanggal <= kini.hari
     and (not exists (select 1 from ta_nilai t where t.jadwal_id = j.id and t.bagian = 'seminar' and t.penilai_nidn = saya.nidn)
          or (saya.nidn = any(j.pembimbing) and coalesce((public.ta_rubrik_jadwal(j)).bobot_bimbingan, 0) > 0
              and not exists (select 1 from ta_nilai t where t.jadwal_id = j.id and t.bagian = 'bimbingan' and t.penilai_nidn = saya.nidn)))
  union all
  select j.id, j.tahap, j.nama_mahasiswa, j.tanggal, 'tetapkan'
    from jadwal_ta j, kini
   where boleh_tabel('jadwal_ta') and not j.riwayat and j.status in ('terjadwal', 'selesai') and j.ba_ditetapkan is null
     and j.tanggal <= kini.hari and exists (select 1 from ta_nilai t where t.jadwal_id = j.id)
  union all
  select j.id, j.tahap, j.nama_mahasiswa, j.tanggal, 'siup'
    from jadwal_ta j, saya
   where saya.nidn is not null and saya.nidn = any(j.pembimbing) and not j.riwayat and j.ba_ditetapkan is not null
     and j.siup_diunggah is null
  union all
  select (select max(t.id) from jadwal_ta t where upper(btrim(coalesce(t.nim, ''))) = a.nim and t.tahap = 'sidang_akhir'),
         'sidang_akhir', a.nama, a.lulus, 'arsip'
    from ta_arsip_siap() a
   where a.arsip_url is null
  order by 4, 1
$$;

CREATE FUNCTION public.ta_panel_saya(p_jadwal bigint) RETURNS text
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  select case when d.nidn = any(j.pembimbing) then 'pembimbing' when d.nidn = any(j.penguji) then 'penguji' end
    from jadwal_ta j, dosen d where j.id = p_jadwal and d.id = me() and d.nidn is not null
$$;

CREATE FUNCTION public.ta_pembimbing_nim(p_nim text) RETURNS TABLE(id uuid, nama text, ke integer)
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  with p as (
    select o.pembimbing_id, o.data ->> 'pembimbing_2' as p2 from pengajuan_mahasiswa o
     where upper(btrim(o.nim)) = upper(btrim(p_nim)) and o.jenis = 'ta' and o.pembimbing_id is not null
       and o.status not in ('draf', 'ditolak', 'dibatalkan')
     order by (o.data ->> 'tahap_ta' = 'penetapan_pembimbing' and o.status = 'disetujui') desc, o.diperbarui desc, o.id desc
     limit 1)
  select d.id, d.nama, 1 from p join dosen d on d.id = p.pembimbing_id
  union all
  select d.id, d.nama, 2 from p join dosen d on d.id::text = p.p2 where d.id <> p.pembimbing_id
  order by 3
$$;

CREATE FUNCTION public.ta_penguji_lengkap(p public.pengajuan_mahasiswa) RETURNS boolean
    LANGUAGE sql IMMUTABLE
    SET search_path TO 'public'
    AS $$
  select cardinality(p.ta_penguji) >= 2 or (cardinality(p.ta_penguji) = 1 and p.ta_penguji_luar is not null)
$$;

CREATE FUNCTION public.ta_periksa_berkas() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare v_kurang text; v_tahap text := coalesce(new.data ->> 'tahap_ta', '');
begin
  if new.jenis = 'ta' and v_tahap in ('penetapan_pembimbing', 'seminar_proposal', 'seminar_kemajuan', 'sidang_akhir')
     and old.status in ('draf', 'dikembalikan') and new.status in ('pembimbing', 'admin') then
    select string_agg(t.label, ', ' order by t.urut, t.kode) into v_kurang
      from ta_berkas t
     where t.tahap = v_tahap and t.aktif and t.wajib
       and not exists (select 1 from pengajuan_berkas b where b.pengajuan_id = new.id and b.jenis = t.kode);
    if v_kurang is not null then
      raise exception 'Berkas wajib % belum lengkap: %.',
        case v_tahap when 'penetapan_pembimbing' then 'pengajuan pembimbing TA' when 'seminar_proposal' then 'seminar proposal'
                     when 'seminar_kemajuan' then 'seminar kemajuan' else 'sidang akhir' end,
        v_kurang;
    end if;
  end if;
  return new;
end;
$$;

CREATE FUNCTION public.ta_periksa_bimbingan() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare h jsonb; v_tahap text := coalesce(new.data ->> 'tahap_ta', '');
begin
  if new.jenis = 'ta' and v_tahap in ('seminar_proposal', 'seminar_kemajuan', 'sidang_akhir')
     and old.status in ('draf', 'dikembalikan') and new.status in ('pembimbing', 'admin') then
    h := ta_syarat_bimbingan_hitung(new.nim, v_tahap);
    if not (h ->> 'cukup')::boolean then
      raise exception 'Bimbingan terkonfirmasi%: baru % dari minimal %. Catat bimbingan Anda di bagian Catatan bimbingan dan minta pembimbing mengonfirmasinya (catatan yang 14 hari tidak ditanggapi terkonfirmasi otomatis).',
        case when h ->> 'sejak' is not null then ' sejak ' || case v_tahap when 'seminar_kemajuan' then 'seminar proposal' else 'seminar kemajuan' end
             || ' (' || to_char((h ->> 'sejak')::date, 'DD-MM-YYYY') || ')'
             when h ->> 'ganti_pada' is not null then ' sejak pembimbing/judul diganti (' || to_char((h ->> 'ganti_pada')::date, 'DD-MM-YYYY') || ')'
             else '' end,
        h ->> 'terhitung', h ->> 'minimal';
    end if;
  end if;
  return new;
end;
$$;

CREATE FUNCTION public.ta_periksa_kemiripan() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare v_batas numeric := ta_kemiripan_batas(); v_p numeric;
begin
  if new.jenis = 'ta' and coalesce(new.data ->> 'tahap_ta', '') = 'sidang_akhir'
     and old.status in ('draf', 'dikembalikan') and new.status in ('pembimbing', 'admin') then
    v_p := nullif(new.data ->> 'kemiripan_persen', '')::numeric;
    if v_p is null then raise exception 'Isi persen kemiripan laporan akhir (dari laporan cek kemiripan) dulu.'; end if;
    if v_p > v_batas then
      raise exception 'Kemiripan % %% di atas batas % %%. Perbaiki laporan akhir dan cek kemiripan ulang sebelum mendaftar sidang akhir.',
        v_p, v_batas; end if;
  end if;
  return new;
end;
$$;

CREATE FUNCTION public.ta_peringatan_atur(p_bimbingan integer, p_tahap integer) RETURNS text
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
begin
  if not boleh_pengajuan('ta') then raise exception 'Ambang peringatan diatur koordinator TA atau admin.'; end if;
  if p_bimbingan is null or p_bimbingan not between 14 and 365 then raise exception 'Hari tanpa bimbingan: 14 sampai 365.'; end if;
  if p_tahap is null or p_tahap not between 30 and 730 then raise exception 'Hari di satu tahap: 30 sampai 730.'; end if;
  update pengaturan set nilai = p_bimbingan where kunci = 'ta_peringatan_bimbingan_hari';
  update pengaturan set nilai = p_tahap where kunci = 'ta_peringatan_tahap_hari';
  return 'ok';
end;
$$;

CREATE FUNCTION public.ta_peringatan_dini() RETURNS TABLE(nim text, nama text, judul text, pembimbing text, tahap text, sinyal text[], hari_bimbingan integer, hari_tahap integer, batas_revisi date, ambang_bimbingan integer, ambang_tahap integer)
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  with atur as (
    select coalesce((select nilai::int from pengaturan where kunci = 'ta_peringatan_bimbingan_hari'), 60) as ab,
           coalesce((select nilai::int from pengaturan where kunci = 'ta_peringatan_tahap_hari'), 180) as at,
           (now() at time zone 'Asia/Jakarta')::date as hari_ini
  ), pen as (   -- penetapan pembimbing terakhir yang disahkan, per NIM
    select distinct on (upper(btrim(o.nim))) upper(btrim(o.nim)) as nim, o.nama, o.data ->> 'judul' as judul,
           (o.diperbarui at time zone 'Asia/Jakarta')::date as tgl,
           coalesce(nullif(o.data ->> 'ganti_pada', '')::date, '-infinity'::date) as ganti
      from pengajuan_mahasiswa o
     where o.jenis = 'ta' and o.data ->> 'tahap_ta' = 'penetapan_pembimbing' and o.status = 'disetujui'
     order by upper(btrim(o.nim)), o.diperbarui desc, o.id desc
  ), x as (
    select pen.*,
      (select max(j.tanggal) from jadwal_ta j where upper(btrim(coalesce(j.nim, ''))) = pen.nim and j.status = 'selesai'
          and j.hasil in ('lulus', 'lulus_revisi') and j.tanggal >= pen.ganti) as tgl_lulus,
      (select j.tahap from jadwal_ta j where upper(btrim(coalesce(j.nim, ''))) = pen.nim and j.status = 'selesai'
          and j.hasil in ('lulus', 'lulus_revisi') and j.tanggal >= pen.ganti order by j.tanggal desc, j.id desc limit 1) as tahap_lulus,
      (select max(b.tanggal) from ta_bimbingan b where upper(btrim(b.nim)) = pen.nim and b.status <> 'dikembalikan') as tgl_bimb,
      (select min(j.batas_revisi) from jadwal_ta j where upper(btrim(coalesce(j.nim, ''))) = pen.nim and j.hasil = 'lulus_revisi'
          and j.revisi_selesai is null and j.batas_revisi < (select hari_ini from atur) and j.tanggal >= pen.ganti) as revisi_lewat,
      exists (select 1 from jadwal_ta j where upper(btrim(coalesce(j.nim, ''))) = pen.nim and j.tahap = 'sidang_akhir'
          and j.status = 'selesai' and (j.hasil = 'lulus' or (j.hasil = 'lulus_revisi' and j.revisi_selesai is not null))) as tuntas,
      exists (select 1 from jadwal_ta j where upper(btrim(coalesce(j.nim, ''))) = pen.nim and j.status in ('terjadwal', 'ditunda'))
        or exists (select 1 from pengajuan_mahasiswa o where upper(btrim(o.nim)) = pen.nim and o.jenis = 'ta'
          and o.data ->> 'tahap_ta' in ('seminar_proposal', 'seminar_kemajuan', 'sidang_akhir') and o.status in ('pembimbing', 'admin')) as berjalan,
      (select string_agg(t.nama, ', ' order by t.ke) from ta_pembimbing_nim(pen.nim) t) as pb
    from pen
  ), y as (
    select x.*, atur.ab, atur.at,
      greatest(x.tgl, x.tgl_lulus) as tonggak,
      atur.hari_ini - greatest(x.tgl, x.tgl_lulus, x.tgl_bimb) as hb,
      atur.hari_ini - greatest(x.tgl, x.tgl_lulus) as ht
    from x, atur
    where not x.tuntas
      and (boleh_pengajuan('ta') or exists (select 1 from ta_pembimbing_nim(x.nim) t where t.id = me()))
  )
  select y.nim, y.nama, y.judul, y.pb,
         case y.tahap_lulus when 'seminar_proposal' then 'seminar_kemajuan' when 'seminar_kemajuan' then 'sidang_akhir'
           when 'sidang_akhir' then 'revisi' else 'seminar_proposal' end,
         array_remove(array[
           case when not y.berjalan and y.hb > y.ab then 'bimbingan_berhenti' end,
           case when not y.berjalan and y.ht > y.at then 'tahap_lama' end,
           case when y.revisi_lewat is not null then 'revisi_lewat' end], null),
         y.hb, y.ht, y.revisi_lewat, y.ab, y.at
    from y
   where (not y.berjalan and (y.hb > y.ab or y.ht > y.at)) or y.revisi_lewat is not null
   order by y.ht desc, y.nim
$$;

CREATE FUNCTION public.ta_revisi_selesai(p_id bigint, p_selesai boolean DEFAULT true) RETURNS date
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare j jadwal_ta; v_nidn text;
begin
  select * into j from jadwal_ta where id = p_id for update;
  if j.id is null then raise exception 'Jadwal tidak ditemukan.'; end if;
  select nidn into v_nidn from dosen where id = me();
  if not (boleh_tabel('jadwal_ta') or (v_nidn is not null and v_nidn = any(j.pembimbing))) then
    raise exception 'Hanya pembimbing mahasiswa ini, koordinator TA, atau admin.'; end if;
  if j.hasil is distinct from 'lulus_revisi' then raise exception 'Hasilnya bukan lulus dengan revisi.'; end if;
  update jadwal_ta set revisi_selesai = case when p_selesai then current_date else null end, diperbarui = now() where id = j.id;
  return case when p_selesai then current_date else null end;
end;
$$;

CREATE FUNCTION public.ta_rubrik_bersih(p_komponen jsonb, p_awalan text) RETURNS jsonb
    LANGUAGE plpgsql STABLE
    SET search_path TO 'public'
    AS $_$
declare k jsonb; v_kode text[] := '{}'; v_jumlah numeric := 0; v_bersih jsonb := '[]'; v_ur jsonb; i int; v_cpl jsonb; c text;
begin
  if jsonb_typeof(p_komponen) is distinct from 'array' or jsonb_array_length(p_komponen) not between 1 and 12 then
    raise exception '%Form penilaian berisi 1 sampai 12 komponen.', p_awalan; end if;
  for k in select x from jsonb_array_elements(p_komponen) x loop
    if coalesce(k ->> 'kode', '') !~ '^[a-z0-9_]{1,20}$' then
      raise exception '%Kode komponen hanya huruf kecil, angka, dan garis bawah (paling banyak 20).', p_awalan; end if;
    if (k ->> 'kode') = any(v_kode) then raise exception '%Kode komponen % dipakai dua kali.', p_awalan, k ->> 'kode'; end if;
    if length(btrim(coalesce(k ->> 'label', ''))) not between 3 and 200 then
      raise exception '%Nama komponen % harus 3–200 huruf.', p_awalan, k ->> 'kode'; end if;
    if jsonb_typeof(k -> 'bobot') is distinct from 'number' or (k ->> 'bobot')::numeric <= 0 or (k ->> 'bobot')::numeric > 100 then
      raise exception '%Bobot komponen "%" harus lebih dari 0 dan paling besar 100.', p_awalan, btrim(k ->> 'label'); end if;
    v_ur := coalesce(k -> 'uraian', '[]'::jsonb);
    if jsonb_typeof(v_ur) is distinct from 'array' or jsonb_array_length(v_ur) <> 4 then
      raise exception '%Uraian rubrik "%" harus 4 tingkat.', p_awalan, btrim(k ->> 'label'); end if;
    for i in 0..3 loop
      if jsonb_typeof(v_ur -> i) is distinct from 'string' or length(v_ur ->> i) > 600 then
        raise exception '%Uraian rubrik "%" tingkat % berupa teks, paling banyak 600 huruf.', p_awalan, btrim(k ->> 'label'), i + 1; end if;
    end loop;
    v_cpl := null;
    if k ? 'cpl' and jsonb_typeof(k -> 'cpl') <> 'null' then
      if jsonb_typeof(k -> 'cpl') <> 'array' or jsonb_array_length(k -> 'cpl') > 12 then
        raise exception '%Tanda CPL komponen "%" harus daftar kode CPL (paling banyak 12).', p_awalan, btrim(k ->> 'label'); end if;
      for c in select jsonb_array_elements_text(k -> 'cpl') loop
        if c !~ '^[A-Za-z0-9.-]{1,10}$' or not exists (select 1 from ref_cpl r where r.kode = c) then
          raise exception '%CPL % pada komponen "%" tidak ada di daftar CPL (Data prodi › CPL).', p_awalan, c, btrim(k ->> 'label'); end if;
      end loop;
      select jsonb_agg(distinct x order by x) into v_cpl from jsonb_array_elements_text(k -> 'cpl') x;
    end if;
    v_kode := v_kode || (k ->> 'kode');
    v_jumlah := v_jumlah + (k ->> 'bobot')::numeric;
    v_bersih := v_bersih || jsonb_build_array(jsonb_build_object('kode', k ->> 'kode', 'label', btrim(k ->> 'label'),
      'bobot', (k ->> 'bobot')::numeric,
      'uraian', (select jsonb_agg(btrim(u.x) order by u.n) from jsonb_array_elements_text(v_ur) with ordinality u(x, n)))
      || case when coalesce(jsonb_array_length(v_cpl), 0) > 0 then jsonb_build_object('cpl', v_cpl) else '{}'::jsonb end);
  end loop;
  if v_jumlah <> 100 then raise exception '%Jumlah bobot komponen harus 100 (sekarang %).', p_awalan, v_jumlah; end if;
  return v_bersih;
end;
$_$;

CREATE TABLE public.jadwal_ta (
    id bigint NOT NULL,
    tahap text NOT NULL,
    nama_mahasiswa text NOT NULL,
    nim text,
    judul text NOT NULL,
    pembimbing text[] DEFAULT '{}'::text[] NOT NULL,
    penguji text[] DEFAULT '{}'::text[] NOT NULL,
    penguji_luar text,
    tanggal date NOT NULL,
    jam text,
    ruang text,
    tautan_daring text,
    status text DEFAULT 'terjadwal'::text NOT NULL,
    hasil text,
    tampil_nama boolean DEFAULT false NOT NULL,
    sembunyikan_publik boolean DEFAULT false NOT NULL,
    diperbarui timestamp with time zone DEFAULT now() NOT NULL,
    oleh text,
    pengajuan_id bigint,
    batas_revisi date,
    catatan_revisi text,
    revisi_selesai date,
    bidang text,
    rubrik_id bigint,
    nilai_akhir numeric(5,2),
    ba_ditetapkan timestamp with time zone,
    ba_oleh text,
    ba_dibuka text,
    siup_diunggah timestamp with time zone,
    siup_oleh text,
    riwayat boolean DEFAULT false NOT NULL,
    pembimbing_luar text,
    CONSTRAINT jadwal_ta_ba_cek CHECK ((((nilai_akhir IS NULL) OR ((nilai_akhir >= (0)::numeric) AND (nilai_akhir <= (100)::numeric))) AND ((ba_dibuka IS NULL) OR (length(ba_dibuka) <= 700)))),
    CONSTRAINT jadwal_ta_bidang_cek CHECK (((bidang IS NULL) OR (bidang ~ '^[A-Z0-9]{2,12}$'::text))),
    CONSTRAINT jadwal_ta_hasil_check CHECK (((hasil IS NULL) OR (hasil = ANY (ARRAY['lulus'::text, 'lulus_revisi'::text, 'mengulang'::text])))),
    CONSTRAINT jadwal_ta_jam_check CHECK (((jam IS NULL) OR (length(jam) <= 40))),
    CONSTRAINT jadwal_ta_judul_check CHECK (((length(btrim(judul)) >= 3) AND (length(btrim(judul)) <= 400))),
    CONSTRAINT jadwal_ta_nama_mahasiswa_check CHECK (((length(btrim(nama_mahasiswa)) >= 2) AND (length(btrim(nama_mahasiswa)) <= 200))),
    CONSTRAINT jadwal_ta_nim_check CHECK (((nim IS NULL) OR (length(nim) <= 100))),
    CONSTRAINT jadwal_ta_pembimbing_luar_cek CHECK (((pembimbing_luar IS NULL) OR (length(pembimbing_luar) <= 300))),
    CONSTRAINT jadwal_ta_penguji_luar_check CHECK (((penguji_luar IS NULL) OR (length(penguji_luar) <= 300))),
    CONSTRAINT jadwal_ta_revisi_check CHECK (((catatan_revisi IS NULL) OR (length(catatan_revisi) <= 2000))),
    CONSTRAINT jadwal_ta_ruang_check CHECK (((ruang IS NULL) OR (length(ruang) <= 120))),
    CONSTRAINT jadwal_ta_status_check CHECK ((status = ANY (ARRAY['terjadwal'::text, 'selesai'::text, 'ditunda'::text, 'batal'::text]))),
    CONSTRAINT jadwal_ta_tahap_check CHECK ((tahap = ANY (ARRAY['seminar_proposal'::text, 'seminar_kemajuan'::text, 'sidang_akhir'::text]))),
    CONSTRAINT jadwal_ta_tautan_daring_check CHECK (((tautan_daring IS NULL) OR (tautan_daring ~* '^https://\S+$'::text)))
);

CREATE TABLE public.ta_rubrik (
    id bigint NOT NULL,
    tahap text NOT NULL,
    versi integer NOT NULL,
    komponen jsonb NOT NULL,
    bobot_penguji numeric(5,2) DEFAULT 40 NOT NULL,
    batas_lulus numeric(5,2) DEFAULT 55 NOT NULL,
    tingkat numeric(5,2)[] DEFAULT '{85,70,55,0}'::numeric[] NOT NULL,
    catatan text,
    oleh text,
    dibuat timestamp with time zone DEFAULT now() NOT NULL,
    bobot_bimbingan numeric(5,2) DEFAULT 0 NOT NULL,
    komponen_bimbingan jsonb DEFAULT '[]'::jsonb NOT NULL,
    CONSTRAINT ta_rubrik_batas_lulus_check CHECK (((batas_lulus >= (1)::numeric) AND (batas_lulus <= (100)::numeric))),
    CONSTRAINT ta_rubrik_bimbingan_cek CHECK (((bobot_bimbingan >= (0)::numeric) AND (bobot_bimbingan <= (100)::numeric))),
    CONSTRAINT ta_rubrik_bobot_penguji_check CHECK (((bobot_penguji >= (0)::numeric) AND (bobot_penguji <= (100)::numeric))),
    CONSTRAINT ta_rubrik_catatan_check CHECK (((catatan IS NULL) OR (length(catatan) <= 1000))),
    CONSTRAINT ta_rubrik_jumlah_cek CHECK (((bobot_penguji + bobot_bimbingan) <= (100)::numeric)),
    CONSTRAINT ta_rubrik_komponen_bimbingan_cek CHECK ((jsonb_typeof(komponen_bimbingan) = 'array'::text)),
    CONSTRAINT ta_rubrik_komponen_check CHECK ((jsonb_typeof(komponen) = 'array'::text)),
    CONSTRAINT ta_rubrik_tahap_check CHECK ((tahap = ANY (ARRAY['seminar_proposal'::text, 'seminar_kemajuan'::text, 'sidang_akhir'::text]))),
    CONSTRAINT ta_rubrik_versi_check CHECK ((versi >= 1))
);

CREATE FUNCTION public.ta_rubrik_jadwal(j public.jadwal_ta) RETURNS public.ta_rubrik
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  select r.* from ta_rubrik r
   where (j.rubrik_id is not null and r.id = j.rubrik_id) or (j.rubrik_id is null and r.tahap = j.tahap)
   order by r.versi desc limit 1
$$;

CREATE FUNCTION public.ta_rubrik_simpan(p_tahap text, p_komponen jsonb, p_bobot_penguji numeric, p_batas_lulus numeric, p_tingkat numeric[] DEFAULT '{85,70,55,0}'::numeric[], p_catatan text DEFAULT NULL::text, p_bobot_bimbingan numeric DEFAULT 0, p_komponen_bimbingan jsonb DEFAULT '[]'::jsonb) RETURNS integer
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare v_versi int; v_oleh text; v_komp jsonb; v_bimb jsonb := '[]';
begin
  if not boleh_tabel('jadwal_ta') then raise exception 'Form penilaian TA diubah koordinator TA atau admin.'; end if;
  if p_tahap is null or p_tahap not in ('seminar_proposal', 'seminar_kemajuan', 'sidang_akhir') then
    raise exception 'Pilih tahap: seminar proposal, seminar kemajuan, atau sidang akhir.'; end if;
  v_komp := ta_rubrik_bersih(p_komponen, '');
  if p_bobot_penguji is null or p_bobot_penguji not between 0 and 100 then raise exception 'Bobot penguji 0–100 %%.'; end if;
  if p_bobot_bimbingan is null or p_bobot_bimbingan not between 0 and 100 then raise exception 'Bobot proses bimbingan 0–100 %%.'; end if;
  if p_bobot_penguji + p_bobot_bimbingan > 100 then
    raise exception 'Bobot penguji + proses bimbingan paling besar 100 %% (sisanya bobot pembimbing saat seminar/sidang).'; end if;
  if p_bobot_bimbingan > 0 or jsonb_array_length(coalesce(p_komponen_bimbingan, '[]')) > 0 then
    v_bimb := ta_rubrik_bersih(coalesce(p_komponen_bimbingan, '[]'), 'Proses bimbingan: '); end if;
  if p_batas_lulus is null or p_batas_lulus not between 1 and 100 then raise exception 'Batas lulus 1–100.'; end if;
  if p_tingkat is null or array_length(p_tingkat, 1) is distinct from 4 or p_tingkat[4] <> 0 or p_tingkat[1] > 100
     or not (p_tingkat[1] > p_tingkat[2] and p_tingkat[2] > p_tingkat[3] and p_tingkat[3] > 0) then
    raise exception 'Batas bawah 4 tingkat rubrik harus menurun dan tingkat terendah 0 (mis. 85, 70, 55, 0).'; end if;
  if length(coalesce(p_catatan, '')) > 1000 then raise exception 'Catatan perubahan paling banyak 1000 huruf.'; end if;
  select nama into v_oleh from dosen where id = me();
  select coalesce(max(versi), 0) + 1 into v_versi from ta_rubrik where tahap = p_tahap;
  insert into ta_rubrik (tahap, versi, komponen, komponen_bimbingan, bobot_penguji, bobot_bimbingan, batas_lulus, tingkat, catatan, oleh)
  values (p_tahap, v_versi, v_komp, v_bimb, p_bobot_penguji, p_bobot_bimbingan, p_batas_lulus, p_tingkat,
          nullif(btrim(coalesce(p_catatan, '')), ''), v_oleh);
  return v_versi;
end;
$$;

CREATE FUNCTION public.ta_siup_tandai(p_ids bigint[], p_sudah boolean) RETURNS integer
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare v_oleh text; v_nidn text; v_belum text; v_bukan text; v_n int;
begin
  if p_sudah is null then raise exception 'Pilih tandai atau batalkan tanda.'; end if;
  if coalesce(array_length(p_ids, 1), 0) = 0 then raise exception 'Pilih seminar/sidang dulu.'; end if;
  select nama, nidn into v_oleh, v_nidn from dosen where id = me();
  if not boleh_tabel('jadwal_ta') then
    select string_agg(j.nama_mahasiswa, ', ' order by j.tanggal) into v_bukan
      from jadwal_ta j where j.id = any(p_ids) and not (v_nidn is not null and v_nidn = any(j.pembimbing));
    if v_bukan is not null then
      raise exception 'Tanda unggah SIUP diisi pembimbingnya, koordinator TA, atau admin (%).', v_bukan; end if;
  end if;
  select string_agg(j.nama_mahasiswa, ', ' order by j.tanggal) into v_belum
    from jadwal_ta j where j.id = any(p_ids) and j.ba_ditetapkan is null;
  if v_belum is not null then raise exception 'Berita acara belum ditetapkan: %.', v_belum; end if;
  update jadwal_ta set siup_diunggah = case when p_sudah then now() end, siup_oleh = case when p_sudah then v_oleh end
   where id = any(p_ids);
  get diagnostics v_n = row_count;
  return v_n;
end;
$$;

CREATE FUNCTION public.ta_syarat_bimbingan_hitung(p_nim text, p_tahap text) RETURNS jsonb
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare v_min int; v_sejak date; v_n int; v_sebelum text; v_ganti date := ta_ganti_terakhir(p_nim);
begin
  select minimal into v_min from ta_syarat_bimbingan where tahap = p_tahap;
  v_min := coalesce(v_min, 0);
  v_sebelum := case p_tahap when 'seminar_kemajuan' then 'seminar_proposal' when 'sidang_akhir' then 'seminar_kemajuan' end;
  if v_sebelum is not null then
    select max(t.tanggal) into v_sejak from jadwal_ta t
     where upper(btrim(coalesce(t.nim, ''))) = upper(btrim(p_nim)) and t.tahap = v_sebelum
       and t.status = 'selesai' and t.hasil in ('lulus', 'lulus_revisi') and (v_ganti is null or t.tanggal >= v_ganti);
  end if;
  select count(*) into v_n from ta_bimbingan b
   where upper(btrim(b.nim)) = upper(btrim(p_nim)) and ta_bimbingan_sah(b.status, b.diajukan) and (v_sejak is null or b.tanggal > v_sejak)
     and (v_ganti is null or b.tanggal >= v_ganti);
  return jsonb_build_object('tahap', p_tahap, 'minimal', v_min, 'terhitung', v_n, 'sejak', v_sejak, 'cukup', v_n >= v_min,
                            'ganti_pada', v_ganti);
end;
$$;

CREATE FUNCTION public.ta_syarat_mk_pilihan() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare v_galat text;
begin
  if new.jenis <> 'ta' or coalesce(new.data ->> 'tahap_ta', '') <> 'penetapan_pembimbing' then return new; end if;
  -- Dikirim: draf/dikembalikan (atau baris baru) -> diperiksa.
  if new.status in ('pembimbing', 'admin') and (tg_op = 'INSERT' or old.status in ('draf', 'dikembalikan')) then
    if coalesce(new.data ->> 'kurikulum_ta', '') = '' then raise exception 'Pilih kurikulum Anda (K21 atau K26).'; end if;
    v_galat := ta_mk_pilihan_galat(new.data);
    if v_galat is not null then raise exception '%', v_galat; end if;
    new.data := new.data - 'mk_pilihan_cek';
  end if;
  -- Disetujui: K26 wajib sudah diverifikasi sesuai transkrip.
  if new.status = 'disetujui' and tg_op = 'UPDATE' and old.status <> 'disetujui' and new.data ->> 'kurikulum_ta' = 'K26'
     and coalesce((new.data -> 'mk_pilihan_cek' ->> 'sesuai')::boolean, false) is not true then
    raise exception 'Verifikasi dulu 2 MK pilihan terhadap transkrip, KRS, atau rencana studi (tombol Sesuai).';
  end if;
  return new;
end;
$$;

CREATE FUNCTION public.ta_syarat_urutan(p_nim text, p_tahap text) RETURNS text
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare v_sebelum text; v_nama text; j jadwal_ta; v_nim text := upper(btrim(coalesce(p_nim, ''))); v_ganti date := ta_ganti_terakhir(p_nim);
begin
  v_sebelum := case p_tahap when 'seminar_kemajuan' then 'seminar_proposal' when 'sidang_akhir' then 'seminar_kemajuan' end;
  if v_sebelum is null then return null; end if;                                  -- proposal / penetapan pembimbing
  if exists (select 1 from ta_kecuali_urutan k where upper(btrim(k.nim)) = v_nim and k.tahap = p_tahap) then return null; end if;
  if exists (select 1 from jadwal_ta t where upper(btrim(coalesce(t.nim, ''))) = v_nim and t.tahap = v_sebelum
               and t.status = 'selesai' and (v_ganti is null or t.tanggal >= v_ganti)
               and (t.hasil = 'lulus' or (t.hasil = 'lulus_revisi' and t.revisi_selesai is not null))) then
    return null; end if;

  v_nama := case v_sebelum when 'seminar_proposal' then 'seminar proposal' else 'seminar kemajuan' end;
  -- Catatan terakhir tahap sebelumnya (yang batal diabaikan) menentukan pesan.
  select * into j from jadwal_ta t where upper(btrim(coalesce(t.nim, ''))) = v_nim and t.tahap = v_sebelum and t.status <> 'batal'
     and (v_ganti is null or t.tanggal >= v_ganti)
   order by t.tanggal desc, t.id desc limit 1;
  return (case p_tahap when 'seminar_kemajuan' then 'Seminar kemajuan' else 'Sidang akhir' end)
    || ' baru bisa didaftarkan setelah ' || v_nama || ' lulus dan revisinya dinyatakan selesai. '
    || case
         when j.id is null and v_ganti is not null then 'Pembimbing 1 atau judul TA Anda diganti pada ' || to_char(v_ganti, 'DD-MM-YYYY')
                              || ', jadi seminar proposal diulang' || case when v_sebelum = 'seminar_kemajuan' then ' lalu seminar kemajuan' else '' end
                              || ' (tidak perlu mengambil Metodologi Penelitian lagi).'
         when j.id is null then 'Belum ada catatan ' || v_nama || ' untuk NIM ini. Bila Anda sudah melaluinya sebelum pendaftaran'
                              || ' lewat situs, minta koordinator TA mencatatnya.'
         when j.status in ('terjadwal', 'ditunda') then initcap(v_nama) || ' Anda belum selesai (jadwal '
                              || to_char(j.tanggal, 'DD-MM-YYYY') || ', ' || j.status || ').'
         when j.hasil is null then 'Hasil ' || v_nama || ' Anda belum dicatat; hubungi koordinator TA.'
         when j.hasil = 'mengulang' then 'Hasil ' || v_nama || ' Anda: mengulang. Daftarkan ' || v_nama || ' lagi.'
         else 'Revisi ' || v_nama || ' Anda belum dinyatakan selesai oleh pembimbing'
              || coalesce(' (tenggat ' || to_char(j.batas_revisi, 'DD-MM-YYYY') || ')', '') || '.'
       end;
end;
$$;

CREATE FUNCTION public.ta_tetapkan_pembimbing(p_id bigint, p_dosen uuid, p_dosen2 uuid DEFAULT NULL::uuid, p_alasan text DEFAULT NULL::text, p_hapus_lain boolean DEFAULT false) RETURNS text
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare p pengajuan_mahasiswa; v_lama text; v_baru text; v_dua text; v_oleh text; v_alasan text := nullif(btrim(coalesce(p_alasan, '')), '');
        v_cocok boolean;
begin
  if not boleh_pengajuan('ta') then raise exception 'Pembimbing TA ditetapkan koordinator TA atau admin.'; end if;
  select * into p from pengajuan_mahasiswa where id = p_id for update;
  if p.id is null or p.jenis <> 'ta' or coalesce(p.data ->> 'tahap_ta', '') <> 'penetapan_pembimbing' then
    raise exception 'Pengajuan pembimbing TA tidak ditemukan.'; end if;
  if p.status not in ('pembimbing', 'admin') then raise exception 'Pembimbing hanya bisa ditetapkan pada pengajuan yang sedang diperiksa.'; end if;
  if not exists (select 1 from pembimbing_pilihan() x where x.id = p_dosen) then raise exception 'Pilih pembimbing 1 dari daftar.'; end if;
  if p_dosen2 is not null and not exists (select 1 from pembimbing_pilihan() x where x.id = p_dosen2) then
    raise exception 'Pilih pembimbing 2 dari daftar.'; end if;
  if p_dosen2 = p_dosen then raise exception 'Pembimbing 2 harus berbeda dari pembimbing 1.'; end if;
  v_cocok := ta_kk_cocok(p.data ->> 'kk_ta', (select d.kelompok_keahlian from dosen d where d.id = p_dosen));
  if not v_cocok and (v_alasan is null or length(v_alasan) < 5) then
    raise exception 'Pembimbing 1 di luar kelompok keahlian TA: tulis alasannya.'; end if;
  if p.pembimbing_id = p_dosen and (p.data ->> 'pembimbing_2') is not distinct from p_dosen2::text
     and (v_cocok or (p.data ->> 'alasan_luar_kk') is not distinct from v_alasan)
     and not (coalesce(p_hapus_lain, false) and p.data ? 'pembimbing_2_lain') then return 'tetap'; end if;   -- 219
  select nama into v_lama from dosen where id = p.pembimbing_id;
  select nama into v_baru from dosen where id = p_dosen;
  select nama into v_dua from dosen where id = p_dosen2;
  select nama into v_oleh from dosen where id = me();
  update pengajuan_mahasiswa set pembimbing_id = p_dosen, diperbarui = now(),
         data = ((case when p_dosen2 is null and not coalesce(p_hapus_lain, false) then data else data - 'pembimbing_2_lain' - 'pembimbing_2_instansi' - 'pembimbing_2_jabatan' end) - 'pembimbing_2' - 'alasan_luar_kk')   -- 217, 219
                || jsonb_strip_nulls(jsonb_build_object('pembimbing_2', p_dosen2::text,
                                                        'alasan_luar_kk', case when v_cocok then null else left(v_alasan, 600) end))
   where id = p.id;
  insert into pengajuan_riwayat (pengajuan_id, status, oleh, catatan, tahap)
  values (p.id, p.status, coalesce(v_oleh, 'prodi') || ' (koordinator TA/admin)',
          'Pembimbing 1 ditetapkan: ' || v_baru || case when v_lama is distinct from v_baru then coalesce(' (sebelumnya ' || v_lama || ')', '') else '' end
          || '; pembimbing 2: ' || coalesce(v_dua, case when not coalesce(p_hapus_lain, false) then (p.data ->> 'pembimbing_2_lain') || coalesce(', ' || (p.data ->> 'pembimbing_2_instansi'), '') || ' (di luar daftar)' end, 'tidak ada')
          || case when v_cocok then '' else '. Di luar kelompok keahlian TA: ' || left(v_alasan, 600) end, p.tahap);
  return 'diganti';
end;
$$;

CREATE FUNCTION public.ta_tetapkan_penguji(p_id bigint, p_penguji_1 text, p_penguji_2 text DEFAULT NULL::text, p_penguji_2_luar text DEFAULT NULL::text) RETURNS text[]
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare
  p pengajuan_mahasiswa; j jadwal_ta; v_pb text[]; v_uji text[]; v_nama text; v_teks text;
  v_p1 text := nullif(btrim(coalesce(p_penguji_1, '')), '');
  v_p2 text := nullif(btrim(coalesce(p_penguji_2, '')), '');
  v_luar text := nullif(btrim(regexp_replace(coalesce(p_penguji_2_luar, ''), '\s+', ' ', 'g')), '');
  x text;
begin
  if not koordinator_aktif('koordinator_ta') then
    raise exception 'Penguji ditetapkan Koordinator TA yang sedang menjabat.'; end if;
  select * into p from pengajuan_mahasiswa where id = p_id for update;
  if p.id is null or p.jenis <> 'ta' or coalesce(p.data ->> 'tahap_ta', '') not in ('seminar_proposal', 'seminar_kemajuan', 'sidang_akhir') then
    raise exception 'Pengajuan seminar/sidang TA tidak ditemukan.'; end if;
  select * into j from jadwal_ta where pengajuan_id = p.id;
  if not (p.status = 'admin' or (p.status = 'disetujui' and j.id is not null and j.status in ('terjadwal', 'ditunda'))) then
    raise exception 'Penguji ditetapkan setelah pembimbing menyatakan layak maju dan sebelum seminar/sidang selesai.'; end if;
  if v_p1 is null then raise exception 'Pilih penguji 1.'; end if;
  if v_p2 is null and v_luar is null then
    raise exception 'Pilih penguji 2 dari daftar DTPS, atau ketik nama penguji 2 dari luar prodi.'; end if;
  if v_p2 is not null and v_luar is not null then
    raise exception 'Penguji 2 cukup satu: pilih dari daftar DTPS atau ketik nama dari luar prodi, bukan keduanya.'; end if;
  if v_luar is not null and length(v_luar) not between 3 and 300 then
    raise exception 'Nama penguji 2 dari luar prodi 3 sampai 300 huruf.'; end if;
  if v_p1 = v_p2 then raise exception 'Penguji 1 dan penguji 2 harus berbeda.'; end if;
  v_pb := array_remove(array[(select nidn from dosen where id = p.pembimbing_id),
                             (select nidn from dosen where id::text = p.data ->> 'pembimbing_2')], null);
  foreach x in array array_remove(array[v_p1, v_p2], null) loop
    if not exists (select 1 from dosen d where d.nidn = x and d.aktif and d.dtps is true) then
      raise exception 'Penguji dari prodi harus dosen DTPS aktif (NIDN %).', x; end if;
    if x = any(v_pb) then raise exception 'Pembimbing tidak bisa menjadi penguji mahasiswanya sendiri.'; end if;
  end loop;
  v_uji := array_remove(array[v_p1, v_p2], null);
  select nama into v_nama from dosen where id = me();
  update pengajuan_mahasiswa set ta_penguji = v_uji, ta_penguji_luar = v_luar, ta_penguji_oleh = v_nama,
         ta_penguji_waktu = now(), diperbarui = now()
   where id = p.id;
  if j.id is not null then
    update jadwal_ta set penguji = v_uji, penguji_luar = v_luar, diperbarui = now(), oleh = (select email from dosen where id = me())
     where id = j.id;
  end if;
  v_teks := (select nama from dosen where nidn = v_p1)
    || case when p.data ->> 'tahap_ta' = 'sidang_akhir' then ' (penguji 1, ketua sidang)' else ' (penguji 1)' end
    || ', ' || coalesce((select nama from dosen where nidn = v_p2), v_luar) || ' (penguji 2)';
  insert into pengajuan_riwayat (pengajuan_id, status, oleh, catatan, tahap)
  values (p.id, p.status, coalesce(v_nama, 'Koordinator TA'),
          case when cardinality(p.ta_penguji) > 0 or p.ta_penguji_luar is not null then 'Penguji diubah: ' else 'Penguji ditetapkan: ' end
          || v_teks, 'pengajuan');
  return v_uji;
end;
$$;

CREATE FUNCTION public.ta_tolak_nilai_riwayat() RETURNS trigger
    LANGUAGE plpgsql
    SET search_path TO 'public'
    AS $$
begin
  if exists (select 1 from jadwal_ta j where j.id = new.jadwal_id and j.riwayat) then
    raise exception 'Sidang ini riwayat dari daftar yudisium; nilainya tidak diisi di situs.';
  end if;
  return new;
end;
$$;

CREATE FUNCTION public.ta_ubah_ajukan(p_token text, p_jenis text, p_alasan text, p_judul text DEFAULT NULL::text, p_baru1 uuid DEFAULT NULL::uuid, p_pb2 text DEFAULT NULL::text, p_baru2 uuid DEFAULT NULL::uuid) RETURNS bigint
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $_$
declare s pengajuan_mahasiswa; pen pengajuan_mahasiswa; v_id bigint; v_l1 uuid; v_l2 uuid; v_lain text; v_b2 uuid;
        v_alasan text := nullif(btrim(coalesce(p_alasan, '')), ''); v_judul text := nullif(btrim(regexp_replace(coalesce(p_judul, ''), '\s+', ' ', 'g')), '');
begin
  s := mhs_cari(p_token);
  if s.id is null then raise exception 'Tautan tidak berlaku. Minta tautan baru di halaman pengajuan.'; end if;
  pen := ta_ubah_penetapan(s.nim);
  if pen.id is null then raise exception 'Pembimbing TA Anda belum ditetapkan.'; end if;
  if exists (select 1 from ta_ubah where pengajuan_id = pen.id and status = 'menunggu') then
    raise exception 'Masih ada formulir perubahan yang menunggu persetujuan; tunggu atau batalkan dulu.'; end if;
  if (select count(*) from ta_ubah where pengajuan_id = pen.id and dibuat > now() - interval '24 hours') >= 3 then
    raise exception 'Sudah 3 formulir dalam 24 jam. Coba lagi besok.'; end if;
  if length(coalesce(v_alasan, '')) not between 5 and 600 then raise exception 'Tulis alasan (5–600 huruf).'; end if;
  v_l1 := pen.pembimbing_id;
  v_l2 := case when coalesce(pen.data ->> 'pembimbing_2', '') ~* '^[0-9a-f-]{36}$' then (pen.data ->> 'pembimbing_2')::uuid end;
  v_lain := nullif(btrim(coalesce(pen.data ->> 'pembimbing_2_lain', '')), '');

  if p_jenis = 'judul' then
    if length(coalesce(v_judul, '')) not between 3 and 300 then raise exception 'Tulis judul baru (3–300 huruf).'; end if;
    if lower(v_judul) = lower(btrim(coalesce(pen.data ->> 'judul', ''))) then raise exception 'Judul baru sama dengan judul sekarang.'; end if;
    insert into ta_ubah (pengajuan_id, nim, nama, jenis, alasan, judul_lama, judul_baru, lama1, lama2, lama2_lain)
    values (pen.id, btrim(pen.nim), btrim(pen.nama), 'judul', v_alasan, pen.data ->> 'judul', v_judul, v_l1, v_l2, v_lain)
    returning id into v_id;
    insert into ta_ubah_ttd (ubah_id, urut, peran, ke, dosen_id) values (v_id, 1, 'pembimbing', 1, v_l1);
    if v_l2 is not null then insert into ta_ubah_ttd (ubah_id, urut, peran, ke, dosen_id) values (v_id, 2, 'pembimbing', 2, v_l2); end if;
  elsif p_jenis = 'pembimbing' then
    if p_baru1 is null or not exists (select 1 from pembimbing_pilihan() x where x.id = p_baru1) then
      raise exception 'Pilih pembimbing 1 baru dari daftar.'; end if;
    if not ta_kk_cocok(pen.data ->> 'kk_ta', (select d.kelompok_keahlian from dosen d where d.id = p_baru1)) then
      raise exception 'Pembimbing 1 baru harus dari kelompok keahlian TA Anda atau yang berdekatan.'; end if;
    if coalesce(p_pb2, '') not in ('tetap', 'ganti', 'tanpa') then raise exception 'Pilih pembimbing 2: tetap, ganti, atau tanpa.'; end if;
    v_b2 := case p_pb2 when 'tetap' then v_l2 when 'ganti' then p_baru2 end;
    if p_pb2 = 'ganti' and (p_baru2 is null or not exists (select 1 from pembimbing_pilihan() x where x.id = p_baru2)) then
      raise exception 'Pilih pembimbing 2 baru dari daftar.'; end if;
    if v_b2 = p_baru1 then raise exception 'Pembimbing 2 harus berbeda dari pembimbing 1.'; end if;
    if p_baru1 = v_l1 and v_b2 is not distinct from v_l2 and not (p_pb2 = 'tanpa' and v_lain is not null) then
      raise exception 'Pembimbing tidak berubah.'; end if;
    insert into ta_ubah (pengajuan_id, nim, nama, jenis, alasan, judul_lama, lama1, lama2, lama2_lain, baru1, baru2, pb2)
    values (pen.id, btrim(pen.nim), btrim(pen.nama), 'pembimbing', v_alasan, pen.data ->> 'judul', v_l1, v_l2, v_lain, p_baru1, v_b2, p_pb2)
    returning id into v_id;
    if v_l1 is not null and v_l1 is distinct from p_baru1 and v_l1 is distinct from v_b2 then
      insert into ta_ubah_ttd (ubah_id, urut, peran, ke, dosen_id) values (v_id, 1, 'pembimbing_lama', 1, v_l1); end if;
    if v_l2 is not null and v_l2 is distinct from p_baru1 and v_l2 is distinct from v_b2 then
      insert into ta_ubah_ttd (ubah_id, urut, peran, ke, dosen_id) values (v_id, 2, 'pembimbing_lama', 2, v_l2); end if;
    if p_baru1 is distinct from v_l1 and p_baru1 is distinct from v_l2 then
      insert into ta_ubah_ttd (ubah_id, urut, peran, ke, dosen_id) values (v_id, 3, 'pembimbing_baru', 1, p_baru1); end if;
    if v_b2 is not null and v_b2 is distinct from v_l1 and v_b2 is distinct from v_l2 then
      insert into ta_ubah_ttd (ubah_id, urut, peran, ke, dosen_id) values (v_id, 4, 'pembimbing_baru', 2, v_b2); end if;
  else
    raise exception 'Jenis perubahan tidak dikenal.';
  end if;
  insert into ta_ubah_ttd (ubah_id, urut, peran) values (v_id, 9, 'koordinator');
  insert into pengajuan_riwayat (pengajuan_id, status, oleh, catatan, tahap)
  values (pen.id, pen.status, btrim(pen.nama) || ' (mahasiswa)',
          case when p_jenis = 'judul' then 'Mengajukan perubahan judul (formulir #' || v_id || '): ' || left(v_judul, 300)
               else 'Mengajukan penggantian pembimbing (formulir #' || v_id || ')' end || '. Alasan: ' || left(v_alasan, 300), pen.tahap);
  return v_id;
end;
$_$;

CREATE FUNCTION public.ta_ubah_batal(p_token text, p_id bigint) RETURNS text
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare s pengajuan_mahasiswa; u ta_ubah;
begin
  s := mhs_cari(p_token);
  if s.id is null then raise exception 'Tautan tidak berlaku.'; end if;
  select * into u from ta_ubah where id = p_id for update;
  if u.id is null or upper(btrim(u.nim)) <> upper(btrim(s.nim)) then raise exception 'Formulir tidak ditemukan.'; end if;
  if u.status <> 'menunggu' then raise exception 'Formulir ini sudah diputuskan.'; end if;
  update ta_ubah set status = 'dibatalkan', diputuskan = now() where id = u.id;
  perform ta_ubah_cabut_qr(u.id, 'Formulir dibatalkan mahasiswa');
  insert into pengajuan_riwayat (pengajuan_id, status, oleh, catatan, tahap)
  select p.id, p.status, btrim(u.nama) || ' (mahasiswa)', 'Membatalkan formulir perubahan #' || u.id || '.', p.tahap
    from pengajuan_mahasiswa p where p.id = u.pengajuan_id;
  return 'dibatalkan';
end;
$$;

CREATE FUNCTION public.ta_ubah_cabut_qr(p_id bigint, p_alasan text) RETURNS void
    LANGUAGE sql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  update ttd_qr set dicabut = now(), alasan_cabut = left(p_alasan, 200)
   where jenis = 'ta_ubah' and ref_id = p_id and dicabut is null
$$;

CREATE FUNCTION public.ta_ubah_daftar() RETURNS jsonb
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  select coalesce(jsonb_agg(ta_ubah_isi(u) order by (u.status = 'menunggu') desc, u.dibuat desc), '[]'::jsonb)
    from ta_ubah u
   where u.id in (select x.id from ta_ubah x
                   where me() is not null
                     and (koordinator_aktif('koordinator_ta') or is_admin()
                          or exists (select 1 from ta_ubah_ttd t where t.ubah_id = x.id and t.dosen_id = me()))
                     and (x.status = 'menunggu' or x.dibuat > now() - interval '365 days')
                   order by x.dibuat desc limit 300)
$$;

CREATE TABLE public.ta_ubah (
    id bigint NOT NULL,
    pengajuan_id bigint NOT NULL,
    nim text NOT NULL,
    nama text NOT NULL,
    jenis text NOT NULL,
    alasan text NOT NULL,
    judul_lama text,
    judul_baru text,
    lama1 uuid,
    lama2 uuid,
    lama2_lain text,
    baru1 uuid,
    baru2 uuid,
    pb2 text,
    status text DEFAULT 'menunggu'::text NOT NULL,
    catatan text,
    dibuat timestamp with time zone DEFAULT now() NOT NULL,
    diputuskan timestamp with time zone,
    CONSTRAINT ta_ubah_alasan_check CHECK (((char_length(alasan) >= 5) AND (char_length(alasan) <= 600))),
    CONSTRAINT ta_ubah_catatan_check CHECK ((char_length(catatan) <= 600)),
    CONSTRAINT ta_ubah_jenis_check CHECK ((jenis = ANY (ARRAY['pembimbing'::text, 'judul'::text]))),
    CONSTRAINT ta_ubah_judul_baru_check CHECK (((judul_baru IS NULL) OR ((char_length(judul_baru) >= 3) AND (char_length(judul_baru) <= 300)))),
    CONSTRAINT ta_ubah_pb2_check CHECK (((pb2 IS NULL) OR (pb2 = ANY (ARRAY['tetap'::text, 'ganti'::text, 'tanpa'::text])))),
    CONSTRAINT ta_ubah_status_check CHECK ((status = ANY (ARRAY['menunggu'::text, 'disahkan'::text, 'ditolak'::text, 'dibatalkan'::text])))
);

CREATE FUNCTION public.ta_ubah_isi(u public.ta_ubah) RETURNS jsonb
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  select jsonb_build_object(
    'id', u.id, 'pengajuan_id', u.pengajuan_id, 'nim', u.nim, 'nama', u.nama, 'jenis', u.jenis, 'alasan', u.alasan,
    'judul_lama', u.judul_lama, 'judul_baru', u.judul_baru, 'pb2', u.pb2, 'status', u.status, 'catatan', u.catatan,
    'dibuat', u.dibuat, 'diputuskan', u.diputuskan,
    'kk_ta', (select p.data ->> 'kk_ta' from pengajuan_mahasiswa p where p.id = u.pengajuan_id),
    'lama1', jsonb_build_object('id', u.lama1, 'nama', ta_ubah_nama(u.lama1)),
    'lama2', case when u.lama2 is not null then jsonb_build_object('id', u.lama2, 'nama', ta_ubah_nama(u.lama2))
                  when coalesce(u.lama2_lain, '') <> '' then jsonb_build_object('id', null, 'nama', u.lama2_lain) end,
    'baru1', case when u.baru1 is not null then jsonb_build_object('id', u.baru1, 'nama', ta_ubah_nama(u.baru1)) end,
    'baru2', case when u.baru2 is not null then jsonb_build_object('id', u.baru2, 'nama', ta_ubah_nama(u.baru2)) end,
    'lewat_7_hari', u.dibuat <= now() - interval '7 days',
    'ttd', coalesce((select jsonb_agg(jsonb_build_object('urut', t.urut, 'peran', t.peran, 'ke', t.ke, 'dosen_id', t.dosen_id,
        'nama', ta_ubah_nama(t.dosen_id), 'label', ta_ubah_label(t.peran, t.ke, u.jenis), 'keputusan', t.keputusan, 'skala', t.skala,
        'waktu', t.waktu, 'catatan', t.catatan, 'terlewati', t.terlewati,
        'kode', case when t.keputusan = 'setuju' then t.kode end) order by t.urut)
      from ta_ubah_ttd t where t.ubah_id = u.id), '[]'::jsonb))
$$;

CREATE FUNCTION public.ta_ubah_judul_qr(u public.ta_ubah) RETURNS text
    LANGUAGE sql STABLE
    SET search_path TO 'public'
    AS $$
  select left(case when u.jenis = 'judul' then 'Formulir perubahan judul TA: ' else 'Formulir penggantian pembimbing TA: ' end
              || u.nama || ' (' || u.nim || ')', 400)
$$;

CREATE FUNCTION public.ta_ubah_label(p_peran text, p_ke smallint, p_jenis text) RETURNS text
    LANGUAGE sql IMMUTABLE
    SET search_path TO 'public'
    AS $$
  select case p_peran when 'pembimbing_lama' then 'Pembimbing ' || p_ke || ' lama'
                      when 'pembimbing_baru' then 'Pembimbing ' || p_ke || ' baru'
                      when 'pembimbing' then 'Pembimbing ' || p_ke
                      else 'Koordinator Tugas Akhir (' || case when p_jenis = 'judul' then 'mengetahui' else 'mengesahkan' end || ')' end
$$;

CREATE FUNCTION public.ta_ubah_mhs(p_token text) RETURNS jsonb
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $_$
declare s pengajuan_mahasiswa; pen pengajuan_mahasiswa; v_p2 uuid;
begin
  s := mhs_cari(p_token);
  if s.id is null or s.jenis <> 'ta' then return null; end if;
  pen := ta_ubah_penetapan(s.nim);
  if pen.id is null then return null; end if;
  v_p2 := case when coalesce(pen.data ->> 'pembimbing_2', '') ~* '^[0-9a-f-]{36}$' then (pen.data ->> 'pembimbing_2')::uuid end;
  return jsonb_build_object(
    'penetapan', jsonb_build_object('id', pen.id, 'judul', pen.data ->> 'judul', 'kk_ta', pen.data ->> 'kk_ta',
      'p1', jsonb_build_object('id', pen.pembimbing_id, 'nama', ta_ubah_nama(pen.pembimbing_id)),
      'p2', case when v_p2 is not null then jsonb_build_object('id', v_p2, 'nama', ta_ubah_nama(v_p2))
                 when coalesce(pen.data ->> 'pembimbing_2_lain', '') <> '' then jsonb_build_object('id', null, 'nama', pen.data ->> 'pembimbing_2_lain') end),
    'ubah', coalesce((select jsonb_agg(ta_ubah_isi(u) order by u.dibuat desc) from ta_ubah u
                      where u.id in (select id from ta_ubah where pengajuan_id = pen.id order by dibuat desc limit 10)), '[]'::jsonb));
end;
$_$;

CREATE FUNCTION public.ta_ubah_nama(p_id uuid) RETURNS text
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  select coalesce(nullif(btrim(nama_gelar), ''), nama) from dosen where id = p_id
$$;

CREATE FUNCTION public.ta_ubah_pembimbing_luar(p_id bigint, p_nama text, p_jabatan text, p_instansi text) RETURNS text
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare
  p pengajuan_mahasiswa; v_oleh text; v_lama text; v_baru text;
  v_nama text := btrim(regexp_replace(coalesce(p_nama, ''), '\s+', ' ', 'g'));
  v_jab text := nullif(btrim(regexp_replace(coalesce(p_jabatan, ''), '\s+', ' ', 'g')), '');
  v_ins text := btrim(regexp_replace(coalesce(p_instansi, ''), '\s+', ' ', 'g'));
  v_luar jsonb;
begin
  if not boleh_pengajuan('ta') then raise exception 'Pembimbing 2 diperbaiki koordinator TA atau admin.'; end if;
  select * into p from pengajuan_mahasiswa where id = p_id for update;
  if p.id is null or p.jenis <> 'ta' or coalesce(p.data ->> 'tahap_ta', '') <> 'penetapan_pembimbing' then
    raise exception 'Pengajuan pembimbing TA tidak ditemukan.'; end if;
  if p.status in ('ditolak', 'dibatalkan') then raise exception 'Pengajuan ini sudah ditolak atau dibatalkan.'; end if;
  if coalesce(p.data ->> 'pembimbing_2', '') <> '' or coalesce(p.data ->> 'pembimbing_2_lain', '') = '' then
    raise exception 'Pembimbing 2 pengajuan ini bukan nama yang diketik mahasiswa.'; end if;
  if length(v_nama) < 3 or length(v_nama) > 120 then raise exception 'Nama pembimbing 2: 3 sampai 120 huruf.'; end if;
  if length(v_ins) < 2 or length(v_ins) > 120 then raise exception 'Instansi pembimbing 2: 2 sampai 120 huruf.'; end if;
  if length(coalesce(v_jab, '')) > 120 then raise exception 'Jabatan pembimbing 2: paling banyak 120 huruf.'; end if;
  v_lama := concat_ws(', ', p.data ->> 'pembimbing_2_lain', nullif(p.data ->> 'pembimbing_2_jabatan', ''), nullif(p.data ->> 'pembimbing_2_instansi', ''));
  v_baru := concat_ws(', ', v_nama, v_jab, v_ins);
  if v_lama = v_baru then return 'tetap'; end if;
  v_luar := jsonb_strip_nulls(jsonb_build_object('pembimbing_2_lain', v_nama, 'pembimbing_2_jabatan', v_jab, 'pembimbing_2_instansi', v_ins));
  update pengajuan_mahasiswa set diperbarui = now(),
         data = (data - 'pembimbing_2_lain' - 'pembimbing_2_jabatan' - 'pembimbing_2_instansi') || v_luar
   where id = p.id;
  -- Seminar/sidang berjalan yang memuat pembimbing 2 ketikan (disalin dari penetapan saat dikirim, 217/218).
  update pengajuan_mahasiswa set diperbarui = now(),
         data = (data - 'pembimbing_2_lain' - 'pembimbing_2_jabatan' - 'pembimbing_2_instansi') || v_luar
   where upper(btrim(nim)) = upper(btrim(p.nim)) and jenis = 'ta' and id <> p.id
     and coalesce(data ->> 'tahap_ta', '') <> 'penetapan_pembimbing' and coalesce(data ->> 'pembimbing_2_lain', '') <> ''
     and status in ('draf', 'pembimbing', 'admin', 'dikembalikan');
  select nama into v_oleh from dosen where id = me();
  insert into pengajuan_riwayat (pengajuan_id, status, oleh, catatan, tahap)
  values (p.id, p.status, coalesce(v_oleh, 'prodi') || ' (koordinator TA/admin)',
          'Pembimbing 2 (di luar daftar) diperbaiki: ' || v_lama || ' -> ' || v_baru, p.tahap);
  return 'diubah';
end;
$$;

CREATE FUNCTION public.ta_ubah_penetapan(p_nim text) RETURNS public.pengajuan_mahasiswa
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  select o.* from pengajuan_mahasiswa o
   where o.jenis = 'ta' and upper(btrim(o.nim)) = upper(btrim(p_nim)) and o.data ->> 'tahap_ta' = 'penetapan_pembimbing'
     and o.status = 'disetujui'
   order by o.diperbarui desc, o.id desc limit 1
$$;

CREATE FUNCTION public.ta_ubah_putus(p_id bigint, p_setuju boolean, p_skala text DEFAULT NULL::text, p_catatan text DEFAULT NULL::text) RETURNS text
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare u ta_ubah; t ta_ubah_ttd; v_kode uuid; v_nama text := ta_ubah_nama(me());
        v_cat text := nullif(btrim(coalesce(p_catatan, '')), '');
begin
  if me() is null then raise exception 'Masuk dulu.'; end if;
  select * into u from ta_ubah where id = p_id for update;
  if u.id is null then raise exception 'Formulir tidak ditemukan.'; end if;
  if u.status <> 'menunggu' then raise exception 'Formulir ini sudah diputuskan.'; end if;
  select * into t from ta_ubah_ttd where ubah_id = u.id and dosen_id = me() and peran <> 'koordinator'
     and keputusan is null and not terlewati order by urut limit 1 for update;
  if t.id is null then raise exception 'Tidak ada tanda tangan Anda yang menunggu pada formulir ini.'; end if;
  if not coalesce(p_setuju, false) then
    if length(coalesce(v_cat, '')) < 5 then raise exception 'Tulis alasan penolakan (paling sedikit 5 huruf).'; end if;
    update ta_ubah_ttd set keputusan = 'tolak', waktu = now(), catatan = left(v_cat, 600) where id = t.id;
    perform ta_ubah_tolak(u, v_cat, coalesce(v_nama, 'dosen') || ' (' || ta_ubah_label(t.peran, t.ke, u.jenis) || ')');
    return 'ditolak';
  end if;
  if u.jenis = 'judul' and coalesce(p_skala, '') not in ('kecil', 'besar') then
    raise exception 'Pilih perubahan kecil (seminar tidak diulang) atau besar (seminar proposal diulang).'; end if;
  insert into ttd_qr (jenis, ref_id, penanda_id, nama, peran, judul, ditandatangani)
  values ('ta_ubah', u.id, me(), coalesce(v_nama, 'Dosen'), ta_ubah_label(t.peran, t.ke, u.jenis), ta_ubah_judul_qr(u), now())
  returning kode into v_kode;
  update ta_ubah_ttd set keputusan = 'setuju', waktu = now(), kode = v_kode, catatan = left(v_cat, 600),
         skala = case when u.jenis = 'judul' then p_skala end where id = t.id;
  return 'disetujui';
end;
$$;

CREATE FUNCTION public.ta_ubah_sahkan(p_id bigint, p_setuju boolean, p_catatan text DEFAULT NULL::text) RETURNS text
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare u ta_ubah; pen pengajuan_mahasiswa; v_kode uuid; v_nama text := ta_ubah_nama(me()); v_besar boolean; v_hari date;
        v_cat text := nullif(btrim(coalesce(p_catatan, '')), '');
begin
  if not koordinator_aktif('koordinator_ta') then raise exception 'Formulir ini disahkan Koordinator TA.'; end if;
  select * into u from ta_ubah where id = p_id for update;
  if u.id is null then raise exception 'Formulir tidak ditemukan.'; end if;
  if u.status <> 'menunggu' then raise exception 'Formulir ini sudah diputuskan.'; end if;
  if not coalesce(p_setuju, false) then
    if length(coalesce(v_cat, '')) < 5 then raise exception 'Tulis alasan penolakan (paling sedikit 5 huruf).'; end if;
    update ta_ubah_ttd set dosen_id = me(), keputusan = 'tolak', waktu = now(), catatan = left(v_cat, 600)
     where ubah_id = u.id and peran = 'koordinator';
    perform ta_ubah_tolak(u, v_cat, coalesce(v_nama, 'Koordinator TA') || ' (Koordinator TA)');
    return 'ditolak';
  end if;
  if exists (select 1 from ta_ubah_ttd where ubah_id = u.id and peran in ('pembimbing_baru', 'pembimbing') and keputusan is distinct from 'setuju') then
    raise exception '%', case when u.jenis = 'judul' then 'Menunggu persetujuan semua pembimbing.' else 'Menunggu persetujuan pembimbing baru.' end; end if;
  if exists (select 1 from ta_ubah_ttd where ubah_id = u.id and peran = 'pembimbing_lama' and keputusan is null and not terlewati) then
    v_hari := (u.dibuat + interval '7 days')::date;
    if u.dibuat > now() - interval '7 days' then
      raise exception 'Pembimbing lama belum menanggapi. Koordinator TA boleh mengesahkan tanpa tanda tangannya mulai %.', to_char(v_hari, 'DD-MM-YYYY'); end if;
    update ta_ubah_ttd set terlewati = true, catatan = 'Tidak menanggapi 7 hari sejak diajukan'
     where ubah_id = u.id and peran = 'pembimbing_lama' and keputusan is null;
  end if;
  select * into pen from pengajuan_mahasiswa where id = u.pengajuan_id for update;
  if pen.id is null or pen.status <> 'disetujui' then raise exception 'Penetapan pembimbing TA mahasiswa ini tidak lagi berlaku.'; end if;
  if u.jenis = 'pembimbing' then
    perform ta_ganti_pembimbing(u.pengajuan_id, u.baru1, u.baru2, null,
      'Formulir penggantian pembimbing #' || u.id || ' (disetujui pembimbing, disahkan Koordinator TA). Alasan: ' || u.alasan,
      u.pb2 <> 'tetap');
  else
    v_besar := exists (select 1 from ta_ubah_ttd where ubah_id = u.id and skala = 'besar');
    update pengajuan_mahasiswa set diperbarui = now(),
           data = data || jsonb_build_object('judul', u.judul_baru, 'judul_awal', coalesce(nullif(data ->> 'judul_awal', ''), data ->> 'judul'))
                       || case when v_besar then jsonb_build_object('ganti_pada', to_char(now() at time zone 'Asia/Jakarta', 'YYYY-MM-DD')) else '{}'::jsonb end
     where id = pen.id;
    update pengajuan_mahasiswa set diperbarui = now(), data = data || jsonb_build_object('judul', u.judul_baru)
     where upper(btrim(nim)) = upper(btrim(pen.nim)) and jenis = 'ta' and id <> pen.id
       and coalesce(data ->> 'tahap_ta', '') <> 'penetapan_pembimbing' and status in ('draf', 'pembimbing', 'admin', 'dikembalikan');
    insert into pengajuan_riwayat (pengajuan_id, status, oleh, catatan, tahap)
    values (pen.id, pen.status, coalesce(v_nama, 'Koordinator TA') || ' (Koordinator TA)',
            'Judul diubah (formulir #' || u.id || ', perubahan ' || case when v_besar then 'besar: seminar proposal diulang' else 'kecil' end
            || '): ' || left(coalesce(u.judul_lama, '-'), 300) || ' -> ' || left(u.judul_baru, 300), pen.tahap);
  end if;
  insert into ttd_qr (jenis, ref_id, penanda_id, nama, peran, judul, ditandatangani)
  values ('ta_ubah', u.id, me(), coalesce(v_nama, 'Koordinator TA'), ta_ubah_label('koordinator', null, u.jenis), ta_ubah_judul_qr(u), now())
  returning kode into v_kode;
  update ta_ubah_ttd set dosen_id = me(), keputusan = 'setuju', waktu = now(), kode = v_kode, catatan = left(v_cat, 600)
   where ubah_id = u.id and peran = 'koordinator';
  update ta_ubah set status = 'disahkan', diputuskan = now(), catatan = left(v_cat, 600) where id = u.id;
  return 'disahkan';
end;
$$;

CREATE FUNCTION public.ta_ubah_tolak(u public.ta_ubah, p_catatan text, p_oleh text) RETURNS void
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
begin
  update ta_ubah set status = 'ditolak', diputuskan = now(), catatan = left(p_catatan, 600) where id = u.id;
  perform ta_ubah_cabut_qr(u.id, 'Formulir ditolak');
  insert into pengajuan_riwayat (pengajuan_id, status, oleh, catatan, tahap)
  select p.id, p.status, p_oleh, 'Formulir perubahan #' || u.id || ' ditolak: ' || left(p_catatan, 300), p.tahap
    from pengajuan_mahasiswa p where p.id = u.pengajuan_id;
end;
$$;

CREATE FUNCTION public.ta_ubah_tugas() RETURNS jsonb
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  select coalesce(jsonb_agg(x order by x ->> 'dibuat'), '[]'::jsonb) from (
    select jsonb_build_object('id', u.id, 'jenis', u.jenis, 'nama', u.nama, 'nim', u.nim, 'tugas', 'setujui', 'dibuat', u.dibuat) x
      from ta_ubah u join ta_ubah_ttd t on t.ubah_id = u.id
     where u.status = 'menunggu' and t.dosen_id = me() and t.peran <> 'koordinator' and t.keputusan is null and not t.terlewati
    union all
    select jsonb_build_object('id', u.id, 'jenis', u.jenis, 'nama', u.nama, 'nim', u.nim, 'tugas', 'sahkan', 'dibuat', u.dibuat)
      from ta_ubah u
     where u.status = 'menunggu' and koordinator_aktif('koordinator_ta')
       and not exists (select 1 from ta_ubah_ttd t where t.ubah_id = u.id and t.peran in ('pembimbing_baru', 'pembimbing')
                         and t.keputusan is distinct from 'setuju')
       and (u.dibuat <= now() - interval '7 days' or not exists (select 1 from ta_ubah_ttd t where t.ubah_id = u.id
             and t.peran = 'pembimbing_lama' and t.keputusan is null and not t.terlewati))) s
$$;

CREATE FUNCTION public.ta_verifikasi_mk_pilihan(p_id bigint, p_sesuai boolean, p_catatan text DEFAULT NULL::text) RETURNS text
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare p pengajuan_mahasiswa; v_cat text := nullif(btrim(coalesce(p_catatan, '')), ''); v_oleh text;
begin
  if not boleh_pengajuan('ta') then raise exception 'Verifikasi dilakukan koordinator TA atau admin.'; end if;
  select * into p from pengajuan_mahasiswa where id = p_id for update;
  if p.id is null or p.jenis <> 'ta' or coalesce(p.data ->> 'tahap_ta', '') <> 'penetapan_pembimbing' then
    raise exception 'Pengajuan pembimbing TA tidak ditemukan.'; end if;
  if coalesce(p.data ->> 'kurikulum_ta', '') <> 'K26' then raise exception 'Syarat 2 MK pilihan hanya untuk mahasiswa K26.'; end if;
  if p.status not in ('pembimbing', 'admin') then raise exception 'Verifikasi hanya untuk pengajuan yang sedang diperiksa.'; end if;
  if p_sesuai is null then raise exception 'Pilih sesuai atau tidak sesuai.'; end if;
  if not p_sesuai and (v_cat is null or length(v_cat) < 5) then raise exception 'Tulis catatan bila tidak sesuai transkrip, KRS, atau rencana studi.'; end if;
  select nama into v_oleh from dosen where id = me();
  update pengajuan_mahasiswa set diperbarui = now(),
         data = data || jsonb_build_object('mk_pilihan_cek', jsonb_strip_nulls(jsonb_build_object('sesuai', p_sesuai,
                  'oleh', coalesce(v_oleh, 'prodi'), 'waktu', now(), 'catatan', left(v_cat, 600))))
   where id = p.id;
  insert into pengajuan_riwayat (pengajuan_id, status, oleh, catatan, tahap)
  values (p.id, p.status, coalesce(v_oleh, 'prodi') || ' (koordinator TA/admin)',
          '2 MK pilihan ' || case when p_sesuai then 'sesuai' else 'TIDAK sesuai' end || ' transkrip/KRS/rencana studi'
          || coalesce(': ' || left(v_cat, 600), ''), p.tahap);
  return case when p_sesuai then 'sesuai' else 'tidak_sesuai' end;
end;
$$;

CREATE FUNCTION public.tanya_jawab_publik() RETURNS TABLE(id bigint, topik text, pertanyaan text, jawaban text, urutan integer, diperbarui timestamp with time zone)
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  select t.id, t.topik, t.pertanyaan, t.jawaban, t.urutan, t.diperbarui
    from public.tanya_jawab t
   where t.tampil
   order by t.topik nulls last, t.urutan, t.id
   limit 500;
$$;

CREATE FUNCTION public.term_urut(p_ta text, p_semester text) RETURNS integer
    LANGUAGE sql IMMUTABLE
    AS $$
  select substr(p_ta, 1, 4)::int * 10 + case p_semester when 'Genap' then 2 else 1 end
$$;

CREATE FUNCTION public.tim_hibah(a uuid) RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  select exists (select 1 from public.hibah_tim t where t.ajuan_id = a and t.dosen_id = public.me())
      or exists (select 1 from public.hibah_ajuan h where h.id = a and h.dibuat_oleh = public.me())
$$;

CREATE FUNCTION public.tinjauan_ajukan(p_id bigint) RETURNS text
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare t mk_rps_tinjauan;
begin
  select * into t from mk_rps_tinjauan where id = p_id for update;
  if t.id is null then raise exception 'Tinjauan tidak ditemukan; simpan dulu.'; end if;
  if not tinjauan_boleh(t.kurikulum, t.kode_mk, t.tahun_akademik, t.semester) then
    raise exception 'Tinjauan diajukan koordinator MK (atau MK padanannya) atau pengampu kelas MK ini pada semester itu.'; end if;
  if t.status not in ('draf', 'dikembalikan') then raise exception 'Tinjauan sudah diajukan atau disetujui.'; end if;
  if exists (select 1 from unnest(array['analisis_cpl', 'materi_metode', 'penilaian', 'pembaruan']) k where coalesce(btrim(t.data ->> k), '') = '') then
    raise exception 'Isi keempat bagian tinjauan: analisis CPL, materi dan metode, metode penilaian, pembaruan materi.'; end if;
  if t.keputusan is null then raise exception 'Pilih keputusan: RPS tetap, direvisi, atau MK tidak berlanjut.'; end if;
  if t.keputusan = 'revisi' and coalesce(btrim(t.data ->> 'rencana'), '') = '' then raise exception 'Tulis rencana perubahan RPS (tindak lanjut).'; end if;
  if t.keputusan = 'revisi' and not exists (select 1 from tinjauan_sasaran(t.kurikulum, t.kode_mk)) then
    raise exception 'MK ini belum punya RPS sasaran (padanan kurikulum baru); minta admin melengkapi padanan.'; end if;
  if t.keputusan = 'tidak_berlanjut' and not exists (select 1 from ref_mk_padanan p
       where p.kurikulum_lama = t.kurikulum and p.kode_lama = t.kode_mk and p.tidak_berlanjut) then
    raise exception 'Keputusan "MK tidak berlanjut" hanya untuk MK yang di daftar padanan ditandai tidak berlanjut.'; end if;
  perform set_config('tinjauan.fungsi', '1', true);
  update mk_rps_tinjauan set status = 'diajukan', diperbarui = now() where id = p_id;
  insert into mk_rps_tinjauan_log (tinjauan_id, aksi, oleh_id, oleh_nama) values (p_id, 'ajukan', me(), (select coalesce(nama_gelar, nama) from dosen where id = me()));
  return 'diajukan';
end $$;

CREATE FUNCTION public.tinjauan_boleh(p_kurikulum text, p_kode text, p_ta text, p_semester text) RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  select public.me() is not null and (
    exists (select 1 from public.ref_mata_kuliah m join public.dosen d on d.id = public.me()
             where m.kurikulum = p_kurikulum and m.kode = p_kode and d.nidn = any(m.pengampu))
    or exists (select 1 from public.ref_mk_padanan p
                 join public.ref_mata_kuliah m on m.kurikulum = p.kurikulum_baru and m.kode = p.kode_baru
                 join public.dosen d on d.id = public.me()
                where p.kurikulum_lama = p_kurikulum and p.kode_lama = p_kode and d.nidn = any(m.pengampu))
    or exists (select 1 from public.cpl_kelas k
                where upper(k.kode_mk) = upper(p_kode) and k.tahun_akademik = p_ta and k.semester = p_semester
                  and lower(k.dosen_email) = lower(auth.jwt() ->> 'email'))
    or public.mengajar_kelas(p_ta, p_semester, p_kode, null))
$$;

CREATE FUNCTION public.tinjauan_nilai_ada(p_kurikulum text, p_kode text, p_ta text, p_semester text) RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  select exists (
    select 1 from jsonb_array_elements(coalesce((select r.data -> 'berkas' from public.cpl_ringkasan r order by r.diunggah desc, r.id desc limit 1), '[]'::jsonb)) b
     where upper(b ->> 'course_code') = upper(p_kode) and b ->> 'term' = p_ta || ' ' || p_semester
       and coalesce(b ->> 'jenis', 'nilai_akhir') = 'nilai_akhir' and coalesce(nullif(b ->> 'curriculum', ''), p_kurikulum) = p_kurikulum)
$$;

CREATE FUNCTION public.tinjauan_putuskan(p_id bigint, p_aksi text, p_catatan text DEFAULT NULL::text) RETURNS text
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare t mk_rps_tinjauan; v_catatan text := nullif(btrim(coalesce(p_catatan, '')), ''); v_sendiri boolean; v_dasar jsonb;
begin
  if not koordinator_aktif('kaprodi') then raise exception 'Tinjauan RPS disetujui Kaprodi aktif (Penugasan koordinator).'; end if;
  select * into t from mk_rps_tinjauan where id = p_id for update;
  if t.id is null or t.status <> 'diajukan' then raise exception 'Tinjauan tidak sedang diajukan.'; end if;
  if p_aksi not in ('setujui', 'kembalikan') then raise exception 'Aksi tidak dikenal.'; end if;
  if p_aksi = 'kembalikan' and v_catatan is null then raise exception 'Tulis catatan untuk koordinator MK.'; end if;
  v_sendiri := tinjauan_boleh(t.kurikulum, t.kode_mk, t.tahun_akademik, t.semester)
    or coalesce((select l.oleh_id = me() from mk_rps_tinjauan_log l where l.tinjauan_id = p_id and l.aksi = 'ajukan' order by l.id desc limit 1), false);
  perform set_config('tinjauan.fungsi', '1', true);
  if p_aksi = 'kembalikan' then
    update mk_rps_tinjauan set status = 'dikembalikan', diperbarui = now() where id = p_id;
  else
    select coalesce(jsonb_object_agg(s.kurikulum || '|' || s.kode, coalesce(r.revisi, 0)), '{}'::jsonb) into v_dasar
      from tinjauan_sasaran(t.kurikulum, t.kode_mk) s left join mk_rps r on r.kurikulum = s.kurikulum and r.kode_mk = s.kode;
    update mk_rps_tinjauan set status = 'disetujui', disetujui_pada = now(), disetujui_oleh = me(), rps_dasar = v_dasar, diperbarui = now() where id = p_id;
    -- Revisi: RPS sasaran yang sudah disahkan menjadi draf supaya diajukan ulang (salinan sah, revisi, RPS ada tetap; 112/114).
    if t.keputusan = 'revisi' then
      update mk_rps r set status = 'draf' from tinjauan_sasaran(t.kurikulum, t.kode_mk) s
       where r.kurikulum = s.kurikulum and r.kode_mk = s.kode and r.status = 'disahkan';
    end if;
  end if;
  insert into mk_rps_tinjauan_log (tinjauan_id, aksi, oleh_id, oleh_nama, catatan, penyusun_sendiri)
  values (p_id, p_aksi, me(), (select coalesce(nama_gelar, nama) from dosen where id = me()), left(v_catatan, 2000), p_aksi = 'setujui' and v_sendiri);
  return case when p_aksi = 'setujui' then 'disetujui' else 'dikembalikan' end;
end $$;

CREATE FUNCTION public.tinjauan_sasaran(p_kurikulum text, p_kode text) RETURNS TABLE(kurikulum text, kode text)
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  select p.kurikulum_baru, p.kode_baru from public.ref_mk_padanan p
   where p.kurikulum_lama = p_kurikulum and p.kode_lama = p_kode and not p.tidak_berlanjut
  union all
  select m.kurikulum, m.kode from public.ref_mata_kuliah m
   where m.kurikulum = p_kurikulum and m.kode = p_kode and coalesce(m.aktif, true)
     and not exists (select 1 from public.ref_mk_padanan p where p.kurikulum_lama = p_kurikulum and p.kode_lama = p_kode)
$$;

CREATE FUNCTION public.ts_dari(p date) RETURNS integer
    LANGUAGE sql IMMUTABLE
    AS $$
  select extract(year from p)::int + case when extract(month from p) >= 9 then 1 else 0 end
$$;

CREATE FUNCTION public.ttd_atur_simpan(p_hari integer) RETURNS integer
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
begin
  if not is_admin() then raise exception 'Lama simpan diatur admin.'; end if;
  if p_hari is null or p_hari not between 7 and 365 then raise exception 'Lama simpan: 7 sampai 365 hari.'; end if;
  insert into pengaturan (kunci, nilai, keterangan) values ('ttd_dokumen_simpan_hari', p_hari,
    'Tanda tangan dokumen: hari berkas disimpan di Drive setelah diputuskan, lalu dihapus otomatis (254, pemilik 2026-12-03)')
  on conflict (kunci) do update set nilai = excluded.nilai;
  return p_hari;
end;
$$;

CREATE FUNCTION public.ttd_boleh_ajukan() RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  select is_admin() or (not hanya_baca()
    and exists (select 1 from dosen d where d.id = me() and d.aktif and d.peran <> 'asesor'));   -- pola 131
$$;

CREATE FUNCTION public.ttd_dokumen_ajukan(p_judul text, p_catatan text, p_nama text, p_url text) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare pj uuid := pejabat_aktif('kaprodi'); baru bigint;
begin
  if not ttd_boleh_ajukan() then raise exception 'Dokumen diajukan dosen atau admin prodi yang sudah masuk.'; end if;
  if pj is null then raise exception 'Belum ada Kaprodi aktif (Penugasan koordinator).'; end if;
  if char_length(btrim(coalesce(p_judul, ''))) < 3 then raise exception 'Tulis judul dokumen (paling sedikit 3 huruf).'; end if;
  if coalesce(p_url, '') !~ '^https://(drive|docs)\.google\.com/' then raise exception 'Tautan berkas tidak sah.'; end if;
  insert into ttd_dokumen (judul, catatan, jabatan, nama_berkas, url, diajukan_oleh)
  values (btrim(p_judul), nullif(btrim(coalesce(p_catatan, '')), ''), 'kaprodi', left(coalesce(nullif(btrim(p_nama), ''), 'dokumen.pdf'), 200), p_url, me())
  returning id into baru;
  return jsonb_build_object('id', baru, 'penanda', ttd_orang(pj));
end;
$$;

CREATE FUNCTION public.ttd_dokumen_batalkan(p_id bigint) RETURNS text
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
begin
  update ttd_dokumen set status = 'dibatalkan', diputuskan = now(), diputuskan_oleh = me()
   where id = p_id and status = 'menunggu' and (is_admin() or diajukan_oleh = me());
  if not found then raise exception 'Hanya ajuan Anda yang masih menunggu yang bisa dibatalkan.'; end if;
  return 'dibatalkan';
end;
$$;

CREATE FUNCTION public.ttd_dokumen_dihapus(p_kunci text, p_id bigint) RETURNS text
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
begin
  if not mhs_kunci_sah(p_kunci) then raise exception 'Kunci layanan salah.'; end if;
  update ttd_dokumen d set url = null, dihapus = now()
   where d.id = p_id and d.url is not null and d.status <> 'menunggu' and d.diputuskan + make_interval(days => ttd_simpan_hari()) <= now();
  return case when found then 'dihapus' else 'tidak' end;
end;
$$;

CREATE FUNCTION public.ttd_dokumen_diunduh(p_id bigint) RETURNS text
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
begin
  update ttd_dokumen set diunduh = now(), diunduh_oleh = me()
   where id = p_id and status = 'ditandatangani' and diunduh is null and (is_admin() or diajukan_oleh = me());
  return case when found then 'dicatat' else 'tidak' end;
end;
$$;

CREATE FUNCTION public.ttd_dokumen_hapus(p_id bigint) RETURNS text
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare v_url text; v_oleh uuid;
begin
  select url, diajukan_oleh into v_url, v_oleh from ttd_dokumen where id = p_id for update;
  if not found then raise exception 'Dokumen tidak ditemukan.'; end if;
  if not (is_admin() or (v_oleh is not null and v_oleh = me())) then raise exception 'Berkas dihapus pengajunya atau admin prodi.'; end if;
  if v_url is null then raise exception 'Berkas ini sudah dihapus.'; end if;
  update ttd_dokumen set url = null, dihapus = now(), dihapus_oleh = me(),
         status = case when status = 'menunggu' then 'dibatalkan' else status end,
         diputuskan = coalesce(diputuskan, now()), diputuskan_oleh = coalesce(diputuskan_oleh, me())
   where id = p_id;
  return v_url;
end;
$$;

CREATE FUNCTION public.ttd_dokumen_kedaluwarsa(p_kunci text) RETURNS TABLE(id bigint, url text)
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
begin
  if not mhs_kunci_sah(p_kunci) then raise exception 'Kunci layanan salah.'; end if;
  return query select d.id, d.url from ttd_dokumen d
    where d.url is not null and d.status <> 'menunggu' and d.diputuskan + make_interval(days => ttd_simpan_hari()) <= now()
    order by d.id limit 200;
end;
$$;

CREATE FUNCTION public.ttd_dokumen_kembalikan(p_id bigint, p_catatan text) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare r ttd_dokumen; c text := btrim(coalesce(p_catatan, ''));
begin
  select * into r from ttd_dokumen where id = p_id for update;
  if not found then raise exception 'Dokumen tidak ditemukan.'; end if;
  if me() is null or pejabat_aktif(r.jabatan) is distinct from me() then
    raise exception 'Dokumen ini dikembalikan Kaprodi yang sedang menjabat.'; end if;
  if r.status <> 'menunggu' then raise exception 'Dokumen ini tidak sedang menunggu tanda tangan.'; end if;
  if char_length(c) < 5 then raise exception 'Tulis alasan dikembalikan untuk admin (paling sedikit 5 huruf).'; end if;
  update ttd_dokumen set status = 'dikembalikan', diputuskan = now(), diputuskan_oleh = me(), catatan_penanda = left(c, 2000)
   where id = p_id;
  return jsonb_build_object('judul', r.judul, 'pengaju', ttd_orang(r.diajukan_oleh));
end;
$$;

CREATE FUNCTION public.ttd_dokumen_kode(p_id bigint) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare r ttd_dokumen; x ttd_qr; v_nama text;
begin
  select * into r from ttd_dokumen where id = p_id for update;
  if not found then raise exception 'Dokumen tidak ditemukan.'; end if;
  if me() is null or pejabat_aktif(r.jabatan) is distinct from me() then
    raise exception 'Dokumen ini ditandatangani Kaprodi yang sedang menjabat.'; end if;
  if r.status <> 'menunggu' then raise exception 'Dokumen ini tidak sedang menunggu tanda tangan.'; end if;
  delete from ttd_qr where jenis = 'dokumen' and ref_id = p_id and ditandatangani is null and penanda_id is distinct from me();
  select * into x from ttd_qr where jenis = 'dokumen' and ref_id = p_id and ditandatangani is null and penanda_id = me() limit 1;
  if not found then
    select coalesce(nullif(btrim(nama_gelar), ''), nama) into v_nama from dosen where id = me();
    insert into ttd_qr (jenis, ref_id, penanda_id, nama, peran, judul)
    values ('dokumen', p_id, me(), v_nama, 'Ketua Program Studi', left(r.judul, 400))
    returning * into x;
  end if;
  return jsonb_build_object('kode', x.kode, 'nama', x.nama, 'peran', x.peran);
end $$;

CREATE FUNCTION public.ttd_dokumen_mendesak(p_id bigint) RETURNS boolean
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
begin
  if not ttd_boleh_ajukan() then raise exception 'Dokumen diajukan dosen atau admin prodi yang sudah masuk.'; end if;
  update ttd_dokumen set mendesak = true where id = p_id and diajukan_oleh = me() and status = 'menunggu';
  if not found then raise exception 'Dokumen tidak ditemukan atau bukan ajuan Anda yang menunggu.'; end if;
  return true;
end $$;

CREATE FUNCTION public.ttd_dokumen_tandai(p_id bigint, p_url text, p_ttd integer, p_paraf integer) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare r ttd_dokumen;
begin
  select * into r from ttd_dokumen where id = p_id for update;
  if not found then raise exception 'Dokumen tidak ditemukan.'; end if;
  if me() is null or pejabat_aktif(r.jabatan) is distinct from me() then
    raise exception 'Dokumen ini ditandatangani Kaprodi yang sedang menjabat.'; end if;
  if r.status <> 'menunggu' then raise exception 'Dokumen ini tidak sedang menunggu tanda tangan.'; end if;
  if coalesce(p_ttd, 0) < 0 or coalesce(p_paraf, 0) < 0 or coalesce(p_ttd, 0) + coalesce(p_paraf, 0) < 1 then
    raise exception 'Bubuhkan paling sedikit satu tanda tangan atau paraf.'; end if;
  if coalesce(p_url, '') !~ '^https://(drive|docs)\.google\.com/' then raise exception 'Tautan berkas tidak sah.'; end if;
  update ttd_qr set ditandatangani = now()
   where jenis = 'dokumen' and ref_id = p_id and penanda_id = me() and ditandatangani is null;
  if not found then
    raise exception 'Kode tanda tangan QR belum disiapkan. Muat ulang halaman (Ctrl+Shift+R), lalu tanda tangani lagi.'; end if;
  update ttd_dokumen set url = p_url, status = 'ditandatangani', diputuskan = now(), diputuskan_oleh = me(),
         jumlah_ttd = coalesce(p_ttd, 0), jumlah_paraf = coalesce(p_paraf, 0), catatan_penanda = null
   where id = p_id;
  return jsonb_build_object('url_lama', r.url, 'judul', r.judul, 'pengaju', ttd_orang(r.diajukan_oleh), 'simpan_hari', ttd_simpan_hari());
end;
$$;

CREATE FUNCTION public.ttd_insentif(p_id bigint) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare k insentif_publikasi; x ttd_qr;
begin
  select * into k from insentif_publikasi where id = p_id for update;
  if not found then raise exception 'Klaim insentif tidak ditemukan.'; end if;
  if me() is null or k.pengklaim_id is distinct from me() then raise exception 'Formulir ditandatangani pengklaimnya sendiri.'; end if;
  if k.status = 'cair' then raise exception 'Insentif klaim ini sudah cair; formulirnya tidak ditandatangani ulang.'; end if;
  x := ttd_qr_insentif_buat(p_id, now(), 'Ditandatangani ulang');
  return jsonb_build_object('kode', x.kode, 'nama', x.nama, 'peran', x.peran, 'waktu', x.ditandatangani);
end $$;

CREATE FUNCTION public.ttd_kabar_antrean(p_kunci text, p_menit integer DEFAULT 240) RETURNS jsonb
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
begin
  if not mhs_kunci_sah(p_kunci) then raise exception 'Kunci layanan salah.'; end if;
  return (select coalesce(jsonb_agg(q.x order by q.waktu), '[]'::jsonb) from (
    select t.waktu, jsonb_build_object('id', r.id, 'status', r.status, 'judul', r.judul, 'nama_berkas', r.nama_berkas,
             'catatan', r.catatan, 'catatan_penanda', r.catatan_penanda, 'simpan_hari', ttd_simpan_hari(), 'mendesak', r.mendesak,
             'pengaju', ttd_orang(r.diajukan_oleh), 'pemutus', ttd_orang(r.diputuskan_oleh), 'ke', ttd_orang(t.ke),
             'lewat', t.ke is null or coalesce(d.email, '') not like '%@%'
                      or (not r.mendesak and d.terakhir_aktif >= t.waktu)
                      or (r.status = 'ditandatangani' and r.diunduh is not null)) as x
      from ttd_dokumen r
      cross join lateral (select case when r.status = 'menunggu' then r.diajukan else r.diputuskan end as waktu,
                                 case when r.status = 'menunggu' then pejabat_aktif(r.jabatan) else r.diajukan_oleh end as ke) t
      left join dosen d on d.id = t.ke
     where r.status in ('menunggu', 'ditandatangani', 'dikembalikan') and r.dikabari is distinct from r.status
       and t.waktu is not null and t.waktu > now() - interval '14 days'
       and (r.mendesak or t.waktu <= now() - make_interval(mins => greatest(coalesce(p_menit, 240), 0)))
     order by t.waktu limit 50) q);
end $$;

CREATE FUNCTION public.ttd_kabar_satu(p_kunci text, p_id bigint) RETURNS jsonb
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
begin
  if not mhs_kunci_sah(p_kunci) then raise exception 'Kunci layanan salah.'; end if;
  return (select jsonb_build_object('id', r.id, 'status', r.status, 'judul', r.judul, 'nama_berkas', r.nama_berkas,
             'catatan', r.catatan, 'catatan_penanda', r.catatan_penanda, 'simpan_hari', ttd_simpan_hari(), 'mendesak', r.mendesak,
             'pengaju', ttd_orang(r.diajukan_oleh), 'pemutus', ttd_orang(r.diputuskan_oleh),
             'ke', ttd_orang(case when r.status = 'menunggu' then pejabat_aktif(r.jabatan) else r.diajukan_oleh end),
             'perlu', r.mendesak and r.status in ('menunggu', 'ditandatangani', 'dikembalikan') and r.dikabari is distinct from r.status)
    from ttd_dokumen r where r.id = p_id);
end $$;

CREATE FUNCTION public.ttd_kabar_tandai(p_kunci text, p_id bigint, p_status text) RETURNS void
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
begin
  if not mhs_kunci_sah(p_kunci) then raise exception 'Kunci layanan salah.'; end if;
  update ttd_dokumen set dikabari = p_status where id = p_id and status = p_status;
end $$;

CREATE FUNCTION public.ttd_orang(p uuid) RETURNS jsonb
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  select jsonb_build_object('nama', coalesce(d.nama_gelar, d.nama), 'email', d.email) from dosen d where d.id = p
$$;

CREATE FUNCTION public.ttd_qr_cabut_insentif() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
begin
  if tg_op = 'INSERT' then
    perform ttd_qr_insentif_buat(new.id, new.diklaim_pada, 'Klaim dibuat ulang');
    return new;
  end if;
  if tg_op = 'DELETE' then
    update ttd_qr set dicabut = now(), alasan_cabut = 'Klaim insentif dibatalkan'
     where jenis = 'insentif' and ref_id = old.id and dicabut is null;
    return old;
  end if;
  if new.formulir is distinct from old.formulir then
    if me() is not null and me() = new.pengklaim_id then
      perform ttd_qr_insentif_buat(new.id, now(), 'Isian formulir diperbarui pengaju');
    else
      update ttd_qr set dicabut = now(), alasan_cabut = 'Isian formulir diubah pemeriksa sesudah ditandatangani'
       where jenis = 'insentif' and ref_id = new.id and dicabut is null;
    end if;
  end if;
  return new;
end $$;

CREATE FUNCTION public.ttd_qr_cek(p_kode text) RETURNS jsonb
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $_$
declare x ttd_qr; v_bentuk text; v_spesimen text;
begin
  if coalesce(p_kode, '') !~* '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$' then
    return jsonb_build_object('ditemukan', false); end if;
  select * into x from ttd_qr where kode = p_kode::uuid and ditandatangani is not null;
  if not found then return jsonb_build_object('ditemukan', false); end if;
  if x.jenis = 'dokumen' then
    select case when coalesce(d.jumlah_ttd, 0) > 0 and coalesce(d.jumlah_paraf, 0) > 0 then 'ttd_paraf'
                when coalesce(d.jumlah_paraf, 0) > 0 then 'paraf' else 'ttd' end
      into v_bentuk from ttd_dokumen d where d.id = x.ref_id;
  end if;
  if x.dicabut is null and x.penanda_id is not null then
    select s.publik_png into v_spesimen from ttd_spesimen s where s.dosen_id = x.penanda_id;
  end if;
  return jsonb_build_object('ditemukan', true, 'jenis', x.jenis, 'judul', x.judul, 'nama', x.nama, 'peran', x.peran,
    'waktu', x.ditandatangani, 'berlaku', x.dicabut is null, 'dicabut', x.dicabut, 'alasan', x.alasan_cabut, 'bentuk', v_bentuk,
    'spesimen', v_spesimen);
end $_$;

CREATE TABLE public.ttd_qr (
    kode uuid DEFAULT gen_random_uuid() NOT NULL,
    jenis text NOT NULL,
    ref_id bigint NOT NULL,
    penanda_id uuid,
    nama text NOT NULL,
    peran text NOT NULL,
    judul text NOT NULL,
    dibuat timestamp with time zone DEFAULT now() NOT NULL,
    ditandatangani timestamp with time zone,
    dicabut timestamp with time zone,
    alasan_cabut text,
    CONSTRAINT ttd_qr_alasan_cabut_check CHECK ((char_length(alasan_cabut) <= 200)),
    CONSTRAINT ttd_qr_jenis_check CHECK ((jenis = ANY (ARRAY['insentif'::text, 'dokumen'::text, 'ta_ubah'::text]))),
    CONSTRAINT ttd_qr_judul_check CHECK ((char_length(judul) <= 400))
);

CREATE FUNCTION public.ttd_qr_insentif_buat(p_id bigint, p_waktu timestamp with time zone, p_alasan text) RETURNS public.ttd_qr
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare k insentif_publikasi; v_judul text; v_nama text; x ttd_qr;
begin
  select * into k from insentif_publikasi where id = p_id;
  if not found then return null; end if;
  select judul into v_judul from karya where id = k.karya_id;
  select coalesce(nullif(btrim(nama_gelar), ''), nama) into v_nama from dosen where id = k.pengklaim_id;
  update ttd_qr set dicabut = now(), alasan_cabut = p_alasan where jenis = 'insentif' and ref_id = p_id and dicabut is null;
  insert into ttd_qr (jenis, ref_id, penanda_id, nama, peran, judul, ditandatangani)
  values ('insentif', p_id, k.pengklaim_id, coalesce(v_nama, 'Pengaju'), 'Pengaju',
          left('Formulir Pengajuan Insentif Publikasi Dosen: ' || coalesce(v_judul, 'publikasi'), 400), coalesce(p_waktu, now()))
  returning * into x;
  return x;
end $$;

CREATE FUNCTION public.ttd_simpan_hari() RETURNS integer
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  select coalesce((select nilai::int from pengaturan where kunci = 'ttd_dokumen_simpan_hari'), 30)
$$;

CREATE FUNCTION public.ttd_spesimen_catat(p_jenis text, p_url text) RETURNS text
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare saya uuid := me(); lama text;
begin
  if saya is null then raise exception 'Masuk sebagai dosen terdaftar.'; end if;
  if p_jenis not in ('ttd', 'paraf') then raise exception 'Jenis spesimen: ttd atau paraf.'; end if;
  if p_url is null and p_jenis = 'ttd' then raise exception 'Spesimen tanda tangan diganti, tidak dibuang.'; end if;
  if p_url is not null and p_url !~ '^https://(drive|docs)\.google\.com/' then raise exception 'Tautan spesimen tidak sah.'; end if;
  insert into ttd_spesimen (dosen_id) values (saya) on conflict (dosen_id) do nothing;
  if p_jenis = 'ttd' then
    select ttd_url into lama from ttd_spesimen where dosen_id = saya;
    update ttd_spesimen set ttd_url = p_url, diperbarui = now() where dosen_id = saya;
  else
    select paraf_url into lama from ttd_spesimen where dosen_id = saya;
    update ttd_spesimen set paraf_url = p_url, diperbarui = now() where dosen_id = saya;
  end if;
  return lama;
end;
$$;

CREATE FUNCTION public.ttd_spesimen_publik(p_png text) RETURNS void
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare saya uuid := public.me();
begin
  if saya is null then raise exception 'Masuk sebagai dosen terdaftar dulu.'; end if;
  if p_png is not null and (p_png not like 'data:image/png;base64,%' or char_length(p_png) > 300000) then
    raise exception 'Gambar spesimen harus PNG berwatermark dari halaman Profil saya (maks. 300 KB).';
  end if;
  insert into ttd_spesimen (dosen_id) values (saya) on conflict (dosen_id) do nothing;
  update ttd_spesimen set publik_png = p_png, publik_diperbarui = case when p_png is null then null else now() end,
         diperbarui = now()
   where dosen_id = saya;
end $$;

CREATE FUNCTION public.turunkan_kategori_lkps() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
begin
  if new.skema_kode is not null then
    select r.sumber_dana_lkps into new.sumber_dana
    from public.ref_skema_dana r where r.kode = new.skema_kode;
  end if;

  if new.kategori_pub_kode is not null then
    select p.tingkat_lkps, coalesce(p.indeksasi_lkps, new.indeksasi)
      into new.tingkat, new.indeksasi
    from public.ref_kategori_publikasi p where p.kode = new.kategori_pub_kode;
  end if;

  -- luaran (HKI umumnya pendaftaran nasional) dan integrasi (tingkat
  -- tidak bermakna): isi 'nasional' bila form tidak mengirimnya.
  if new.kategori in ('luaran','integrasi') and new.tingkat is null then
    new.tingkat := 'nasional';
  end if;

  return new;
end $$;

CREATE FUNCTION public.ubah_karya(k uuid, d jsonb) RETURNS void
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare
  pelapor uuid;
  st      text;
begin
  select dilaporkan_oleh, status into pelapor, st from public.karya where id = k;
  if not found then raise exception 'Karya tidak ditemukan.'; end if;
  if not (public.is_admin()
          or (pelapor = public.me() and st <> 'terverifikasi')) then
    raise exception 'Karya ini hanya bisa diubah lewat ajuan perubahan.';
  end if;
  perform public._terapkan_karya(k, d);
  -- Diperbaiki pelapor -> kembali menunggu verifikasi; draf tetap draf.
  if not public.is_admin() then
    update public.karya set status = case when st = 'draf' then 'draf' else 'diajukan' end,
                            catatan = null
    where id = k;
  end if;
end $$;

CREATE FUNCTION public.ujian_kelola() RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  select public.is_admin() or public.koordinator_aktif('kaprodi')
$$;

CREATE FUNCTION public.unsur_bukti() RETURNS TABLE(tabel text, baris_id bigint, unsur smallint)
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  select distinct b.tabel, b.baris_id, b.unsur
    from public.lkps_bukti b
   where b.unsur is not null
     and b.tabel in ('ref_mata_kuliah', 'lkps_peta_jalan')
     and public.me() is not null
  union
  select distinct 'butir', bb.butir::bigint, bb.unsur
    from public.butir_bukti bb
   where bb.unsur is not null
     and public.me() is not null;
$$;

CREATE FUNCTION public.urutan_penulis_sah(a text[]) RETURNS boolean
    LANGUAGE sql IMMUTABLE
    AS $$
  select a is null or (cardinality(a) <= 60
    and not exists (select 1 from unnest(a) x where x is null or length(btrim(x)) not between 2 and 120))
$$;

CREATE FUNCTION public.usul_lowongan(p_judul text, p_organisasi text, p_jenis text, p_lokasi text, p_deskripsi text, p_tautan text, p_kontak_email text, p_batas date, p_pengusul_nama text, p_pengusul_email text, p_sumber text DEFAULT 'alumni'::text, p_jebakan text DEFAULT NULL::text) RETURNS boolean
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $_$
declare v_judul text := btrim(coalesce(p_judul, '')); v_org text := btrim(coalesce(p_organisasi, ''));
  v_email text := nullif(lower(btrim(coalesce(p_pengusul_email, ''))), ''); v_nama text := nullif(btrim(coalesce(p_pengusul_nama, '')), '');
begin
  if coalesce(btrim(p_jebakan), '') <> '' then return true; end if;
  if length(v_judul) < 3 or length(v_org) < 2 then raise exception 'Tulis judul lowongan dan nama organisasi.'; end if;
  if v_nama is null or v_email is null or v_email !~ '^[^@\s]+@[^@\s]+\.[^@\s]+$' then
    raise exception 'Tulis nama dan email Anda (tidak ditampilkan; untuk konfirmasi admin prodi).'; end if;
  if coalesce(p_sumber, 'alumni') not in ('mitra', 'alumni', 'pemangku', 'lainnya') then raise exception 'Sumber tidak dikenal.'; end if;
  if nullif(btrim(coalesce(p_tautan, '')), '') is null and nullif(btrim(coalesce(p_kontak_email, '')), '') is null then
    raise exception 'Tulis tautan lamaran atau email kontak perusahaan.'; end if;
  if nullif(btrim(coalesce(p_tautan, '')), '') !~* '^https://\S+$' then raise exception 'Tautan lamaran harus diawali https://'; end if;
  if nullif(btrim(coalesce(p_kontak_email, '')), '') !~ '^[^@\s]+@[^@\s]+\.[^@\s]+$' then raise exception 'Email kontak tidak sah.'; end if;
  if p_batas is not null and p_batas < current_date then raise exception 'Batas lamaran sudah lewat.'; end if;
  if exists (select 1 from lowongan l where l.status = 'usulan' and lower(l.judul) = lower(v_judul) and lower(l.organisasi) = lower(v_org)
              and l.diusulkan > now() - interval '24 hours') then raise exception 'Usulan yang sama sudah diterima.'; end if;
  if (select count(*) from lowongan l where l.diusulkan > now() - interval '1 hour') >= 30 then
    raise exception 'Terlalu banyak usulan saat ini. Coba lagi satu jam lagi.'; end if;
  insert into lowongan (judul, organisasi, jenis, lokasi, deskripsi, tautan, kontak_email, batas, sumber, status, pengusul_nama, pengusul_email, diusulkan)
  values (left(v_judul, 200), left(v_org, 200), coalesce(nullif(p_jenis, ''), 'kerja'), left(nullif(btrim(coalesce(p_lokasi, '')), ''), 200),
          left(nullif(btrim(coalesce(p_deskripsi, '')), ''), 4000), nullif(btrim(coalesce(p_tautan, '')), ''), nullif(btrim(coalesce(p_kontak_email, '')), ''),
          p_batas, coalesce(p_sumber, 'alumni'), 'usulan', left(v_nama, 120), left(v_email, 200), now());
  return true;
end;
$_$;

CREATE FUNCTION public.wali_nim(p_nim text) RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  select me() is not null and exists (select 1 from mahasiswa_semester s where s.nim = p_nim and s.wali_id = me())
$$;

CREATE FUNCTION public.wali_riwayat_mahasiswa(p_nim text) RETURNS jsonb
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
begin
  if not (boleh_perwalian_semua() or wali_nim(p_nim)) then
    raise exception 'Riwayat ini hanya untuk dosen wali mahasiswa tersebut, Kaprodi, atau admin prodi.'; end if;
  return jsonb_build_object(
    'semester', coalesce((select jsonb_agg(jsonb_build_object('ts', s.ts, 'semester', s.semester, 'sks_total', s.sks_total, 'ipk', s.ipk,
                    'wali', d.nama) order by s.ts, s.semester = 'Genap')
                  from mahasiswa_semester s left join dosen d on d.id = s.wali_id where s.nim = p_nim), '[]'::jsonb),
    'pengajuan', coalesce((select jsonb_agg(jsonb_build_object('id', p.id, 'jenis', p.jenis, 'judul', mhs_judul(p.jenis, p.data),
                    'tahap', p.tahap, 'tahap_ta', p.data ->> 'tahap_ta', 'status', p.status, 'dibuat', p.dibuat, 'diperbarui', p.diperbarui)
                    order by p.dibuat)
                  from pengajuan_mahasiswa p where p.nim = p_nim and p.status <> 'dibatalkan'), '[]'::jsonb),
    'dispensasi', coalesce((select jsonb_agg(jsonb_build_object('mulai', x.mulai, 'selesai', x.selesai, 'status', x.status) order by x.mulai)
                  from kp_dispensasi x join pengajuan_mahasiswa p on p.id = x.pengajuan_id
                 where p.nim = p_nim and x.status <> 'dibatalkan'), '[]'::jsonb),
    'jadwal', coalesce((select jsonb_agg(jsonb_build_object('tahap', j.tahap, 'tanggal', j.tanggal, 'status', j.status, 'hasil', j.hasil)
                    order by j.tanggal)
                  from jadwal_ta j where upper(btrim(coalesce(j.nim, ''))) = upper(btrim(p_nim))), '[]'::jsonb),
    'lulus', ta_lulus_pada(p_nim));
end;
$$;

CREATE FUNCTION public.yud_cek_bukan_form(p_token text, p_jenis text) RETURNS void
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare p pengajuan_mahasiswa;
begin
  p := mhs_cari(p_token);
  if p.jenis = 'yudisium' and p_jenis in ('yud_form_pendaftaran', 'yud_hapus_mk', 'yud_form_fpi') then
    raise exception 'Butir ini dibuat otomatis dari form di halaman yudisium; tidak diunggah.';
  end if;
end;
$$;

CREATE FUNCTION public.yud_form_boleh_simpan(p public.pengajuan_mahasiswa, p_form text) RETURNS text
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
begin
  if p.id is null or p.jenis <> 'yudisium' then return 'Pengajuan yudisium tidak ditemukan.'; end if;
  if p.status not in ('draf', 'admin', 'dikembalikan', 'disetujui') then return 'Pengajuan yudisium ini sudah ditutup.'; end if;
  if p_form = 'daftar' then
    if not is_admin() then return 'Form pendaftaran dibuat admin prodi.'; end if;
    if coalesce(p.data ->> 'ttd_mhs', '') = '' or p.data -> 'form' is null then return 'Mahasiswa belum mengisi form pendaftaran dan spesimen tanda tangan.'; end if;
    if exists (select 1 from yudisium_berkas y where y.aktif and y.wajib and y.kode <> 'yud_form_pendaftaran'
                 and not exists (select 1 from pengajuan_berkas b where b.pengajuan_id = p.id and b.jenis = y.kode
                                   and b.periksa = 'benar' and b.url is not null)) then
      return 'Semua berkas wajib lain harus benar dulu.'; end if;
    if p.data ? 'hapus_mk' and not exists (select 1 from pengajuan_berkas b where b.pengajuan_id = p.id and b.jenis = 'yud_hapus_mk'
                                             and b.periksa = 'benar' and b.url is not null) then
      return 'Form penghapusan MK diajukan mahasiswa; periksa (benar) dulu.'; end if;
    if not (p.data ? 'foto_hardcopy') then return 'Centang dulu "Foto hard copy diterima".'; end if;
    return null;
  end if;
  if p_form not in ('hapus_mk', 'fpi') then return 'Form tidak dikenal.'; end if;
  if not yud_form_selesai(p.data -> p_form, p_form) then return 'Form belum disetujui lengkap.'; end if;
  if is_admin() or (p_form = 'hapus_mk' and koordinator_aktif('kaprodi'))
     or (p_form = 'fpi' and me() in ((p.data #>> '{fpi,pb1_id}')::uuid, (p.data #>> '{fpi,pb2_id}')::uuid)) then return null; end if;
  return 'Anda tidak berhak menyimpan form ini.';
end;
$$;

CREATE FUNCTION public.yud_form_selesai(h jsonb, p_form text) RETURNS boolean
    LANGUAGE sql IMMUTABLE
    SET search_path TO 'public'
    AS $$
  select case p_form when 'hapus_mk' then h ? 'sah_wali' and h ? 'sah_kaprodi'
                     when 'fpi' then h ? 'sah_pb1' and (not (h ? 'pb2_id') or h ? 'sah_pb2') else false end
$$;

CREATE FUNCTION public.yud_fpi_boleh_baca(p_pengajuan bigint) RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  select exists (select 1 from pengajuan_mahasiswa p where p.id = p_pengajuan and p.jenis = 'yudisium' and p.data ? 'fpi'
                   and me() in ((p.data #>> '{fpi,pb1_id}')::uuid, (p.data #>> '{fpi,pb2_id}')::uuid))
$$;

CREATE FUNCTION public.yud_kode_form(p_form text) RETURNS text
    LANGUAGE sql IMMUTABLE
    SET search_path TO 'public'
    AS $$
  select case p_form when 'daftar' then 'yud_form_pendaftaran' when 'hapus_mk' then 'yud_hapus_mk' when 'fpi' then 'yud_form_fpi' end
$$;

CREATE FUNCTION public.yud_nama_dosen(p_id uuid) RETURNS text
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  select coalesce(nullif(nama_gelar, ''), nama) from dosen where id = p_id
$$;

CREATE FUNCTION public.yud_penanda(p_dosen uuid) RETURNS jsonb
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  select jsonb_build_object('nama', coalesce(nullif(nama_gelar, ''), nama), 'nip', coalesce(nip, ''), 'waktu', now())
    from dosen where id = p_dosen
$$;

CREATE FUNCTION public.yud_peran_form(p public.pengajuan_mahasiswa, p_form text) RETURNS text
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare h jsonb := p.data -> p_form; v_saya uuid := me();
begin
  if h is null or not (h ? 'diajukan') or v_saya is null then return null; end if;
  if p_form = 'hapus_mk' then
    if not (h ? 'sah_wali') and (h ->> 'wali_id')::uuid = v_saya then return 'wali'; end if;
    if h ? 'sah_wali' and not (h ? 'sah_kaprodi') and koordinator_aktif('kaprodi') then return 'kaprodi'; end if;
  elsif p_form = 'fpi' then
    if not (h ? 'sah_pb1') and (h ->> 'pb1_id')::uuid = v_saya then return 'pb1'; end if;
    if h ? 'pb2_id' and not (h ? 'sah_pb2') and (h ->> 'pb2_id')::uuid = v_saya then return 'pb2'; end if;
  end if;
  return null;
end;
$$;

CREATE FUNCTION public.yud_ta_terakhir(p_nim text) RETURNS public.pengajuan_mahasiswa
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  select * from pengajuan_mahasiswa
   where jenis = 'ta' and nim = p_nim and pembimbing_id is not null and status not in ('ditolak', 'dibatalkan')
   order by (status = 'disetujui') desc, dibuat desc limit 1
$$;

CREATE FUNCTION public.yudisium_berkas_daftar() RETURNS jsonb
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  select coalesce(jsonb_agg(jsonb_build_object('kode', kode, 'label', label, 'keterangan', keterangan, 'wajib', wajib,
                            'urut', urut, 'info_url', info_url, 'templat_url', templat_url) order by urut, kode), '[]'::jsonb)
    from yudisium_berkas where aktif
$$;

CREATE FUNCTION public.yudisium_cek_ganti(p public.pengajuan_mahasiswa, p_jenis text) RETURNS void
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
begin
  if p.jenis = 'yudisium' and p_jenis <> 'yud_bukti_tambahan' and exists (
      select 1 from pengajuan_berkas b where b.pengajuan_id = p.id and b.jenis = p_jenis and b.periksa = 'benar') then
    raise exception 'Berkas "%" sudah diperiksa benar; tidak perlu diunggah lagi.',
      coalesce((select label from yudisium_berkas where kode = p_jenis), p_jenis); end if;
end;
$$;

CREATE FUNCTION public.yudisium_folder_id(p_url text) RETURNS text
    LANGUAGE sql IMMUTABLE
    SET search_path TO 'public'
    AS $$
  select substring(p_url from 'folders/([A-Za-z0-9_-]{10,})')
$$;

CREATE FUNCTION public.yudisium_form_catat(p_id bigint, p_form text, p_url text, p_nama text) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $_$
declare p pengajuan_mahasiswa; v_galat text; v_jenis text := yud_kode_form(p_form); v_baru bigint; v_lengkap boolean;
        v_oleh text := coalesce(yud_nama_dosen(me()), 'prodi');
begin
  select * into p from pengajuan_mahasiswa where id = p_id for update;
  v_galat := yud_form_boleh_simpan(p, p_form);
  if v_galat is not null then raise exception '%', v_galat; end if;
  if coalesce(p_url, '') !~ '^https://\S+$' then raise exception 'Tautan berkas tidak sah.'; end if;
  insert into pengajuan_berkas (pengajuan_id, jenis, nama, url, oleh, periksa, diperiksa, diperiksa_oleh)
  values (p.id, v_jenis, left(coalesce(p_nama, ''), 200), p_url, 'prodi',
          case when p_form = 'daftar' then 'benar' end, case when p_form = 'daftar' then now() end,
          case when p_form = 'daftar' then me() end)
  returning id into v_baru;
  -- Versi sebelumnya (juga yang sudah benar) digantikan PDF baru.
  with lama as (delete from pengajuan_berkas b where b.pengajuan_id = p.id and b.jenis = v_jenis and b.id <> v_baru returning b.url, b.tautan)
  insert into berkas_buang_antre (url, alasan)
  select url, 'yudisium #' || p.id || ' ' || v_jenis || ' dibuat ulang' from lama where url is not null and not tautan;
  if p.status in ('draf', 'dikembalikan') then
    update pengajuan_mahasiswa set status = 'admin', diperbarui = now() where id = p.id;
    insert into pengajuan_riwayat (pengajuan_id, status, oleh, tahap, catatan)
    values (p.id, 'admin', v_oleh, 'pengajuan', 'Form dibuat otomatis; berkas diperiksa admin prodi.');
    p.status := 'admin';
  end if;
  v_lengkap := yudisium_lengkap(p.id);
  if v_lengkap and p.status = 'admin' then
    update pengajuan_mahasiswa set status = 'disetujui', diperbarui = now() where id = p.id;
    insert into pengajuan_riwayat (pengajuan_id, status, oleh, tahap, catatan)
    values (p.id, 'disetujui', v_oleh, 'pengajuan', 'Form pendaftaran yudisium dibuat; semua berkas wajib benar (lengkap).');
    insert into yudisium_kabar (pengajuan_id, berubah) values (p.id, now())
    on conflict (pengajuan_id) do update set berubah = now();
  end if;
  return jsonb_build_object('id', v_baru, 'lengkap', v_lengkap);
end;
$_$;

CREATE FUNCTION public.yudisium_form_menunggu() RETURNS jsonb
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  select coalesce(jsonb_agg(x order by x ->> 'diajukan'), '[]'::jsonb) from (
    select jsonb_build_object('id', p.id, 'nim', p.nim, 'nama', p.nama, 'form', f.form, 'peran', yud_peran_form(p, f.form),
             'isi', (p.data -> f.form) - 'wali_id' - 'pb1_id' - 'pb2_id', 'judul_ta', p.data #>> '{form,judul}',
             'pb2', (p.data -> f.form) ? 'pb2_id', 'diajukan', p.data #>> array[f.form, 'diajukan'],
             -- spesimen pemohon dicetak di form penghapusan MK (PDF dibuat Kaprodi saat menyetujui)
             'ttd_mhs', case when f.form = 'hapus_mk' then p.data ->> 'ttd_mhs' end,
             'perlu_pdf', yud_form_selesai(p.data -> f.form, f.form) and not exists (select 1 from pengajuan_berkas b
                where b.pengajuan_id = p.id and b.jenis = yud_kode_form(f.form) and b.url is not null),
             'artikel', (select b.id from pengajuan_berkas b where b.pengajuan_id = p.id and b.jenis = 'yud_artikel'
                           and b.url is not null and b.periksa is distinct from 'ditolak' order by b.dibuat desc limit 1)) x
      from pengajuan_mahasiswa p cross join (values ('hapus_mk'), ('fpi')) f(form)
     where p.jenis = 'yudisium' and p.status in ('draf', 'admin', 'dikembalikan') and p.data ? f.form
       and (yud_peran_form(p, f.form) is not null
            or (yud_form_selesai(p.data -> f.form, f.form) and (is_admin()
                  or (f.form = 'hapus_mk' and koordinator_aktif('kaprodi'))
                  or (f.form = 'fpi' and me() in ((p.data #>> '{fpi,pb1_id}')::uuid, (p.data #>> '{fpi,pb2_id}')::uuid)))
                and not exists (select 1 from pengajuan_berkas b where b.pengajuan_id = p.id and b.jenis = yud_kode_form(f.form)
                                  and b.url is not null)))
  ) s
$$;

CREATE FUNCTION public.yudisium_form_setujui(p_id bigint, p_form text, p_setuju boolean, p_catatan text DEFAULT NULL::text) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare p pengajuan_mahasiswa; v_peran text; h jsonb; v_cat text := btrim(coalesce(p_catatan, ''));
        v_nama text := coalesce(yud_nama_dosen(me()), 'dosen');
        v_label text := case p_form when 'hapus_mk' then 'Form penghapusan MK' else 'Form pengumpulan draft publikasi' end;
begin
  if p_form not in ('hapus_mk', 'fpi') then raise exception 'Form tidak dikenal.'; end if;
  select * into p from pengajuan_mahasiswa where id = p_id for update;
  if p.id is null or p.jenis <> 'yudisium' then raise exception 'Pengajuan yudisium tidak ditemukan.'; end if;
  v_peran := yud_peran_form(p, p_form);
  if v_peran is null then raise exception 'Form ini tidak menunggu persetujuan Anda.'; end if;
  h := p.data -> p_form;
  if not coalesce(p_setuju, false) then
    if length(v_cat) < 5 then raise exception 'Tulis catatan untuk mahasiswa (paling sedikit 5 huruf).'; end if;
    h := (h - 'diajukan' - 'sah_wali' - 'sah_kaprodi' - 'sah_pb1' - 'sah_pb2')
         || jsonb_build_object('dikembalikan', jsonb_build_object('catatan', left(v_cat, 1000), 'oleh', v_nama, 'waktu', now()));
    update pengajuan_mahasiswa set data = data || jsonb_build_object(p_form, h), diperbarui = now() where id = p.id;
    insert into pengajuan_riwayat (pengajuan_id, status, oleh, tahap, catatan)
    values (p.id, p.status, v_nama, 'pengajuan', left(v_label || ' dikembalikan: ' || v_cat, 2000));
    return jsonb_build_object('selesai', false, 'dikembalikan', true);
  end if;
  h := (h - 'dikembalikan') || jsonb_build_object('sah_' || v_peran, yud_penanda(me()));
  if yud_form_selesai(h, p_form) then h := h || jsonb_build_object('kode', coalesce(h ->> 'kode', gen_random_uuid()::text)); end if;
  update pengajuan_mahasiswa set data = data || jsonb_build_object(p_form, h), diperbarui = now() where id = p.id;
  insert into pengajuan_riwayat (pengajuan_id, status, oleh, tahap, catatan)
  values (p.id, p.status, v_nama, 'pengajuan', v_label || ' disetujui (' || v_peran || ').');
  return jsonb_build_object('selesai', yud_form_selesai(h, p_form), 'kode', h ->> 'kode');
end;
$$;

CREATE FUNCTION public.yudisium_form_siap(p_id bigint, p_form text) RETURNS jsonb
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare p pengajuan_mahasiswa; v_galat text;
begin
  select * into p from pengajuan_mahasiswa where id = p_id;
  v_galat := yud_form_boleh_simpan(p, p_form);
  if v_galat is not null then raise exception '%', v_galat; end if;
  return jsonb_build_object('id', p.id, 'nim', p.nim, 'nama', p.nama, 'tahun', extract(year from p.dibuat)::int,
                            'label', (select label from yudisium_berkas where kode = yud_kode_form(p_form)));
end;
$$;

CREATE FUNCTION public.yudisium_form_verifikasi(p_kode text) RETURNS jsonb
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $_$
  select jsonb_build_object('form', f.form, 'nama', p.nama, 'nim', p.nim,
           'isi', (p.data -> f.form) - 'wali_id' - 'pb1_id' - 'pb2_id' - 'kode' - 'dikembalikan')
    from pengajuan_mahasiswa p cross join (values ('hapus_mk'), ('fpi')) f(form)
   where p_kode ~ '^[0-9a-f-]{36}$' and p.jenis = 'yudisium' and p.data #>> array[f.form, 'kode'] = p_kode
     and yud_form_selesai(p.data -> f.form, f.form)
   limit 1
$_$;

CREATE FUNCTION public.yudisium_foto_hardcopy(p_id bigint, p_terima boolean) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare p pengajuan_mahasiswa; v_oleh text := coalesce((select nama from dosen where id = me()), 'admin prodi');
begin
  if not is_admin() then raise exception 'Foto hard copy dicentang admin prodi.'; end if;
  select * into p from pengajuan_mahasiswa where id = p_id for update;
  if p.id is null or p.jenis <> 'yudisium' then raise exception 'Pengajuan yudisium tidak ditemukan.'; end if;
  if p.status not in ('draf', 'admin', 'dikembalikan', 'disetujui') then raise exception 'Pengajuan yudisium ini sudah ditutup.'; end if;
  if coalesce(p_terima, false) = (p.data ? 'foto_hardcopy') then
    return jsonb_build_object('foto_hardcopy', p.data -> 'foto_hardcopy'); end if;
  update pengajuan_mahasiswa
     set data = case when p_terima
                     then coalesce(data, '{}'::jsonb) || jsonb_build_object('foto_hardcopy', jsonb_build_object('oleh', v_oleh, 'waktu', now()))
                     else data - 'foto_hardcopy' end,
         diperbarui = now()
   where id = p.id returning * into p;
  insert into pengajuan_riwayat (pengajuan_id, status, oleh, tahap, catatan)
  values (p.id, p.status, v_oleh, 'pengajuan', case when p_terima then 'Foto hard copy diterima admin prodi.'
                                                    else 'Centang foto hard copy dibatalkan admin prodi.' end);
  return jsonb_build_object('foto_hardcopy', p.data -> 'foto_hardcopy');
end;
$$;

CREATE FUNCTION public.yudisium_kabar_antre(p_kunci text) RETURNS jsonb
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
begin
  if not mhs_kunci_sah(p_kunci) then raise exception 'Kunci layanan salah.'; end if;
  return (select coalesce(jsonb_agg(jsonb_build_object('id', p.id, 'nim', p.nim, 'nama', p.nama, 'email', p.email,
            'lengkap', p.status = 'disetujui',
            'periode', (select y.nama from yudisium_periode y where y.id::text = p.data ->> 'periode_id'),
            'ditolak', (select coalesce(jsonb_agg(jsonb_build_object('label', coalesce(y.label, b.jenis), 'catatan', b.periksa_catatan)
                          order by coalesce(y.urut, 100), b.id), '[]'::jsonb)
                          from pengajuan_berkas b left join yudisium_berkas y on y.kode = b.jenis
                         where b.pengajuan_id = p.id and b.periksa = 'ditolak'),
            'benar', (select count(*) from pengajuan_berkas b join yudisium_berkas y on y.kode = b.jenis
                       where b.pengajuan_id = p.id and b.periksa = 'benar' and y.wajib and y.aktif),
            'wajib', (select count(*) from yudisium_berkas y where y.wajib and y.aktif)) order by k.berubah), '[]'::jsonb)
    from (select * from yudisium_kabar k
           where k.berubah > coalesce(k.terkirim, '-infinity'::timestamptz)
             and (k.terkirim is null or k.terkirim <= now() - interval '1 hour')
           order by k.berubah limit 50) k
    join pengajuan_mahasiswa p on p.id = k.pengajuan_id
   where p.jenis = 'yudisium' and p.status in ('admin', 'disetujui'));
end;
$$;

CREATE FUNCTION public.yudisium_kabar_terkirim(p_kunci text, p_id bigint) RETURNS text
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
begin
  if not mhs_kunci_sah(p_kunci) then raise exception 'Kunci layanan salah.'; end if;
  update yudisium_kabar set terkirim = now() where pengajuan_id = p_id;
  return case when found then 'terkirim' else 'tidak' end;
end;
$$;

CREATE FUNCTION public.yudisium_lengkap(p_id bigint) RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  select not exists (select 1 from yudisium_berkas y where y.aktif and y.wajib
                       and not exists (select 1 from pengajuan_berkas b where b.pengajuan_id = p_id and b.jenis = y.kode
                                         and b.periksa = 'benar' and b.url is not null))
$$;

CREATE FUNCTION public.yudisium_periksa(p_berkas bigint, p_benar boolean, p_catatan text DEFAULT NULL::text) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare b pengajuan_berkas; p pengajuan_mahasiswa; v_cat text := nullif(btrim(coalesce(p_catatan, '')), ''); v_lengkap boolean;
        v_oleh text := coalesce((select nama from dosen where id = me()), 'admin prodi');
begin
  if not is_admin() then raise exception 'Berkas yudisium diperiksa admin prodi.'; end if;
  select * into b from pengajuan_berkas where id = p_berkas for update;
  if b.id is null then raise exception 'Berkas tidak ditemukan.'; end if;
  select * into p from pengajuan_mahasiswa where id = b.pengajuan_id for update;
  if p.jenis <> 'yudisium' then raise exception 'Bukan berkas yudisium.'; end if;
  if p.status not in ('admin', 'disetujui') then raise exception 'Pengajuan yudisium ini tidak sedang diperiksa.'; end if;
  if b.url is null then raise exception 'Berkas ini sudah dihapus.'; end if;
  if not coalesce(p_benar, false) and length(coalesce(v_cat, '')) < 5 then
    raise exception 'Tulis alasan berkas ditolak untuk mahasiswa (paling sedikit 5 huruf).'; end if;
  update pengajuan_berkas set periksa = case when p_benar then 'benar' else 'ditolak' end,
         periksa_catatan = case when p_benar then null else left(v_cat, 1000) end, diperiksa = now(), diperiksa_oleh = me()
   where id = b.id;
  v_lengkap := yudisium_lengkap(p.id);
  if v_lengkap and p.status = 'admin' then
    update pengajuan_mahasiswa set status = 'disetujui', diperbarui = now() where id = p.id;
    insert into pengajuan_riwayat (pengajuan_id, status, oleh, tahap, catatan)
    values (p.id, 'disetujui', v_oleh, 'pengajuan', 'Semua berkas wajib sudah diperiksa benar (lengkap).');
  elsif not v_lengkap and p.status = 'disetujui' then
    update pengajuan_mahasiswa set status = 'admin', diperbarui = now() where id = p.id;
    insert into pengajuan_riwayat (pengajuan_id, status, oleh, tahap, catatan)
    values (p.id, 'admin', v_oleh, 'pengajuan', left('Berkas ' || coalesce((select label from yudisium_berkas where kode = b.jenis), b.jenis)
      || ' ditolak sesudah lengkap: ' || coalesce(v_cat, ''), 2000));
  end if;
  if not p_benar or (v_lengkap and p.status = 'admin') then
    insert into yudisium_kabar (pengajuan_id, berubah) values (p.id, now())
    on conflict (pengajuan_id) do update set berubah = now();
  end if;
  return jsonb_build_object('lengkap', v_lengkap, 'status', (select status from pengajuan_mahasiswa where id = p.id));
end;
$$;

CREATE FUNCTION public.yudisium_periode_buka() RETURNS jsonb
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  select coalesce(jsonb_agg(jsonb_build_object('id', id, 'nama', nama, 'tutup', tutup) order by tutup, id), '[]'::jsonb)
    from yudisium_periode where aktif and tutup >= (now() at time zone 'Asia/Jakarta')::date
$$;

CREATE FUNCTION public.yudisium_pesan_tutup(p public.pengajuan_mahasiswa) RETURNS text
    LANGUAGE sql IMMUTABLE
    SET search_path TO 'public'
    AS $$
  select case when p.jenis = 'yudisium' and p.status = 'disetujui'
              then 'Berkas yudisium Anda sudah lengkap dan benar; tidak ada yang perlu diunggah lagi.'
              else 'Pengajuan sedang diperiksa; berkas tidak bisa diubah.' end
$$;

CREATE FUNCTION public.yudisium_pindah_periode(p_id bigint, p_periode bigint) RETURNS text
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare v_nama text;
begin
  if not is_admin() then raise exception 'Periode yudisium diatur admin prodi.'; end if;
  select nama into v_nama from yudisium_periode where id = p_periode and aktif;
  if v_nama is null then raise exception 'Periode yudisium tidak ditemukan atau tidak aktif.'; end if;
  update pengajuan_mahasiswa set data = coalesce(data, '{}'::jsonb) || jsonb_build_object('periode_id', p_periode), diperbarui = now()
   where id = p_id and jenis = 'yudisium';
  if not found then raise exception 'Pengajuan yudisium tidak ditemukan.'; end if;
  insert into pengajuan_riwayat (pengajuan_id, status, oleh, tahap, catatan)
  select id, status, coalesce((select nama from dosen where id = me()), 'admin prodi'), tahap, 'Dipindah ke periode ' || v_nama
    from pengajuan_mahasiswa where id = p_id;
  return 'dipindah';
end $$;

CREATE FUNCTION public.yudisium_salin_buang(p_salinan bigint) RETURNS text
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
begin
  if not is_admin() then raise exception 'Salinan berkas yudisium diatur admin prodi.'; end if;
  update yudisium_salinan set dibuang = now() where id = p_salinan and dibuang is null;
  return case when found then 'dibuang' else 'tidak' end;
end;
$$;

CREATE FUNCTION public.yudisium_salin_catat(p_periode bigint, p_berkas bigint, p_url text) RETURNS text
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $_$
declare y yudisium_periode; b pengajuan_berkas; v_folder text;
begin
  if not is_admin() then raise exception 'Salinan berkas yudisium dibuat admin prodi.'; end if;
  select * into y from yudisium_periode where id = p_periode;
  v_folder := yudisium_folder_id(y.folder_tujuan);
  if v_folder is null then raise exception 'Periode tanpa folder tujuan.'; end if;
  select * into b from pengajuan_berkas where id = p_berkas;
  if b.id is null or b.periksa is distinct from 'benar' then raise exception 'Hanya berkas yang sudah benar yang disalin.'; end if;
  if coalesce(p_url, '') !~ '^https://\S+$' then raise exception 'Alamat salinan tidak sah.'; end if;
  insert into yudisium_salinan (periode_id, pengajuan_id, berkas_id, jenis, folder_id, salinan_url, oleh)
  values (y.id, b.pengajuan_id, b.id, b.jenis, v_folder, p_url, me())
  on conflict (berkas_id, folder_id) where berkas_id is not null do nothing;
  return case when found then 'dicatat' else 'sudah' end;
end;
$_$;

CREATE FUNCTION public.yudisium_salin_daftar(p_periode bigint) RETURNS jsonb
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
declare y yudisium_periode; v_folder text;
begin
  if not is_admin() then raise exception 'Salinan berkas yudisium dibuat admin prodi.'; end if;
  select * into y from yudisium_periode where id = p_periode;
  if y.id is null then raise exception 'Periode yudisium tidak ditemukan.'; end if;
  v_folder := yudisium_folder_id(y.folder_tujuan);
  if v_folder is null then raise exception 'Isi tautan folder Google Drive fakultas untuk periode ini dulu.'; end if;
  return jsonb_build_object('folder_id', v_folder, 'folder', y.folder_tujuan,
    'berkas', (select coalesce(jsonb_agg(jsonb_build_object('id', b.id, 'url', b.url, 'tautan', b.tautan, 'nama', b.nama,
                 'jenis', b.jenis, 'label', coalesce(yb.label, b.jenis), 'urut', coalesce(yb.urut, 99),
                 'pengajuan_id', p.id, 'nim', p.nim, 'mahasiswa', p.nama) order by p.nim, coalesce(yb.urut, 99), b.id), '[]'::jsonb)
                 from pengajuan_berkas b join pengajuan_mahasiswa p on p.id = b.pengajuan_id
                 left join yudisium_berkas yb on yb.kode = b.jenis
                where p.jenis = 'yudisium' and p.data ->> 'periode_id' = y.id::text and p.status in ('admin', 'disetujui')
                  and b.periksa = 'benar' and b.url is not null
                  and not exists (select 1 from yudisium_salinan s where s.berkas_id = b.id and s.folder_id = v_folder)),
    'lama', (select coalesce(jsonb_agg(jsonb_build_object('id', s.id, 'url', s.salinan_url) order by s.id), '[]'::jsonb)
               from yudisium_salinan s
              where s.periode_id = y.id and s.folder_id = v_folder and s.dibuang is null
                and not exists (select 1 from pengajuan_berkas b where b.id = s.berkas_id and b.periksa = 'benar')),
    -- Nomor Bukti tambahan yang sudah dipakai per mahasiswa (nama berkas _2, _3, ...).
    'tambahan', (select coalesce(jsonb_object_agg(x.pengajuan_id::text, x.n), '{}'::jsonb)
                   from (select s.pengajuan_id, count(*) n from yudisium_salinan s
                          where s.periode_id = y.id and s.folder_id = v_folder and s.jenis = 'yud_bukti_tambahan'
                          group by s.pengajuan_id) x));
end;
$$;

CREATE FUNCTION public.yudisium_sesudah_unggah(p public.pengajuan_mahasiswa, p_jenis text, p_baru bigint) RETURNS void
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
begin
  if p.jenis <> 'yudisium' then return; end if;
  if p_jenis <> 'yud_bukti_tambahan' then
    with lama as (
      delete from pengajuan_berkas b
       where b.pengajuan_id = p.id and b.jenis = p_jenis and b.id <> p_baru and b.periksa is distinct from 'benar'
      returning b.url, b.tautan)
    insert into berkas_buang_antre (url, alasan)
    select url, 'yudisium #' || p.id || ' ' || p_jenis || ' diganti' from lama where url is not null and not tautan;
  end if;
  if p.status in ('draf', 'dikembalikan') then
    update pengajuan_mahasiswa set status = 'admin', diperbarui = now() where id = p.id;
    insert into pengajuan_riwayat (pengajuan_id, status, oleh, tahap, catatan)
    values (p.id, 'admin', 'mahasiswa', 'pengajuan', 'Berkas mulai diunggah; tiap berkas diperiksa admin prodi.');
  end if;
end;
$$;

CREATE TABLE public.agenda_tugas (
    id bigint NOT NULL,
    judul text NOT NULL,
    keterangan text,
    kelompok text DEFAULT 'lain'::text NOT NULL,
    mulai date NOT NULL,
    tenggat date,
    tautan text,
    status text DEFAULT 'terbuka'::text NOT NULL,
    ulang_tahun integer,
    asal_id bigint,
    oleh text,
    dibuat timestamp with time zone DEFAULT now() NOT NULL,
    diperbarui timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT agenda_tugas_check CHECK (((tenggat IS NULL) OR (tenggat >= mulai))),
    CONSTRAINT agenda_tugas_judul_check CHECK (((length(btrim(judul)) >= 3) AND (length(btrim(judul)) <= 200))),
    CONSTRAINT agenda_tugas_kelompok_check CHECK ((kelompok = ANY (ARRAY['survei'::text, 'akreditasi'::text, 'kurikulum'::text, 'lain'::text]))),
    CONSTRAINT agenda_tugas_keterangan_check CHECK (((keterangan IS NULL) OR (length(keterangan) <= 2000))),
    CONSTRAINT agenda_tugas_status_check CHECK ((status = ANY (ARRAY['terbuka'::text, 'selesai'::text, 'diabaikan'::text]))),
    CONSTRAINT agenda_tugas_tautan_check CHECK (((tautan IS NULL) OR (tautan ~* '^(https://\S+|[a-z0-9-]+\.html(\?\S*)?(#\S*)?)$'::text))),
    CONSTRAINT agenda_tugas_ulang_tahun_check CHECK (((ulang_tahun IS NULL) OR ((ulang_tahun >= 1) AND (ulang_tahun <= 5))))
);

ALTER TABLE public.agenda_tugas ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.agenda_tugas_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

CREATE TABLE public.ajuan_bkd (
    id bigint NOT NULL,
    bkd_id bigint NOT NULL,
    data jsonb NOT NULL,
    lama jsonb,
    alasan text NOT NULL,
    oleh uuid DEFAULT public.me() NOT NULL,
    status text DEFAULT 'menunggu'::text NOT NULL,
    catatan_admin text,
    dibuat_pada timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT ajuan_bkd_status_check CHECK ((status = ANY (ARRAY['menunggu'::text, 'ditolak'::text])))
);

ALTER TABLE public.ajuan_bkd ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.ajuan_bkd_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

CREATE TABLE public.ajuan_hapus (
    id bigint NOT NULL,
    karya_id uuid NOT NULL,
    alasan text NOT NULL,
    oleh uuid DEFAULT public.me(),
    dibuat timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT ajuan_hapus_alasan_check CHECK ((length(TRIM(BOTH FROM alasan)) > 0))
);

ALTER TABLE public.ajuan_hapus ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.ajuan_hapus_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

CREATE TABLE public.ajuan_prestasi (
    id bigint NOT NULL,
    prestasi_id bigint NOT NULL,
    hapus boolean DEFAULT false NOT NULL,
    data jsonb,
    lama jsonb,
    alasan text NOT NULL,
    oleh uuid DEFAULT public.me() NOT NULL,
    status text DEFAULT 'menunggu'::text NOT NULL,
    catatan_admin text,
    dibuat_pada timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT ajuan_prestasi_check CHECK ((hapus OR (data IS NOT NULL))),
    CONSTRAINT ajuan_prestasi_status_check CHECK ((status = ANY (ARRAY['menunggu'::text, 'ditolak'::text])))
);

ALTER TABLE public.ajuan_prestasi ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.ajuan_prestasi_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

CREATE TABLE public.ajuan_ubah (
    id bigint NOT NULL,
    jenis text NOT NULL,
    karya_id uuid,
    dosen_id uuid,
    data jsonb NOT NULL,
    lama jsonb,
    alasan text,
    oleh uuid DEFAULT public.me() NOT NULL,
    status text DEFAULT 'menunggu'::text NOT NULL,
    catatan_admin text,
    dibuat_pada timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT ajuan_ubah_check CHECK ((((jenis = 'karya'::text) AND (karya_id IS NOT NULL) AND (dosen_id IS NULL)) OR ((jenis = 'profil'::text) AND (dosen_id IS NOT NULL) AND (karya_id IS NULL)))),
    CONSTRAINT ajuan_ubah_jenis_check CHECK ((jenis = ANY (ARRAY['karya'::text, 'profil'::text]))),
    CONSTRAINT ajuan_ubah_status_check CHECK ((status = ANY (ARRAY['menunggu'::text, 'ditolak'::text])))
);

ALTER TABLE public.ajuan_ubah ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.ajuan_ubah_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

CREATE TABLE public.ami_temuan (
    id bigint NOT NULL,
    siklus text,
    tahun_ts integer NOT NULL,
    tanggal_audit date,
    kode text,
    standar text,
    butir smallint,
    kategori text NOT NULL,
    uraian text NOT NULL,
    akar_masalah text,
    rencana text,
    pihak text,
    pj_nama text,
    pj_email text,
    tenggat date,
    status text DEFAULT 'terbuka'::text NOT NULL,
    tanggal_selesai date,
    verifikasi text,
    oleh text,
    diperbarui timestamp with time zone DEFAULT now() NOT NULL,
    standar_id bigint,
    CONSTRAINT ami_temuan_butir_rentang CHECK (((butir IS NULL) OR ((butir >= 1) AND (butir <= 999)))),
    CONSTRAINT ami_temuan_kategori_check CHECK ((kategori = ANY (ARRAY['observasi'::text, 'kts_minor'::text, 'kts_mayor'::text, 'peluang'::text]))),
    CONSTRAINT ami_temuan_kode_check CHECK ((length(kode) <= 30)),
    CONSTRAINT ami_temuan_pihak_check CHECK ((pihak = ANY (ARRAY['U'::text, 'F'::text, 'P'::text, 'S'::text, 'D'::text]))),
    CONSTRAINT ami_temuan_pj_email_check CHECK (((pj_email IS NULL) OR (pj_email ~* '^[^@\s]+@[^@\s]+\.[^@\s]+$'::text))),
    CONSTRAINT ami_temuan_siklus_check CHECK ((length(siklus) <= 120)),
    CONSTRAINT ami_temuan_status_check CHECK ((status = ANY (ARRAY['terbuka'::text, 'proses'::text, 'selesai'::text, 'ditutup'::text]))),
    CONSTRAINT ami_temuan_tahun_ts_check CHECK (((tahun_ts >= 2000) AND (tahun_ts <= 2100)))
);

ALTER TABLE public.ami_temuan ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.ami_temuan_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

CREATE TABLE public.asisten_lamaran (
    id bigint NOT NULL,
    rekrutmen_id bigint NOT NULL,
    nim text NOT NULL,
    nama text NOT NULL,
    email text NOT NULL,
    ipk numeric(3,2),
    nilai_mk text,
    motivasi text NOT NULL,
    pengalaman text,
    kode text,
    status text DEFAULT 'masuk'::text NOT NULL,
    catatan text,
    dikirim timestamp with time zone DEFAULT now() NOT NULL,
    diputuskan timestamp with time zone,
    oleh text,
    CONSTRAINT asisten_lamaran_catatan_check CHECK (((catatan IS NULL) OR (length(catatan) <= 1000))),
    CONSTRAINT asisten_lamaran_email_check CHECK (((email ~ '^[^@\s]+@[^@\s]+\.[^@\s]+$'::text) AND (length(email) <= 200))),
    CONSTRAINT asisten_lamaran_ipk_check CHECK (((ipk IS NULL) OR ((ipk >= (0)::numeric) AND (ipk <= (4)::numeric)))),
    CONSTRAINT asisten_lamaran_motivasi_check CHECK (((length(btrim(motivasi)) >= 20) AND (length(btrim(motivasi)) <= 2000))),
    CONSTRAINT asisten_lamaran_nama_check CHECK (((length(btrim(nama)) >= 2) AND (length(btrim(nama)) <= 120))),
    CONSTRAINT asisten_lamaran_nilai_mk_check CHECK (((nilai_mk IS NULL) OR (length(nilai_mk) <= 20))),
    CONSTRAINT asisten_lamaran_nim_check CHECK ((nim ~ '^[0-9]{6,15}$'::text)),
    CONSTRAINT asisten_lamaran_pengalaman_check CHECK (((pengalaman IS NULL) OR (length(pengalaman) <= 2000))),
    CONSTRAINT asisten_lamaran_status_check CHECK ((status = ANY (ARRAY['masuk'::text, 'diterima'::text, 'ditolak'::text, 'mundur'::text])))
);

ALTER TABLE public.asisten_lamaran ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.asisten_lamaran_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

CREATE TABLE public.asisten_rekrutmen (
    id bigint NOT NULL,
    judul text NOT NULL,
    jenis text DEFAULT 'praktikum'::text NOT NULL,
    laboratorium_id bigint,
    kurikulum text,
    kode_mk text,
    tahun_akademik text NOT NULL,
    semester text NOT NULL,
    kuota integer DEFAULT 1 NOT NULL,
    ipk_min numeric(3,2),
    syarat text,
    buka date NOT NULL,
    tutup date NOT NULL,
    status text DEFAULT 'draf'::text NOT NULL,
    pj_dosen_id uuid,
    sk_surat_id bigint,
    oleh text,
    diperbarui timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT asisten_rekrutmen_check CHECK ((tutup >= buka)),
    CONSTRAINT asisten_rekrutmen_check1 CHECK (((jenis <> 'praktikum'::text) OR (laboratorium_id IS NOT NULL))),
    CONSTRAINT asisten_rekrutmen_check2 CHECK (((jenis <> 'mk'::text) OR ((kurikulum IS NOT NULL) AND (kode_mk IS NOT NULL)))),
    CONSTRAINT asisten_rekrutmen_ipk_min_check CHECK (((ipk_min IS NULL) OR ((ipk_min >= (0)::numeric) AND (ipk_min <= (4)::numeric)))),
    CONSTRAINT asisten_rekrutmen_jenis_check CHECK ((jenis = ANY (ARRAY['praktikum'::text, 'mk'::text]))),
    CONSTRAINT asisten_rekrutmen_judul_check CHECK (((length(btrim(judul)) >= 3) AND (length(btrim(judul)) <= 200))),
    CONSTRAINT asisten_rekrutmen_kuota_check CHECK (((kuota >= 1) AND (kuota <= 100))),
    CONSTRAINT asisten_rekrutmen_semester_check CHECK ((semester = ANY (ARRAY['Ganjil'::text, 'Genap'::text, 'Pendek'::text]))),
    CONSTRAINT asisten_rekrutmen_status_check CHECK ((status = ANY (ARRAY['draf'::text, 'buka'::text, 'tutup'::text, 'selesai'::text]))),
    CONSTRAINT asisten_rekrutmen_syarat_check CHECK (((syarat IS NULL) OR (length(syarat) <= 3000))),
    CONSTRAINT asisten_rekrutmen_tahun_akademik_check CHECK ((tahun_akademik ~ '^\d{4}/\d{4}$'::text))
);

ALTER TABLE public.asisten_rekrutmen ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.asisten_rekrutmen_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

CREATE TABLE public.berhalangan_konfirmasi (
    dosen_id uuid NOT NULL,
    tahun_akademik text NOT NULL,
    semester text NOT NULL,
    dikonfirmasi_pada timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT berhalangan_konfirmasi_semester_check CHECK ((semester = ANY (ARRAY['Ganjil'::text, 'Genap'::text]))),
    CONSTRAINT berhalangan_konfirmasi_tahun_akademik_check CHECK ((tahun_akademik ~ '^\d{4}/\d{4}$'::text))
);

CREATE TABLE public.berkas_buang_antre (
    id bigint NOT NULL,
    url text NOT NULL,
    alasan text DEFAULT ''::text NOT NULL,
    dibuat timestamp with time zone DEFAULT now() NOT NULL
);

ALTER TABLE public.berkas_buang_antre ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.berkas_buang_antre_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

CREATE TABLE public.butir_bukti (
    id bigint NOT NULL,
    butir smallint NOT NULL,
    jenis_dokumen text,
    dokumen_id bigint,
    judul text DEFAULT ''::text NOT NULL,
    url text,
    oleh text,
    dibuat timestamp with time zone DEFAULT now() NOT NULL,
    sha256 text,
    unsur smallint,
    CONSTRAINT butir_bukti_butir_rentang CHECK (((butir >= 1) AND (butir <= 999))),
    CONSTRAINT butir_bukti_jenis_dokumen_check CHECK ((jenis_dokumen ~ '^[a-z0-9_]{2,40}$'::text)),
    CONSTRAINT butir_bukti_satu_sumber CHECK ((((((jenis_dokumen IS NOT NULL))::integer + ((dokumen_id IS NOT NULL))::integer) + ((url IS NOT NULL))::integer) = 1)),
    CONSTRAINT butir_bukti_sha256_check CHECK (((sha256 IS NULL) OR (sha256 ~ '^[0-9a-f]{64}$'::text))),
    CONSTRAINT butir_bukti_unsur_check CHECK (((unsur IS NULL) OR ((unsur >= 1) AND (unsur <= 30)))),
    CONSTRAINT butir_bukti_url_check CHECK ((url ~* '^https?://[^ ]+$'::text))
);

ALTER TABLE public.butir_bukti ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.butir_bukti_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

CREATE TABLE public.cpl_berkas (
    id bigint NOT NULL,
    kelas_id bigint NOT NULL,
    url text NOT NULL,
    nama_berkas text,
    ukuran integer,
    sha256 text,
    diunggah timestamp with time zone DEFAULT now() NOT NULL,
    oleh text,
    CONSTRAINT cpl_berkas_nama_berkas_check CHECK ((length(nama_berkas) <= 200)),
    CONSTRAINT cpl_berkas_sha256_check CHECK (((sha256 IS NULL) OR (sha256 ~ '^[0-9a-f]{64}$'::text))),
    CONSTRAINT cpl_berkas_ukuran_check CHECK ((ukuran >= 0)),
    CONSTRAINT cpl_berkas_url_check CHECK ((url ~* '^https://\S+$'::text))
);

ALTER TABLE public.cpl_berkas ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.cpl_berkas_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

CREATE TABLE public.cpl_kelas (
    id bigint NOT NULL,
    tahun_akademik text NOT NULL,
    semester text NOT NULL,
    kode_mk text NOT NULL,
    nama_mk text,
    kelas text NOT NULL,
    dosen_email text NOT NULL,
    oleh text,
    dibuat timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT cpl_kelas_dosen_email_check CHECK ((dosen_email ~* '^[^@\s]+@[^@\s]+\.[^@\s]+$'::text)),
    CONSTRAINT cpl_kelas_kelas_check CHECK (((length(kelas) >= 1) AND (length(kelas) <= 10))),
    CONSTRAINT cpl_kelas_kode_mk_check CHECK (((length(kode_mk) >= 1) AND (length(kode_mk) <= 20))),
    CONSTRAINT cpl_kelas_nama_mk_check CHECK ((length(nama_mk) <= 150)),
    CONSTRAINT cpl_kelas_semester_check CHECK ((semester = ANY (ARRAY['Ganjil'::text, 'Genap'::text, 'Pendek'::text]))),
    CONSTRAINT cpl_kelas_tahun_akademik_check CHECK ((tahun_akademik ~ '^\d{4}/\d{4}$'::text))
);

ALTER TABLE public.cpl_kelas ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.cpl_kelas_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

CREATE TABLE public.cpl_ringkasan (
    id bigint NOT NULL,
    dibuat timestamp with time zone,
    diunggah timestamp with time zone DEFAULT now() NOT NULL,
    data jsonb NOT NULL,
    catatan text,
    oleh text,
    CONSTRAINT cpl_ringkasan_catatan_check CHECK ((length(catatan) <= 200)),
    CONSTRAINT cpl_ringkasan_data_check CHECK (((jsonb_typeof(data) = 'object'::text) AND ((data ->> 'versi'::text) = '1'::text) AND (pg_column_size(data) <= 5000000)))
);

ALTER TABLE public.cpl_ringkasan ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.cpl_ringkasan_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

CREATE TABLE public.dokumen (
    id bigint NOT NULL,
    jenis text NOT NULL,
    tahun integer NOT NULL,
    judul text DEFAULT ''::text NOT NULL,
    url text NOT NULL,
    folder_url text,
    nama_berkas text,
    butir text[] DEFAULT '{}'::text[] NOT NULL,
    diunggah_oleh text,
    diperbarui timestamp with time zone DEFAULT now() NOT NULL,
    nomor text,
    tanggal date,
    sha256 text,
    berlaku_sampai date,
    untuk_mahasiswa boolean DEFAULT false NOT NULL,
    CONSTRAINT dokumen_berlaku_check CHECK (((berlaku_sampai IS NULL) OR (tanggal IS NULL) OR (berlaku_sampai >= tanggal))),
    CONSTRAINT dokumen_jenis_check CHECK ((jenis ~ '^[a-z0-9_]{2,40}$'::text)),
    CONSTRAINT dokumen_sha256_check CHECK (((sha256 IS NULL) OR (sha256 ~ '^[0-9a-f]{64}$'::text))),
    CONSTRAINT dokumen_tahun_check CHECK (((tahun >= 1990) AND (tahun <= 2100))),
    CONSTRAINT dokumen_url_check CHECK ((url ~* '^https?://'::text))
);

COMMENT ON TABLE public.dokumen IS 'Dokumen bukti bernama; jenis di site/rencana-bukti.js. Unik (jenis, tahun, judul).';

ALTER TABLE public.dokumen ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.dokumen_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

CREATE TABLE public.dosen_ampu_ts (
    dosen_id uuid NOT NULL,
    tahun_akademik text NOT NULL,
    oleh text,
    dibuat timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT dosen_ampu_ts_tahun_akademik_check CHECK ((tahun_akademik ~ '^\d{4}/\d{4}$'::text))
);

CREATE TABLE public.dosen_berhalangan (
    id bigint NOT NULL,
    dosen_id uuid NOT NULL,
    tahun_akademik text NOT NULL,
    semester text NOT NULL,
    hari smallint NOT NULL,
    slot_id bigint NOT NULL,
    jenis text DEFAULT 'lainnya'::text NOT NULL,
    alasan text,
    diperbarui timestamp with time zone DEFAULT now() NOT NULL,
    diisi_oleh uuid,
    CONSTRAINT dosen_berhalangan_alasan_check CHECK (((alasan IS NULL) OR (length(alasan) <= 200))),
    CONSTRAINT dosen_berhalangan_hari_check CHECK (((hari >= 1) AND (hari <= 7))),
    CONSTRAINT dosen_berhalangan_jenis_check CHECK ((jenis = ANY (ARRAY['prodi_lain'::text, 'institusi'::text, 'luar'::text, 'lainnya'::text]))),
    CONSTRAINT dosen_berhalangan_semester_check CHECK ((semester = ANY (ARRAY['Ganjil'::text, 'Genap'::text]))),
    CONSTRAINT dosen_berhalangan_tahun_akademik_check CHECK ((tahun_akademik ~ '^\d{4}/\d{4}$'::text))
);

ALTER TABLE public.dosen_berhalangan ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.dosen_berhalangan_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

CREATE TABLE public.dosen_berhalangan_rentang (
    id bigint NOT NULL,
    dosen_id uuid NOT NULL,
    mulai date NOT NULL,
    selesai date NOT NULL,
    hari smallint[],
    slot_ids bigint[],
    jenis text DEFAULT 'lainnya'::text NOT NULL,
    alasan text,
    diperbarui timestamp with time zone DEFAULT now() NOT NULL,
    diisi_oleh uuid,
    CONSTRAINT dosen_berhalangan_rentang_alasan_check CHECK (((alasan IS NULL) OR (length(alasan) <= 200))),
    CONSTRAINT dosen_berhalangan_rentang_check CHECK (((selesai >= mulai) AND ((selesai - mulai) <= 366))),
    CONSTRAINT dosen_berhalangan_rentang_hari_check CHECK (((hari IS NULL) OR ((cardinality(hari) >= 1) AND (cardinality(hari) <= 7)))),
    CONSTRAINT dosen_berhalangan_rentang_hari_check1 CHECK (((hari IS NULL) OR ((1 <= ALL (hari)) AND (7 >= ALL (hari))))),
    CONSTRAINT dosen_berhalangan_rentang_jenis_check CHECK ((jenis = ANY (ARRAY['prodi_lain'::text, 'institusi'::text, 'luar'::text, 'lainnya'::text]))),
    CONSTRAINT dosen_berhalangan_rentang_slot_ids_check CHECK (((slot_ids IS NULL) OR ((cardinality(slot_ids) >= 1) AND (cardinality(slot_ids) <= 30))))
);

ALTER TABLE public.dosen_berhalangan_rentang ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.dosen_berhalangan_rentang_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

CREATE TABLE public.dosen_berhalangan_tgl (
    id bigint NOT NULL,
    dosen_id uuid NOT NULL,
    tanggal date NOT NULL,
    slot_id bigint,
    jenis text DEFAULT 'lainnya'::text NOT NULL,
    alasan text,
    diperbarui timestamp with time zone DEFAULT now() NOT NULL,
    diisi_oleh uuid,
    CONSTRAINT dosen_berhalangan_tgl_alasan_check CHECK (((alasan IS NULL) OR (length(alasan) <= 200))),
    CONSTRAINT dosen_berhalangan_tgl_jenis_check CHECK ((jenis = ANY (ARRAY['prodi_lain'::text, 'institusi'::text, 'luar'::text, 'lainnya'::text])))
);

ALTER TABLE public.dosen_berhalangan_tgl ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.dosen_berhalangan_tgl_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

CREATE TABLE public.evaluasi_mk (
    id bigint NOT NULL,
    tahun_akademik text NOT NULL,
    semester text NOT NULL,
    kode_mk text NOT NULL,
    nama_mk text,
    dosen_id uuid NOT NULL,
    edom numeric(3,2),
    edom_responden integer,
    rps_sesuai text,
    rps_catatan text,
    metode_catatan text,
    oleh text,
    diperbarui timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT evaluasi_mk_edom_check CHECK (((edom >= (0)::numeric) AND (edom <= (4)::numeric))),
    CONSTRAINT evaluasi_mk_edom_responden_check CHECK ((edom_responden >= 0)),
    CONSTRAINT evaluasi_mk_kode_mk_check CHECK (((length(kode_mk) >= 1) AND (length(kode_mk) <= 20))),
    CONSTRAINT evaluasi_mk_metode_catatan_check CHECK (((metode_catatan IS NULL) OR (length(metode_catatan) <= 2000))),
    CONSTRAINT evaluasi_mk_nama_mk_check CHECK (((nama_mk IS NULL) OR (length(nama_mk) <= 150))),
    CONSTRAINT evaluasi_mk_rps_catatan_check CHECK (((rps_catatan IS NULL) OR (length(rps_catatan) <= 2000))),
    CONSTRAINT evaluasi_mk_rps_sesuai_check CHECK ((rps_sesuai = ANY (ARRAY['sesuai'::text, 'sebagian'::text, 'tidak'::text]))),
    CONSTRAINT evaluasi_mk_semester_check CHECK ((semester = ANY (ARRAY['Ganjil'::text, 'Genap'::text]))),
    CONSTRAINT evaluasi_mk_tahun_akademik_check CHECK ((tahun_akademik ~ '^\d{4}/\d{4}$'::text))
);

ALTER TABLE public.evaluasi_mk ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.evaluasi_mk_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

CREATE TABLE public.evaluasi_tindak (
    id bigint NOT NULL,
    evaluasi_id bigint NOT NULL,
    masalah text NOT NULL,
    penyebab text,
    rencana text NOT NULL,
    pj_id uuid,
    tenggat date,
    status text DEFAULT 'terbuka'::text NOT NULL,
    hasil text,
    tanggal_selesai date,
    standar_id bigint,
    oleh text,
    diperbarui timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT evaluasi_tindak_check CHECK (((status <> 'selesai'::text) OR ((tanggal_selesai IS NOT NULL) AND (hasil IS NOT NULL)))),
    CONSTRAINT evaluasi_tindak_hasil_check CHECK (((hasil IS NULL) OR (length(hasil) <= 2000))),
    CONSTRAINT evaluasi_tindak_masalah_check CHECK (((length(masalah) >= 1) AND (length(masalah) <= 2000))),
    CONSTRAINT evaluasi_tindak_penyebab_check CHECK (((penyebab IS NULL) OR (length(penyebab) <= 2000))),
    CONSTRAINT evaluasi_tindak_rencana_check CHECK (((length(rencana) >= 1) AND (length(rencana) <= 2000))),
    CONSTRAINT evaluasi_tindak_status_check CHECK ((status = ANY (ARRAY['terbuka'::text, 'proses'::text, 'selesai'::text])))
);

ALTER TABLE public.evaluasi_tindak ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.evaluasi_tindak_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

ALTER TABLE public.galat_halaman ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.galat_halaman_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

CREATE TABLE public.hari_libur (
    tanggal date NOT NULL,
    nama text NOT NULL,
    jenis text DEFAULT 'nasional'::text NOT NULL,
    oleh text,
    dibuat_pada timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT hari_libur_jenis_check CHECK ((jenis = ANY (ARRAY['nasional'::text, 'cuti_bersama'::text, 'kampus'::text]))),
    CONSTRAINT hari_libur_nama_check CHECK (((char_length(btrim(nama)) >= 2) AND (char_length(btrim(nama)) <= 200)))
);

CREATE TABLE public.hibah_ajuan (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    panggilan_id bigint,
    kategori text NOT NULL,
    judul text NOT NULL,
    skema_kode text,
    nama_pemberi_dana text,
    tahun_usulan integer NOT NULL,
    tenggat_ajuan date,
    tanggal_ajuan date,
    status text DEFAULT 'rencana'::text NOT NULL,
    dana_usulan numeric(14,0),
    dana_disetujui numeric(14,0),
    tahun_mulai integer,
    tenggat_kemajuan date,
    kemajuan_selesai date,
    tenggat_akhir date,
    akhir_selesai date,
    anggota_luar text,
    catatan text,
    karya_id uuid,
    dibuat_oleh uuid NOT NULL,
    dibuat timestamp with time zone DEFAULT now() NOT NULL,
    diperbarui timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT hibah_ajuan_dana_disetujui_check CHECK (((dana_disetujui IS NULL) OR (dana_disetujui >= (0)::numeric))),
    CONSTRAINT hibah_ajuan_dana_usulan_check CHECK (((dana_usulan IS NULL) OR (dana_usulan >= (0)::numeric))),
    CONSTRAINT hibah_ajuan_judul_check CHECK ((length(judul) <= 500)),
    CONSTRAINT hibah_ajuan_kategori_check CHECK ((kategori = ANY (ARRAY['penelitian'::text, 'pkm'::text]))),
    CONSTRAINT hibah_ajuan_status_check CHECK ((status = ANY (ARRAY['rencana'::text, 'diajukan'::text, 'didanai'::text, 'ditolak'::text, 'batal'::text]))),
    CONSTRAINT hibah_ajuan_tahun_mulai_check CHECK (((tahun_mulai >= 2000) AND (tahun_mulai <= 2100))),
    CONSTRAINT hibah_ajuan_tahun_usulan_check CHECK (((tahun_usulan >= 2000) AND (tahun_usulan <= 2100)))
);

CREATE TABLE public.hibah_panggilan (
    id bigint NOT NULL,
    judul text NOT NULL,
    penyelenggara text,
    kategori text DEFAULT 'keduanya'::text NOT NULL,
    skema_kode text,
    tenggat date,
    tautan text,
    keterangan text,
    diumumkan timestamp with time zone,
    oleh text,
    dibuat timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT hibah_panggilan_judul_check CHECK ((length(judul) <= 300)),
    CONSTRAINT hibah_panggilan_kategori_check CHECK ((kategori = ANY (ARRAY['penelitian'::text, 'pkm'::text, 'keduanya'::text]))),
    CONSTRAINT hibah_panggilan_penyelenggara_check CHECK ((length(penyelenggara) <= 200)),
    CONSTRAINT hibah_panggilan_tautan_check CHECK (((tautan IS NULL) OR (tautan ~* '^https?://'::text)))
);

ALTER TABLE public.hibah_panggilan ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.hibah_panggilan_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

CREATE TABLE public.hibah_tim (
    ajuan_id uuid NOT NULL,
    dosen_id uuid NOT NULL,
    peran text DEFAULT 'anggota'::text NOT NULL,
    CONSTRAINT hibah_tim_peran_check CHECK ((peran = ANY (ARRAY['ketua'::text, 'anggota'::text])))
);

CREATE TABLE public.insentif_pengajuan (
    id bigint NOT NULL,
    judul text NOT NULL,
    tanggal date DEFAULT ((now() AT TIME ZONE 'Asia/Jakarta'::text))::date NOT NULL,
    catatan text,
    dibuat_oleh uuid DEFAULT public.me(),
    dibuat timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT insentif_pengajuan_catatan_check CHECK (((catatan IS NULL) OR (length(catatan) <= 2000))),
    CONSTRAINT insentif_pengajuan_judul_check CHECK (((length(btrim(judul)) >= 3) AND (length(btrim(judul)) <= 200)))
);

ALTER TABLE public.insentif_pengajuan ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.insentif_pengajuan_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

CREATE TABLE public.insentif_publikasi (
    id bigint NOT NULL,
    karya_id uuid NOT NULL,
    pengklaim_id uuid NOT NULL,
    status text DEFAULT 'diklaim'::text NOT NULL,
    catatan text,
    pengajuan_id bigint,
    diklaim_pada timestamp with time zone DEFAULT now() NOT NULL,
    diperbarui timestamp with time zone DEFAULT now() NOT NULL,
    oleh uuid,
    formulir jsonb DEFAULT '{}'::jsonb NOT NULL,
    CONSTRAINT insentif_pengajuan_status_check CHECK (((status = ANY (ARRAY['diajukan'::text, 'disetujui'::text, 'ditolak'::text, 'cair'::text])) = (pengajuan_id IS NOT NULL))),
    CONSTRAINT insentif_publikasi_catatan_check CHECK (((catatan IS NULL) OR (length(catatan) <= 2000))),
    CONSTRAINT insentif_publikasi_formulir_objek CHECK (((jsonb_typeof(formulir) = 'object'::text) AND (length((formulir)::text) <= 8000))),
    CONSTRAINT insentif_publikasi_status_check CHECK ((status = ANY (ARRAY['diklaim'::text, 'dikembalikan'::text, 'siap'::text, 'diajukan'::text, 'disetujui'::text, 'ditolak'::text, 'cair'::text])))
);

ALTER TABLE public.insentif_publikasi ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.insentif_publikasi_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

CREATE TABLE public.jadwal_hari (
    hari smallint NOT NULL,
    CONSTRAINT jadwal_hari_hari_check CHECK (((hari >= 1) AND (hari <= 7)))
);

CREATE TABLE public.jadwal_kuliah (
    kelas_id bigint NOT NULL,
    hari smallint NOT NULL,
    mulai time without time zone NOT NULL,
    selesai time without time zone NOT NULL,
    ruang text,
    kunci boolean DEFAULT false NOT NULL,
    oleh text,
    diperbarui timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT jadwal_kuliah_check CHECK ((selesai > mulai)),
    CONSTRAINT jadwal_kuliah_hari_check CHECK (((hari >= 1) AND (hari <= 7))),
    CONSTRAINT jadwal_kuliah_ruang_check CHECK (((ruang IS NULL) OR ((length(btrim(ruang)) >= 1) AND (length(btrim(ruang)) <= 60))))
);

CREATE TABLE public.jadwal_kuliah_sah (
    tahun_akademik text NOT NULL,
    semester text NOT NULL,
    sah_oleh text,
    sah_pada timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT jadwal_kuliah_sah_semester_check CHECK ((semester = ANY (ARRAY['Ganjil'::text, 'Genap'::text]))),
    CONSTRAINT jadwal_kuliah_sah_tahun_akademik_check CHECK ((tahun_akademik ~ '^\d{4}/\d{4}$'::text))
);

CREATE TABLE public.jadwal_slot (
    id bigint NOT NULL,
    urutan integer DEFAULT 0 NOT NULL,
    label text NOT NULL,
    mulai time without time zone NOT NULL,
    selesai time without time zone NOT NULL,
    aktif boolean DEFAULT true NOT NULL,
    CONSTRAINT jadwal_slot_check CHECK ((selesai > mulai)),
    CONSTRAINT jadwal_slot_label_check CHECK (((length(btrim(label)) >= 1) AND (length(btrim(label)) <= 40)))
);

ALTER TABLE public.jadwal_slot ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.jadwal_slot_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

ALTER TABLE public.jadwal_ta ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.jadwal_ta_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

CREATE TABLE public.jejak (
    id bigint NOT NULL,
    waktu timestamp with time zone DEFAULT now() NOT NULL,
    tabel text NOT NULL,
    baris text,
    aksi text NOT NULL,
    oleh text NOT NULL,
    ubah jsonb,
    isi jsonb,
    CONSTRAINT jejak_aksi_check CHECK ((aksi = ANY (ARRAY['tambah'::text, 'ubah'::text, 'hapus'::text])))
);

ALTER TABLE public.jejak ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.jejak_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

CREATE TABLE public.kabar_kegiatan (
    id bigint NOT NULL,
    judul text NOT NULL,
    tanggal date NOT NULL,
    jenis text DEFAULT 'lainnya'::text NOT NULL,
    tempat text,
    ringkasan text NOT NULL,
    tautan text,
    foto text[] DEFAULT '{}'::text[] NOT NULL,
    status text DEFAULT 'diajukan'::text NOT NULL,
    catatan text,
    dilaporkan_oleh uuid DEFAULT public.me(),
    oleh text,
    dibuat timestamp with time zone DEFAULT now() NOT NULL,
    diperbarui timestamp with time zone DEFAULT now() NOT NULL,
    keterkaitan text[] DEFAULT '{}'::text[] NOT NULL,
    mata_kuliah text[] DEFAULT '{}'::text[] NOT NULL,
    narasumber text,
    kerjasama_id bigint,
    jumlah_mahasiswa integer,
    bukti text[] DEFAULT '{}'::text[] NOT NULL,
    tampil_publik boolean DEFAULT true NOT NULL,
    CONSTRAINT kabar_kegiatan_akreditasi_check CHECK (((keterkaitan <@ ARRAY['suasana_akademik'::text, 'pembelajaran'::text, 'kerja_sama'::text, 'pemangku'::text]) AND (cardinality(mata_kuliah) <= 10) AND ((narasumber IS NULL) OR (length(narasumber) <= 300)) AND ((jumlah_mahasiswa IS NULL) OR ((jumlah_mahasiswa >= 0) AND (jumlah_mahasiswa <= 5000))) AND (cardinality(bukti) <= 10))),
    CONSTRAINT kabar_kegiatan_catatan_check CHECK (((catatan IS NULL) OR (length(catatan) <= 1000))),
    CONSTRAINT kabar_kegiatan_foto_check CHECK ((cardinality(foto) <= 6)),
    CONSTRAINT kabar_kegiatan_jenis_check CHECK ((jenis = ANY (ARRAY['kuliah_tamu'::text, 'kunjungan_lapangan'::text, 'seminar'::text, 'penelitian'::text, 'pengabdian'::text, 'kerja_praktik'::text, 'kompetisi'::text, 'kerja_sama'::text, 'lainnya'::text]))),
    CONSTRAINT kabar_kegiatan_judul_check CHECK (((length(btrim(judul)) >= 3) AND (length(btrim(judul)) <= 200))),
    CONSTRAINT kabar_kegiatan_ringkasan_check CHECK (((length(btrim(ringkasan)) >= 20) AND (length(btrim(ringkasan)) <= 1200))),
    CONSTRAINT kabar_kegiatan_status_check CHECK ((status = ANY (ARRAY['diajukan'::text, 'terbit'::text, 'ditolak'::text]))),
    CONSTRAINT kabar_kegiatan_tautan_check CHECK (((tautan IS NULL) OR (tautan ~* '^https?://\S+$'::text))),
    CONSTRAINT kabar_kegiatan_tempat_check CHECK (((tempat IS NULL) OR (length(tempat) <= 200)))
);

ALTER TABLE public.kabar_kegiatan ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.kabar_kegiatan_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

CREATE TABLE public.kalender_akademik (
    id bigint NOT NULL,
    semester text NOT NULL,
    kegiatan text NOT NULL,
    kategori text DEFAULT 'lainnya'::text NOT NULL,
    mulai date NOT NULL,
    selesai date,
    catatan text,
    tampil boolean DEFAULT true NOT NULL,
    oleh text,
    diperbarui timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT kalender_akademik_catatan_check CHECK (((catatan IS NULL) OR (length(catatan) <= 300))),
    CONSTRAINT kalender_akademik_check CHECK (((selesai IS NULL) OR (selesai >= mulai))),
    CONSTRAINT kalender_akademik_kategori_check CHECK ((kategori = ANY (ARRAY['registrasi'::text, 'perkuliahan'::text, 'ujian'::text, 'tugas_akhir'::text, 'kerja_praktik'::text, 'yudisium'::text, 'libur'::text, 'lainnya'::text]))),
    CONSTRAINT kalender_akademik_kegiatan_check CHECK (((length(btrim(kegiatan)) >= 3) AND (length(btrim(kegiatan)) <= 160))),
    CONSTRAINT kalender_akademik_semester_check CHECK (((length(btrim(semester)) >= 3) AND (length(btrim(semester)) <= 40)))
);

ALTER TABLE public.kalender_akademik ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.kalender_akademik_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

CREATE TABLE public.karya (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    kategori text NOT NULL,
    judul text NOT NULL,
    tahun integer NOT NULL,
    jenis text,
    nama_terbitan text,
    kategori_pub_kode text,
    indeksasi text,
    doi text,
    url text,
    skema_kode text,
    nama_pemberi_dana text,
    besaran_dana numeric(14,0),
    mitra_institusi text,
    mitra_negara text,
    tingkat text,
    sumber_dana text,
    keterangan text,
    bukti_path text,
    status text DEFAULT 'diajukan'::text NOT NULL,
    catatan text,
    dilaporkan_oleh uuid NOT NULL,
    dibuat_pada timestamp with time zone DEFAULT now() NOT NULL,
    judul_norm text GENERATED ALWAYS AS (regexp_replace(lower(TRIM(BOTH FROM judul)), '[^a-z0-9]+'::text, ' '::text, 'g'::text)) STORED,
    mitra_tingkat text,
    sub_jenis text,
    mata_kuliah text,
    bukti_url text,
    bulan integer,
    relevan_visi boolean DEFAULT true NOT NULL,
    induk_id uuid,
    kerjasama_id bigint,
    tkt integer,
    nomor_tkt text,
    jumlah_sitasi integer,
    tema_id bigint,
    keterlibatan_mhs text,
    bukti_integrasi text,
    sesuai_rps boolean,
    manfaat_ks text,
    mulai_ks date,
    selesai_ks date,
    jenis_bukti_ks text,
    sumber_sitasi text,
    sitasi_diambil date,
    openalex_id text,
    sdgs smallint[],
    topik jsonb,
    volume text,
    nomor text,
    halaman text,
    penulis_luar text[] DEFAULT '{}'::text[] NOT NULL,
    urutan_penulis text[] DEFAULT '{}'::text[] NOT NULL,
    CONSTRAINT karya_bukti_integrasi_check CHECK (((bukti_integrasi IS NULL) OR (bukti_integrasi = ANY (ARRAY['naskah_hibah'::text, 'laporan_akhir'::text, 'publikasi'::text, 'lainnya'::text])))),
    CONSTRAINT karya_bukti_url_check CHECK (((bukti_url IS NULL) OR (bukti_url ~* '^https://[^ ]+\.[^ ]+'::text))),
    CONSTRAINT karya_bulan_check CHECK (((bulan >= 1) AND (bulan <= 12))),
    CONSTRAINT karya_halaman_check CHECK (((halaman IS NULL) OR (char_length(halaman) <= 40))),
    CONSTRAINT karya_indeksasi_check CHECK ((indeksasi = ANY (ARRAY['scopus_q1'::text, 'scopus_q2'::text, 'scopus_q3'::text, 'scopus_q4'::text, 'scopus'::text, 'wos'::text, 'sinta_1_2'::text, 'sinta_3_4'::text, 'sinta_5_6'::text, 'tidak_terindeks'::text]))),
    CONSTRAINT karya_jenis_bukti_ks_check CHECK (((jenis_bukti_ks IS NULL) OR (jenis_bukti_ks = ANY (ARRAY['surat_penugasan'::text, 'spk'::text, 'bukti_pelaksanaan'::text, 'lainnya'::text])))),
    CONSTRAINT karya_jenis_check CHECK ((jenis = ANY (ARRAY['jurnal'::text, 'prosiding'::text, 'buku'::text, 'bab_buku'::text, 'haki_paten'::text, 'lainnya'::text]))),
    CONSTRAINT karya_jumlah_sitasi_check CHECK (((jumlah_sitasi IS NULL) OR (jumlah_sitasi >= 0))),
    CONSTRAINT karya_kategori_check CHECK ((kategori = ANY (ARRAY['publikasi'::text, 'penelitian'::text, 'pkm'::text, 'luaran'::text, 'rekognisi'::text, 'integrasi'::text]))),
    CONSTRAINT karya_keterlibatan_mhs_check CHECK (((keterlibatan_mhs IS NULL) OR (keterlibatan_mhs = ANY (ARRAY['tugas_akhir'::text, 'perancangan'::text, 'pengembangan_produk'::text, 'lainnya'::text])))),
    CONSTRAINT karya_mitra_tingkat_check CHECK ((mitra_tingkat = ANY (ARRAY['internasional'::text, 'nasional'::text, 'wilayah_lokal'::text]))),
    CONSTRAINT karya_nomor_check CHECK (((nomor IS NULL) OR (char_length(nomor) <= 40))),
    CONSTRAINT karya_openalex_id_check CHECK (((openalex_id IS NULL) OR (openalex_id ~ '^W[0-9]+$'::text))),
    CONSTRAINT karya_penulis_luar_cek CHECK (public.penulis_luar_sah(penulis_luar)),
    CONSTRAINT karya_sdgs_check CHECK (((sdgs IS NULL) OR (sdgs <@ ARRAY[(1)::smallint, (2)::smallint, (3)::smallint, (4)::smallint, (5)::smallint, (6)::smallint, (7)::smallint, (8)::smallint, (9)::smallint, (10)::smallint, (11)::smallint, (12)::smallint, (13)::smallint, (14)::smallint, (15)::smallint, (16)::smallint, (17)::smallint]))),
    CONSTRAINT karya_skema_wajib CHECK (((kategori <> ALL (ARRAY['penelitian'::text, 'pkm'::text])) OR (skema_kode IS NOT NULL))),
    CONSTRAINT karya_status_check CHECK ((status = ANY (ARRAY['draf'::text, 'diajukan'::text, 'terverifikasi'::text, 'ditolak'::text]))),
    CONSTRAINT karya_sumber_dana_check CHECK ((sumber_dana = ANY (ARRAY['mandiri'::text, 'perguruan_tinggi'::text, 'dalam_negeri'::text, 'luar_negeri'::text]))),
    CONSTRAINT karya_sumber_sitasi_check CHECK (((sumber_sitasi IS NULL) OR (sumber_sitasi = ANY (ARRAY['openalex'::text, 'google_scholar'::text, 'scopus'::text, 'manual'::text])))),
    CONSTRAINT karya_tahun_check CHECK (((tahun >= 1980) AND (tahun <= 2100))),
    CONSTRAINT karya_tanggal_ks_check CHECK (((mulai_ks IS NULL) OR (selesai_ks IS NULL) OR (selesai_ks >= mulai_ks))),
    CONSTRAINT karya_tingkat_check CHECK ((tingkat = ANY (ARRAY['internasional'::text, 'nasional'::text, 'wilayah_lokal'::text]))),
    CONSTRAINT karya_tingkat_wajib CHECK (((status = 'draf'::text) OR (tingkat IS NOT NULL))),
    CONSTRAINT karya_tkt_check CHECK (((tkt IS NULL) OR ((tkt >= 1) AND (tkt <= 9)))),
    CONSTRAINT karya_topik_check CHECK (((topik IS NULL) OR (jsonb_typeof(topik) = 'array'::text))),
    CONSTRAINT karya_urutan_penulis_cek CHECK (public.urutan_penulis_sah(urutan_penulis)),
    CONSTRAINT karya_volume_check CHECK (((volume IS NULL) OR (char_length(volume) <= 40)))
);

COMMENT ON COLUMN public.karya.bulan IS 'Bulan terbit/pelaksanaan (1-12), opsional. Dipakai memetakan karya ke tahun akademik (TS): bulan >= 9 masuk TS tahun berikutnya.';

COMMENT ON COLUMN public.karya.relevan_visi IS 'Karya mendukung visi keilmuan prodi. Diputuskan admin saat verifikasi; false = tetap tampil di profil dosen, tetapi tidak ikut dihitung pada butir akreditasi tingkat prodi.';

CREATE TABLE public.karya_bukti (
    id bigint NOT NULL,
    karya_id uuid NOT NULL,
    jenis text NOT NULL,
    judul text DEFAULT ''::text NOT NULL,
    url text NOT NULL,
    oleh uuid DEFAULT public.me(),
    dibuat timestamp with time zone DEFAULT now() NOT NULL,
    sha256 text,
    CONSTRAINT karya_bukti_jenis_check CHECK ((jenis = ANY (ARRAY['naskah'::text, 'sk'::text, 'korespondensi'::text, 'laporan'::text, 'sertifikat'::text, 'foto'::text, 'daftar_hadir'::text, 'indeksasi'::text, 'loa'::text, 'pernyataan'::text, 'lainnya'::text]))),
    CONSTRAINT karya_bukti_sha256_check CHECK (((sha256 IS NULL) OR (sha256 ~ '^[0-9a-f]{64}$'::text))),
    CONSTRAINT karya_bukti_url_check1 CHECK ((url ~* '^https?://[^ ]+$'::text))
);

ALTER TABLE public.karya_bukti ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.karya_bukti_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

CREATE TABLE public.karya_mahasiswa (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    karya_id uuid NOT NULL,
    nim text NOT NULL,
    nama text NOT NULL,
    peran text DEFAULT 'anggota'::text NOT NULL,
    korespondensi boolean DEFAULT false NOT NULL,
    ditambahkan_pada timestamp with time zone DEFAULT now() NOT NULL,
    sipil boolean DEFAULT false NOT NULL,
    CONSTRAINT km_peran_check CHECK ((peran = ANY (ARRAY['penulis_pertama'::text, 'anggota'::text, 'ketua'::text])))
);

CREATE TABLE public.karya_mitra (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    karya_id uuid NOT NULL,
    institusi text NOT NULL,
    negara text,
    tingkat text,
    ditambahkan_pada timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT kmi_tingkat_check CHECK (((tingkat IS NULL) OR (tingkat = ANY (ARRAY['internasional'::text, 'nasional'::text, 'wilayah_lokal'::text]))))
);

CREATE TABLE public.karya_penulis (
    karya_id uuid NOT NULL,
    dosen_id uuid NOT NULL,
    peran text DEFAULT 'anggota'::text NOT NULL,
    ditambahkan_sendiri boolean DEFAULT false NOT NULL,
    ditambahkan_pada timestamp with time zone DEFAULT now() NOT NULL,
    korespondensi boolean DEFAULT false NOT NULL,
    CONSTRAINT karya_penulis_peran_check CHECK ((peran = ANY (ARRAY['penulis_pertama'::text, 'korespondensi'::text, 'anggota'::text, 'ketua'::text])))
);

CREATE TABLE public.karya_sitasi (
    karya_id uuid NOT NULL,
    tahun integer NOT NULL,
    jumlah integer NOT NULL,
    sumber text NOT NULL,
    diambil date DEFAULT CURRENT_DATE NOT NULL,
    CONSTRAINT karya_sitasi_jumlah_check CHECK ((jumlah >= 0)),
    CONSTRAINT karya_sitasi_sumber_check CHECK ((sumber = ANY (ARRAY['openalex'::text, 'google_scholar'::text, 'scopus'::text, 'manual'::text]))),
    CONSTRAINT karya_sitasi_tahun_check CHECK (((tahun >= 1950) AND (tahun <= 2100)))
);

CREATE TABLE public.kegiatan (
    id bigint NOT NULL,
    judul text NOT NULL,
    jenis text DEFAULT 'lain'::text NOT NULL,
    mulai date NOT NULL,
    selesai date,
    jam_mulai time without time zone,
    jam_selesai time without time zone,
    tempat text,
    keterangan text,
    tautan text,
    oleh text,
    dibuat timestamp with time zone DEFAULT now() NOT NULL,
    diperbarui timestamp with time zone DEFAULT now() NOT NULL,
    rapat_id bigint,
    CONSTRAINT kegiatan_check CHECK (((selesai IS NULL) OR (selesai >= mulai))),
    CONSTRAINT kegiatan_check1 CHECK (((jam_selesai IS NULL) OR (jam_mulai IS NOT NULL))),
    CONSTRAINT kegiatan_jenis_check CHECK ((jenis = ANY (ARRAY['ami'::text, 'akademik'::text, 'yudisium'::text, 'wisuda'::text, 'seminar'::text, 'rapat_prodi'::text, 'rapat_luar'::text, 'mengawas'::text, 'sidang'::text, 'piket'::text, 'penugasan'::text, 'lain'::text]))),
    CONSTRAINT kegiatan_judul_check CHECK (((length(TRIM(BOTH FROM judul)) >= 2) AND (length(TRIM(BOTH FROM judul)) <= 300))),
    CONSTRAINT kegiatan_keterangan_check CHECK (((keterangan IS NULL) OR (length(keterangan) <= 2000))),
    CONSTRAINT kegiatan_tautan_check CHECK (((tautan IS NULL) OR (tautan ~* '^https?://\S+$'::text))),
    CONSTRAINT kegiatan_tempat_check CHECK (((tempat IS NULL) OR (length(tempat) <= 200)))
);

CREATE TABLE public.kegiatan_dosen (
    kegiatan_id bigint NOT NULL,
    dosen_id uuid NOT NULL
);

ALTER TABLE public.kegiatan ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.kegiatan_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

CREATE TABLE public.kelas_batal (
    id bigint NOT NULL,
    kelas_id bigint NOT NULL,
    tanggal date NOT NULL,
    alasan text NOT NULL,
    pengganti date,
    oleh text,
    diperbarui timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT kelas_batal_alasan_check CHECK (((length(btrim(alasan)) >= 3) AND (length(btrim(alasan)) <= 500))),
    CONSTRAINT kelas_batal_check CHECK (((pengganti IS NULL) OR (pengganti <> tanggal)))
);

ALTER TABLE public.kelas_batal ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.kelas_batal_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

CREATE TABLE public.kelas_dosen (
    kelas_id bigint NOT NULL,
    dosen_id uuid NOT NULL,
    peran text DEFAULT 'anggota'::text NOT NULL,
    pertemuan integer,
    urutan integer DEFAULT 0 NOT NULL,
    CONSTRAINT kelas_dosen_peran_check CHECK ((peran = ANY (ARRAY['koordinator'::text, 'anggota'::text]))),
    CONSTRAINT kelas_dosen_pertemuan_check CHECK (((pertemuan IS NULL) OR ((pertemuan >= 1) AND (pertemuan <= 32))))
);

CREATE TABLE public.kelas_kuliah (
    id bigint NOT NULL,
    tahun_akademik text NOT NULL,
    semester text NOT NULL,
    kurikulum text NOT NULL,
    kode_mk text NOT NULL,
    kelas text NOT NULL,
    kapasitas integer,
    angkatan text,
    catatan text,
    oleh text,
    diperbarui timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT kelas_kuliah_angkatan_check CHECK (((angkatan IS NULL) OR (length(angkatan) <= 40))),
    CONSTRAINT kelas_kuliah_catatan_check CHECK (((catatan IS NULL) OR (length(catatan) <= 500))),
    CONSTRAINT kelas_kuliah_kapasitas_check CHECK (((kapasitas IS NULL) OR ((kapasitas >= 1) AND (kapasitas <= 500)))),
    CONSTRAINT kelas_kuliah_kelas_check CHECK ((kelas ~ '^[A-Za-z0-9._ -]{1,10}$'::text)),
    CONSTRAINT kelas_kuliah_semester_check CHECK ((semester = ANY (ARRAY['Ganjil'::text, 'Genap'::text]))),
    CONSTRAINT kelas_kuliah_tahun_akademik_check CHECK ((tahun_akademik ~ '^\d{4}/\d{4}$'::text))
);

ALTER TABLE public.kelas_kuliah ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.kelas_kuliah_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

CREATE TABLE public.kelas_pertemuan (
    id bigint NOT NULL,
    kelas_id bigint NOT NULL,
    pertemuan_ke integer NOT NULL,
    tanggal date NOT NULL,
    dosen_id uuid,
    pengajar text,
    materi text NOT NULL,
    materi_rps text,
    catatan text,
    oleh text,
    diperbarui timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT kelas_pertemuan_catatan_check CHECK (((catatan IS NULL) OR (length(catatan) <= 1000))),
    CONSTRAINT kelas_pertemuan_check CHECK (((dosen_id IS NOT NULL) OR (pengajar IS NOT NULL))),
    CONSTRAINT kelas_pertemuan_materi_check CHECK (((length(btrim(materi)) >= 3) AND (length(btrim(materi)) <= 2000))),
    CONSTRAINT kelas_pertemuan_materi_rps_check CHECK (((materi_rps IS NULL) OR (length(materi_rps) <= 2000))),
    CONSTRAINT kelas_pertemuan_pengajar_check CHECK (((pengajar IS NULL) OR ((length(btrim(pengajar)) >= 2) AND (length(btrim(pengajar)) <= 120)))),
    CONSTRAINT kelas_pertemuan_pertemuan_ke_check CHECK (((pertemuan_ke >= 1) AND (pertemuan_ke <= 32)))
);

ALTER TABLE public.kelas_pertemuan ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.kelas_pertemuan_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

CREATE TABLE public.koordinator (
    id bigint NOT NULL,
    dosen_id uuid NOT NULL,
    jabatan text NOT NULL,
    laboratorium_id bigint,
    mulai date NOT NULL,
    selesai date,
    nomor_sk text,
    dokumen_id bigint,
    catatan text,
    diperbarui timestamp with time zone DEFAULT now() NOT NULL,
    oleh text,
    sebutan text,
    CONSTRAINT koordinator_catatan_check CHECK (((catatan IS NULL) OR (length(catatan) <= 1000))),
    CONSTRAINT koordinator_check CHECK (((selesai IS NULL) OR (selesai >= mulai))),
    CONSTRAINT koordinator_jabatan_check CHECK ((jabatan = ANY (ARRAY['pembina_kemahasiswaan'::text, 'kepala_lab'::text, 'koordinator_ta'::text, 'koordinator_kp'::text, 'gkm'::text, 'koordinator_capstone'::text, 'kaprodi'::text, 'dekan'::text]))),
    CONSTRAINT koordinator_nomor_sk_check CHECK (((nomor_sk IS NULL) OR (length(nomor_sk) <= 200))),
    CONSTRAINT koordinator_sebutan_check CHECK (((sebutan IS NULL) OR (length(sebutan) <= 200)))
);

ALTER TABLE public.koordinator ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.koordinator_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

CREATE TABLE public.kp_bimbingan (
    id bigint NOT NULL,
    pengajuan_id bigint NOT NULL,
    tanggal date NOT NULL,
    cara text NOT NULL,
    pembimbing_id uuid,
    topik text NOT NULL,
    arahan text DEFAULT ''::text NOT NULL,
    status text DEFAULT 'menunggu'::text NOT NULL,
    catatan_pembimbing text,
    konfirmasi_oleh text,
    konfirmasi_pada timestamp with time zone,
    diajukan timestamp with time zone DEFAULT now() NOT NULL,
    dibuat timestamp with time zone DEFAULT now() NOT NULL,
    diperbarui timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT kp_bimbingan_arahan_check CHECK ((length(arahan) <= 2000)),
    CONSTRAINT kp_bimbingan_cara_check CHECK ((cara = ANY (ARRAY['tatap_muka'::text, 'daring'::text]))),
    CONSTRAINT kp_bimbingan_catatan_pembimbing_check CHECK (((catatan_pembimbing IS NULL) OR (length(catatan_pembimbing) <= 1000))),
    CONSTRAINT kp_bimbingan_status_check CHECK ((status = ANY (ARRAY['menunggu'::text, 'dikonfirmasi'::text, 'dikembalikan'::text]))),
    CONSTRAINT kp_bimbingan_topik_check CHECK (((length(btrim(topik)) >= 5) AND (length(btrim(topik)) <= 1000)))
);

ALTER TABLE public.kp_bimbingan ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.kp_bimbingan_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

CREATE TABLE public.kp_dispensasi (
    id bigint NOT NULL,
    pengajuan_id bigint NOT NULL,
    mulai date NOT NULL,
    selesai date NOT NULL,
    matkul jsonb DEFAULT '[]'::jsonb NOT NULL,
    status text DEFAULT 'menunggu'::text NOT NULL,
    catatan text,
    sah jsonb,
    kode_verifikasi uuid,
    diajukan timestamp with time zone DEFAULT now() NOT NULL,
    diputuskan timestamp with time zone,
    diperbarui timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT kp_dispensasi_catatan_check CHECK (((catatan IS NULL) OR (length(catatan) <= 1000))),
    CONSTRAINT kp_dispensasi_check CHECK ((selesai >= mulai)),
    CONSTRAINT kp_dispensasi_status_check CHECK ((status = ANY (ARRAY['menunggu'::text, 'disetujui'::text, 'dikembalikan'::text, 'dibatalkan'::text])))
);

ALTER TABLE public.kp_dispensasi ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.kp_dispensasi_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

CREATE TABLE public.kp_instansi_keputusan (
    kunci text NOT NULL,
    nama text NOT NULL,
    keputusan text NOT NULL,
    catatan text,
    oleh text,
    diperbarui timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT kp_instansi_keputusan_catatan_check CHECK (((catatan IS NULL) OR (length(catatan) <= 500))),
    CONSTRAINT kp_instansi_keputusan_keputusan_check CHECK ((keputusan = ANY (ARRAY['usul'::text, 'tidak'::text]))),
    CONSTRAINT kp_instansi_keputusan_nama_check CHECK (((length(btrim(nama)) >= 2) AND (length(btrim(nama)) <= 300)))
);

CREATE TABLE public.kp_kuota (
    id bigint NOT NULL,
    ts integer NOT NULL,
    dosen_id uuid,
    kuota integer NOT NULL,
    diubah timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT kp_kuota_kuota_check CHECK (((kuota >= 0) AND (kuota <= 100))),
    CONSTRAINT kp_kuota_ts_check CHECK (((ts >= 2000) AND (ts <= 2100)))
);

ALTER TABLE public.kp_kuota ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.kp_kuota_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

CREATE TABLE public.kp_seminar (
    pengajuan_id bigint NOT NULL,
    tanggal date,
    jam_mulai time without time zone,
    jam_selesai time without time zone,
    ruang text,
    tautan_daring text,
    terlaksana boolean DEFAULT false NOT NULL,
    berita_acara text,
    nilai_prodi jsonb,
    nilai_instansi jsonb,
    final_url text,
    final_status text DEFAULT 'belum'::text NOT NULL,
    final_catatan text,
    dikecualikan boolean DEFAULT false NOT NULL,
    diperbarui timestamp with time zone DEFAULT now() NOT NULL,
    oleh text,
    CONSTRAINT kp_seminar_berita_acara_check CHECK (((berita_acara IS NULL) OR (length(berita_acara) <= 3000))),
    CONSTRAINT kp_seminar_final_catatan_check CHECK (((final_catatan IS NULL) OR (length(final_catatan) <= 1000))),
    CONSTRAINT kp_seminar_final_status_check CHECK ((final_status = ANY (ARRAY['belum'::text, 'menunggu'::text, 'revisi'::text, 'disetujui'::text]))),
    CONSTRAINT kp_seminar_final_url_check CHECK (((final_url IS NULL) OR (final_url ~ '^https://\S+$'::text))),
    CONSTRAINT kp_seminar_ruang_check CHECK (((ruang IS NULL) OR (length(ruang) <= 200))),
    CONSTRAINT kp_seminar_tautan_daring_check CHECK (((tautan_daring IS NULL) OR (tautan_daring ~ '^https://\S+$'::text)))
);

CREATE TABLE public.kp_tolak_instansi (
    id bigint NOT NULL,
    pengajuan_id bigint NOT NULL,
    instansi text NOT NULL,
    alasan text DEFAULT ''::text NOT NULL,
    dibuat timestamp with time zone DEFAULT now() NOT NULL
);

ALTER TABLE public.kp_tolak_instansi ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.kp_tolak_instansi_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

CREATE TABLE public.kunjungan_publik (
    tanggal date NOT NULL,
    halaman text NOT NULL,
    rujukan text NOT NULL,
    peristiwa text NOT NULL,
    n integer DEFAULT 1 NOT NULL,
    CONSTRAINT kunjungan_publik_halaman_check CHECK ((halaman ~ '^[a-z0-9._/:-]{1,100}$'::text)),
    CONSTRAINT kunjungan_publik_peristiwa_check CHECK ((peristiwa = ANY (ARRAY['lihat'::text, 'kuis_selesai'::text, 'daftar_klik'::text]))),
    CONSTRAINT kunjungan_publik_rujukan_check CHECK ((rujukan = ANY (ARRAY['langsung'::text, 'internal'::text, 'google'::text, 'bing'::text, 'instagram'::text, 'facebook'::text, 'whatsapp'::text, 'linkedin'::text, 'youtube'::text, 'tiktok'::text, 'x'::text, 'kampus'::text, 'lainnya'::text])))
);

CREATE TABLE public.lab_alat (
    id bigint NOT NULL,
    laboratorium_id bigint NOT NULL,
    nama text NOT NULL,
    merek_tipe text,
    jumlah integer DEFAULT 1 NOT NULL,
    kondisi text DEFAULT 'baik'::text NOT NULL,
    lokasi text,
    kalibrasi_perlu boolean DEFAULT false NOT NULL,
    kalibrasi_terakhir date,
    kalibrasi_bulan integer,
    catatan text,
    bukti_url text,
    oleh text,
    diperbarui timestamp with time zone DEFAULT now() NOT NULL,
    boleh_dipinjam boolean DEFAULT false NOT NULL,
    CONSTRAINT lab_alat_bukti_url_check CHECK (((bukti_url IS NULL) OR (bukti_url ~* '^https://\S+$'::text))),
    CONSTRAINT lab_alat_catatan_check CHECK (((catatan IS NULL) OR (length(catatan) <= 1000))),
    CONSTRAINT lab_alat_jumlah_check CHECK (((jumlah >= 0) AND (jumlah <= 100000))),
    CONSTRAINT lab_alat_kalibrasi_bulan_check CHECK (((kalibrasi_bulan IS NULL) OR ((kalibrasi_bulan >= 1) AND (kalibrasi_bulan <= 120)))),
    CONSTRAINT lab_alat_kondisi_check CHECK ((kondisi = ANY (ARRAY['baik'::text, 'perlu_perbaikan'::text, 'rusak'::text]))),
    CONSTRAINT lab_alat_lokasi_check CHECK (((lokasi IS NULL) OR (length(lokasi) <= 120))),
    CONSTRAINT lab_alat_merek_tipe_check CHECK (((merek_tipe IS NULL) OR (length(merek_tipe) <= 200))),
    CONSTRAINT lab_alat_nama_check CHECK (((length(btrim(nama)) >= 2) AND (length(btrim(nama)) <= 200)))
);

ALTER TABLE public.lab_alat ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.lab_alat_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

CREATE TABLE public.lab_induksi_k3 (
    id bigint NOT NULL,
    laboratorium_id bigint NOT NULL,
    tanggal date NOT NULL,
    materi text NOT NULL,
    pemateri text,
    peserta_nim text[] DEFAULT '{}'::text[] NOT NULL,
    jumlah_lain integer DEFAULT 0 NOT NULL,
    bukti_url text,
    oleh text,
    diperbarui timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT lab_induksi_k3_bukti_url_check CHECK (((bukti_url IS NULL) OR (bukti_url ~* '^https://\S+$'::text))),
    CONSTRAINT lab_induksi_k3_jumlah_lain_check CHECK (((jumlah_lain >= 0) AND (jumlah_lain <= 1000))),
    CONSTRAINT lab_induksi_k3_materi_check CHECK (((length(btrim(materi)) >= 3) AND (length(btrim(materi)) <= 1000))),
    CONSTRAINT lab_induksi_k3_pemateri_check CHECK (((pemateri IS NULL) OR (length(pemateri) <= 200))),
    CONSTRAINT lab_induksi_k3_peserta_nim_check CHECK ((cardinality(peserta_nim) <= 300))
);

ALTER TABLE public.lab_induksi_k3 ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.lab_induksi_k3_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

CREATE TABLE public.lab_klien (
    id bigint NOT NULL,
    laboratorium_id bigint NOT NULL,
    instansi text NOT NULL,
    pekerjaan text NOT NULL,
    tahun integer NOT NULL,
    boleh_tampil boolean DEFAULT false NOT NULL,
    keterangan text,
    oleh text,
    diperbarui timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT lab_klien_instansi_check CHECK (((length(btrim(instansi)) >= 2) AND (length(btrim(instansi)) <= 200))),
    CONSTRAINT lab_klien_keterangan_check CHECK (((keterangan IS NULL) OR (length(keterangan) <= 500))),
    CONSTRAINT lab_klien_pekerjaan_check CHECK (((length(btrim(pekerjaan)) >= 2) AND (length(btrim(pekerjaan)) <= 300))),
    CONSTRAINT lab_klien_tahun_check CHECK (((tahun >= 1990) AND (tahun <= 2100)))
);

ALTER TABLE public.lab_klien ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.lab_klien_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

CREATE TABLE public.lab_layanan (
    id bigint NOT NULL,
    laboratorium_id bigint NOT NULL,
    nama text NOT NULL,
    metode text,
    satuan text,
    tarif numeric(14,0),
    lama_kerja text,
    syarat_contoh text,
    keterangan text,
    urutan integer DEFAULT 100 NOT NULL,
    tampil boolean DEFAULT true NOT NULL,
    oleh text,
    diperbarui timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT lab_layanan_keterangan_check CHECK (((keterangan IS NULL) OR (length(keterangan) <= 500))),
    CONSTRAINT lab_layanan_lama_kerja_check CHECK (((lama_kerja IS NULL) OR (length(lama_kerja) <= 60))),
    CONSTRAINT lab_layanan_metode_check CHECK (((metode IS NULL) OR (length(metode) <= 200))),
    CONSTRAINT lab_layanan_nama_check CHECK (((length(btrim(nama)) >= 2) AND (length(btrim(nama)) <= 200))),
    CONSTRAINT lab_layanan_satuan_check CHECK (((satuan IS NULL) OR (length(satuan) <= 60))),
    CONSTRAINT lab_layanan_syarat_contoh_check CHECK (((syarat_contoh IS NULL) OR (length(syarat_contoh) <= 500))),
    CONSTRAINT lab_layanan_tarif_check CHECK (((tarif IS NULL) OR ((tarif >= (0)::numeric) AND (tarif <= ('999999999999'::bigint)::numeric))))
);

ALTER TABLE public.lab_layanan ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.lab_layanan_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

CREATE TABLE public.lab_perawatan (
    id bigint NOT NULL,
    alat_id bigint NOT NULL,
    tanggal date NOT NULL,
    jenis text NOT NULL,
    uraian text NOT NULL,
    kondisi_sesudah text,
    bukti_url text,
    oleh text,
    dibuat timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT lab_perawatan_bukti_url_check CHECK (((bukti_url IS NULL) OR (bukti_url ~* '^https://\S+$'::text))),
    CONSTRAINT lab_perawatan_jenis_check CHECK ((jenis = ANY (ARRAY['perawatan'::text, 'perbaikan'::text, 'kalibrasi'::text]))),
    CONSTRAINT lab_perawatan_kondisi_sesudah_check CHECK (((kondisi_sesudah IS NULL) OR (kondisi_sesudah = ANY (ARRAY['baik'::text, 'perlu_perbaikan'::text, 'rusak'::text])))),
    CONSTRAINT lab_perawatan_uraian_check CHECK (((length(btrim(uraian)) >= 3) AND (length(btrim(uraian)) <= 1000)))
);

ALTER TABLE public.lab_perawatan ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.lab_perawatan_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

CREATE TABLE public.lab_permintaan (
    id bigint NOT NULL,
    laboratorium_id bigint NOT NULL,
    layanan_id bigint,
    layanan_nama text NOT NULL,
    nama text NOT NULL,
    instansi text,
    email text NOT NULL,
    telepon text,
    jumlah_contoh integer,
    rincian text NOT NULL,
    rencana_tanggal date,
    status text DEFAULT 'baru'::text NOT NULL,
    catatan text,
    kode text NOT NULL,
    diajukan_pada timestamp with time zone DEFAULT now() NOT NULL,
    diubah_pada timestamp with time zone,
    selesai_pada timestamp with time zone,
    dikabari_pada timestamp with time zone,
    oleh text,
    CONSTRAINT lab_permintaan_catatan_check CHECK (((catatan IS NULL) OR (length(catatan) <= 1000))),
    CONSTRAINT lab_permintaan_check CHECK (((status <> 'ditolak'::text) OR (length(btrim(COALESCE(catatan, ''::text))) >= 5))),
    CONSTRAINT lab_permintaan_email_check CHECK (((email ~ '^[^@\s]+@[^@\s]+\.[^@\s]+$'::text) AND (length(email) <= 200))),
    CONSTRAINT lab_permintaan_instansi_check CHECK (((instansi IS NULL) OR (length(instansi) <= 200))),
    CONSTRAINT lab_permintaan_jumlah_contoh_check CHECK (((jumlah_contoh IS NULL) OR ((jumlah_contoh >= 1) AND (jumlah_contoh <= 100000)))),
    CONSTRAINT lab_permintaan_layanan_nama_check CHECK (((length(btrim(layanan_nama)) >= 2) AND (length(btrim(layanan_nama)) <= 200))),
    CONSTRAINT lab_permintaan_nama_check CHECK (((length(btrim(nama)) >= 2) AND (length(btrim(nama)) <= 120))),
    CONSTRAINT lab_permintaan_rincian_check CHECK (((length(btrim(rincian)) >= 10) AND (length(btrim(rincian)) <= 2000))),
    CONSTRAINT lab_permintaan_status_check CHECK ((status = ANY (ARRAY['baru'::text, 'diproses'::text, 'selesai'::text, 'ditolak'::text, 'batal'::text]))),
    CONSTRAINT lab_permintaan_telepon_check CHECK (((telepon IS NULL) OR (telepon ~ '^[0-9+() .-]{6,30}$'::text)))
);

ALTER TABLE public.lab_permintaan ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.lab_permintaan_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

CREATE TABLE public.lab_pinjam (
    id bigint NOT NULL,
    alat_id bigint NOT NULL,
    peminjam text NOT NULL,
    nim text,
    keperluan text,
    jumlah integer DEFAULT 1 NOT NULL,
    tanggal_pinjam date NOT NULL,
    rencana_kembali date,
    kembali_pada date,
    kondisi_kembali text,
    oleh text,
    diperbarui timestamp with time zone DEFAULT now() NOT NULL,
    status text DEFAULT 'dipinjam'::text NOT NULL,
    email text,
    kode text,
    catatan text,
    diajukan_pada timestamp with time zone,
    diputuskan_pada timestamp with time zone,
    CONSTRAINT lab_pinjam_catatan_check CHECK (((catatan IS NULL) OR (length(catatan) <= 1000))),
    CONSTRAINT lab_pinjam_check CHECK (((rencana_kembali IS NULL) OR (rencana_kembali >= tanggal_pinjam))),
    CONSTRAINT lab_pinjam_check1 CHECK (((kembali_pada IS NULL) OR (kembali_pada >= tanggal_pinjam))),
    CONSTRAINT lab_pinjam_email_check CHECK (((email IS NULL) OR ((email ~ '^[^@\s]+@[^@\s]+\.[^@\s]+$'::text) AND (length(email) <= 200)))),
    CONSTRAINT lab_pinjam_jumlah_check CHECK (((jumlah >= 1) AND (jumlah <= 1000))),
    CONSTRAINT lab_pinjam_keperluan_check CHECK (((keperluan IS NULL) OR (length(keperluan) <= 300))),
    CONSTRAINT lab_pinjam_kondisi_kembali_check CHECK (((kondisi_kembali IS NULL) OR (kondisi_kembali = ANY (ARRAY['baik'::text, 'perlu_perbaikan'::text, 'rusak'::text])))),
    CONSTRAINT lab_pinjam_nim_check CHECK (((nim IS NULL) OR (nim ~ '^[0-9]{6,15}$'::text))),
    CONSTRAINT lab_pinjam_peminjam_check CHECK (((length(btrim(peminjam)) >= 2) AND (length(btrim(peminjam)) <= 120))),
    CONSTRAINT lab_pinjam_status_check CHECK ((status = ANY (ARRAY['diajukan'::text, 'disetujui'::text, 'ditolak'::text, 'dipinjam'::text, 'kembali'::text, 'batal'::text]))),
    CONSTRAINT lab_pinjam_tolak_check CHECK (((status <> 'ditolak'::text) OR (length(btrim(COALESCE(catatan, ''::text))) >= 5)))
);

ALTER TABLE public.lab_pinjam ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.lab_pinjam_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

CREATE TABLE public.lab_sertifikat (
    id bigint NOT NULL,
    laboratorium_id bigint NOT NULL,
    nama text NOT NULL,
    penerbit text,
    nomor text,
    ruang_lingkup text,
    berlaku_sampai date,
    tautan text,
    tampil boolean DEFAULT true NOT NULL,
    oleh text,
    diperbarui timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT lab_sertifikat_nama_check CHECK (((length(btrim(nama)) >= 2) AND (length(btrim(nama)) <= 200))),
    CONSTRAINT lab_sertifikat_nomor_check CHECK (((nomor IS NULL) OR (length(nomor) <= 80))),
    CONSTRAINT lab_sertifikat_penerbit_check CHECK (((penerbit IS NULL) OR (length(penerbit) <= 120))),
    CONSTRAINT lab_sertifikat_ruang_lingkup_check CHECK (((ruang_lingkup IS NULL) OR (length(ruang_lingkup) <= 500))),
    CONSTRAINT lab_sertifikat_tautan_check CHECK (((tautan IS NULL) OR ((tautan ~ '^https://\S+$'::text) AND (length(tautan) <= 500))))
);

ALTER TABLE public.lab_sertifikat ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.lab_sertifikat_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

CREATE TABLE public.laboratorium (
    id bigint NOT NULL,
    nama text NOT NULL,
    ringkasan text NOT NULL,
    prasarana text,
    kepala_nidn text,
    mata_kuliah text[] DEFAULT '{}'::text[] NOT NULL,
    layanan text[] DEFAULT '{}'::text[] NOT NULL,
    kontak_layanan text,
    foto text[] DEFAULT '{}'::text[] NOT NULL,
    penelitian uuid[] DEFAULT '{}'::uuid[] NOT NULL,
    urutan integer DEFAULT 100 NOT NULL,
    tampil boolean DEFAULT true NOT NULL,
    oleh text,
    dibuat timestamp with time zone DEFAULT now() NOT NULL,
    diperbarui timestamp with time zone DEFAULT now() NOT NULL,
    bidang text[] DEFAULT '{}'::text[] NOT NULL,
    CONSTRAINT laboratorium_bidang_cek CHECK (((cardinality(bidang) <= 5) AND (array_to_string(bidang, ','::text) ~ '^([A-Z0-9]{2,12}(,|$))*$'::text))),
    CONSTRAINT laboratorium_foto_check CHECK ((cardinality(foto) <= 6)),
    CONSTRAINT laboratorium_kepala_nidn_check CHECK (((kepala_nidn IS NULL) OR (length(kepala_nidn) <= 20))),
    CONSTRAINT laboratorium_kontak_layanan_check CHECK (((kontak_layanan IS NULL) OR (length(kontak_layanan) <= 200))),
    CONSTRAINT laboratorium_layanan_check CHECK ((cardinality(layanan) <= 30)),
    CONSTRAINT laboratorium_mata_kuliah_check CHECK ((cardinality(mata_kuliah) <= 40)),
    CONSTRAINT laboratorium_nama_check CHECK (((length(btrim(nama)) >= 3) AND (length(btrim(nama)) <= 120))),
    CONSTRAINT laboratorium_penelitian_check CHECK ((cardinality(penelitian) <= 30)),
    CONSTRAINT laboratorium_prasarana_check CHECK (((prasarana IS NULL) OR (length(prasarana) <= 200))),
    CONSTRAINT laboratorium_ringkasan_check CHECK (((length(btrim(ringkasan)) >= 20) AND (length(btrim(ringkasan)) <= 1500)))
);

ALTER TABLE public.laboratorium ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.laboratorium_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

CREATE TABLE public.laporan_semester (
    id bigint NOT NULL,
    tahun_akademik text NOT NULL,
    semester text NOT NULL,
    isi jsonb NOT NULL,
    status text DEFAULT 'diajukan'::text NOT NULL,
    diajukan_oleh text,
    diajukan_pada timestamp with time zone DEFAULT now() NOT NULL,
    sah jsonb,
    sah_oleh uuid,
    sah_pada timestamp with time zone,
    kode_verifikasi uuid,
    CONSTRAINT laporan_semester_isi_check CHECK (((jsonb_typeof(isi) = 'object'::text) AND (length((isi)::text) <= 2000000))),
    CONSTRAINT laporan_semester_semester_check CHECK ((semester = ANY (ARRAY['Ganjil'::text, 'Genap'::text]))),
    CONSTRAINT laporan_semester_status_check CHECK ((status = ANY (ARRAY['diajukan'::text, 'disahkan'::text]))),
    CONSTRAINT laporan_semester_tahun_akademik_check CHECK ((tahun_akademik ~ '^\d{4}/\d{4}$'::text))
);

ALTER TABLE public.laporan_semester ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.laporan_semester_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

CREATE TABLE public.layanan_kunci (
    id integer DEFAULT 1 NOT NULL,
    kunci text DEFAULT encode(extensions.gen_random_bytes(24), 'hex'::text) NOT NULL,
    CONSTRAINT layanan_kunci_id_check CHECK ((id = 1))
);

CREATE TABLE public.layanan_nilai (
    pengajuan_id bigint NOT NULL,
    jenis text NOT NULL,
    skor integer NOT NULL,
    komentar text,
    dinilai timestamp with time zone DEFAULT now() NOT NULL,
    diubah timestamp with time zone,
    CONSTRAINT layanan_nilai_komentar_check CHECK (((komentar IS NULL) OR (length(komentar) <= 1000))),
    CONSTRAINT layanan_nilai_skor_check CHECK (((skor >= 1) AND (skor <= 5)))
);

CREATE TABLE public.led_narasi (
    kunci text NOT NULL,
    nilai text NOT NULL,
    oleh text,
    diperbarui timestamp with time zone DEFAULT now() NOT NULL
);

CREATE TABLE public.led_penugasan (
    kelompok text NOT NULL,
    email text NOT NULL,
    oleh text,
    diperbarui timestamp with time zone DEFAULT now() NOT NULL
);

CREATE TABLE public.led_tim (
    id bigint NOT NULL,
    urutan integer DEFAULT 0 NOT NULL,
    jenis text DEFAULT 'dosen'::text NOT NULL,
    dosen_id uuid,
    nama text,
    nomor text,
    jabatan text,
    deskripsi text,
    oleh text,
    diperbarui timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT led_tim_check CHECK (((dosen_id IS NOT NULL) OR (NULLIF(TRIM(BOTH FROM nama), ''::text) IS NOT NULL))),
    CONSTRAINT led_tim_jenis_check CHECK ((jenis = ANY (ARRAY['dosen'::text, 'nondosen'::text])))
);

ALTER TABLE public.led_tim ALTER COLUMN id ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME public.led_tim_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

CREATE TABLE public.lkps_bimbingan_utama (
    id bigint NOT NULL,
    nidn text NOT NULL,
    tahun_akademik text NOT NULL,
    jumlah_ps integer DEFAULT 0 NOT NULL,
    jumlah_ps_lain integer DEFAULT 0 NOT NULL,
    keterangan text,
    diperbarui timestamp with time zone DEFAULT now() NOT NULL,
    oleh text,
    CONSTRAINT lkps_bimbingan_utama_jumlah_ps_check CHECK (((jumlah_ps >= 0) AND (jumlah_ps <= 999))),
    CONSTRAINT lkps_bimbingan_utama_jumlah_ps_lain_check CHECK (((jumlah_ps_lain >= 0) AND (jumlah_ps_lain <= 999))),
    CONSTRAINT lkps_bimbingan_utama_keterangan_check CHECK (((keterangan IS NULL) OR (length(keterangan) <= 500))),
    CONSTRAINT lkps_bimbingan_utama_nidn_check CHECK (((length(btrim(nidn)) >= 1) AND (length(btrim(nidn)) <= 30))),
    CONSTRAINT lkps_bimbingan_utama_tahun_akademik_check CHECK ((tahun_akademik ~ '^\d{4}/\d{4}$'::text))
);

ALTER TABLE public.lkps_bimbingan_utama ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.lkps_bimbingan_utama_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

CREATE TABLE public.lkps_bkd (
    id bigint NOT NULL,
    nidn text NOT NULL,
    tahun_akademik text NOT NULL,
    semester text NOT NULL,
    status text,
    jabatan_akademik text,
    pendidikan_tertinggi text,
    sks_pendidikan numeric,
    sks_penelitian numeric,
    sks_pkm numeric,
    sks_penunjang numeric,
    bukti_url text,
    diperbarui timestamp with time zone DEFAULT now() NOT NULL,
    oleh text,
    sks_ps_lain_dalam numeric,
    sks_ps_lain_luar numeric,
    sks_lebih_pendidikan numeric,
    sks_lebih_penelitian numeric,
    sks_lebih_pkm numeric,
    sks_lebih_penunjang numeric,
    verifikasi text DEFAULT 'terverifikasi'::text NOT NULL,
    catatan text,
    dilaporkan_oleh uuid,
    dibuat timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT lkps_bkd_bukti_url_check CHECK ((bukti_url ~* '^https?://\S+$'::text)),
    CONSTRAINT lkps_bkd_jabatan_akademik_check CHECK ((jabatan_akademik = ANY (ARRAY['tenaga_pengajar'::text, 'asisten_ahli'::text, 'lektor'::text, 'lektor_kepala'::text, 'guru_besar'::text]))),
    CONSTRAINT lkps_bkd_pendidikan_tertinggi_check CHECK ((pendidikan_tertinggi = ANY (ARRAY['s2'::text, 's3'::text]))),
    CONSTRAINT lkps_bkd_semester_check CHECK ((semester = ANY (ARRAY['ganjil'::text, 'genap'::text]))),
    CONSTRAINT lkps_bkd_sks_lebih_pendidikan_check CHECK ((sks_lebih_pendidikan >= (0)::numeric)),
    CONSTRAINT lkps_bkd_sks_lebih_penelitian_check CHECK ((sks_lebih_penelitian >= (0)::numeric)),
    CONSTRAINT lkps_bkd_sks_lebih_penunjang_check CHECK ((sks_lebih_penunjang >= (0)::numeric)),
    CONSTRAINT lkps_bkd_sks_lebih_pkm_check CHECK ((sks_lebih_pkm >= (0)::numeric)),
    CONSTRAINT lkps_bkd_sks_pendidikan_check CHECK ((sks_pendidikan >= (0)::numeric)),
    CONSTRAINT lkps_bkd_sks_penelitian_check CHECK ((sks_penelitian >= (0)::numeric)),
    CONSTRAINT lkps_bkd_sks_penunjang_check CHECK ((sks_penunjang >= (0)::numeric)),
    CONSTRAINT lkps_bkd_sks_pkm_check CHECK ((sks_pkm >= (0)::numeric)),
    CONSTRAINT lkps_bkd_status_check CHECK ((status = ANY (ARRAY['dtps'::text, 'dosen_tetap'::text, 'dosen_tidak_tetap'::text]))),
    CONSTRAINT lkps_bkd_tahun_akademik_check CHECK ((tahun_akademik ~ '^\d{4}/\d{4}$'::text)),
    CONSTRAINT lkps_bkd_verifikasi_check CHECK ((verifikasi = ANY (ARRAY['diajukan'::text, 'terverifikasi'::text, 'ditolak'::text])))
);

ALTER TABLE public.lkps_bkd ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.lkps_bkd_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

CREATE TABLE public.lkps_bukti (
    id bigint NOT NULL,
    tabel text NOT NULL,
    baris_id bigint NOT NULL,
    judul text DEFAULT ''::text NOT NULL,
    url text,
    oleh text,
    dibuat timestamp with time zone DEFAULT now() NOT NULL,
    dokumen_id bigint,
    sha256 text,
    jenis text,
    unsur smallint,
    CONSTRAINT lkps_bukti_jenis_check CHECK (((jenis IS NULL) OR (jenis = ANY (ARRAY['sertifikat'::text, 'surat_tugas'::text, 'foto'::text, 'lainnya'::text])))),
    CONSTRAINT lkps_bukti_satu_sumber CHECK (((((url IS NOT NULL))::integer + ((dokumen_id IS NOT NULL))::integer) = 1)),
    CONSTRAINT lkps_bukti_sha256_check CHECK (((sha256 IS NULL) OR (sha256 ~ '^[0-9a-f]{64}$'::text))),
    CONSTRAINT lkps_bukti_tabel_check CHECK ((tabel = ANY (ARRAY['lkps_mahasiswa_ta'::text, 'lkps_kohort_lulusan'::text, 'lkps_tracer_lulusan'::text, 'lkps_kerjasama'::text, 'lkps_bkd'::text, 'lkps_prestasi_mahasiswa'::text, 'lkps_publikasi_mahasiswa'::text, 'lkps_luaran_mahasiswa'::text, 'lkps_kepuasan_pengguna'::text, 'ref_mata_kuliah'::text, 'ref_tema_peta_jalan'::text, 'lkps_vmts'::text, 'lkps_prodi_upps'::text, 'lkps_penggunaan_dana'::text, 'lkps_tendik'::text, 'lkps_prasarana'::text, 'lkps_dokumen_k3l'::text, 'lkps_fasilitas_k3l'::text, 'lkps_spmi_ppepp'::text, 'lkps_target_kinerja'::text, 'lkps_peta_jalan'::text, 'ami_temuan'::text, 'spmi_standar'::text, 'spmi_standar_revisi'::text, 'jadwal_ta'::text, 'lkps_sarana_standar'::text, 'lkps_bimbingan_utama'::text, 'lkps_keuangan'::text, 'lkps_mahasiswa_angkatan'::text]))),
    CONSTRAINT lkps_bukti_unsur_check CHECK (((unsur IS NULL) OR ((unsur >= 1) AND (unsur <= 4)))),
    CONSTRAINT lkps_bukti_url_check CHECK ((url ~* '^https?://\S+$'::text))
);

ALTER TABLE public.lkps_bukti ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.lkps_bukti_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

CREATE TABLE public.lkps_dokumen_k3l (
    id bigint NOT NULL,
    jenis_dokumen text NOT NULL,
    jumlah integer,
    riwayat_pengesahan text,
    urutan integer DEFAULT 100 NOT NULL,
    diperbarui timestamp with time zone DEFAULT now() NOT NULL,
    oleh text,
    CONSTRAINT lkps_dokumen_k3l_jumlah_check CHECK (((jumlah IS NULL) OR (jumlah >= 0)))
);

ALTER TABLE public.lkps_dokumen_k3l ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.lkps_dokumen_k3l_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

CREATE TABLE public.lkps_fasilitas_k3l (
    id bigint NOT NULL,
    nama_sarana text NOT NULL,
    fungsi text,
    jumlah_unit integer,
    kondisi text,
    urutan integer DEFAULT 100 NOT NULL,
    diperbarui timestamp with time zone DEFAULT now() NOT NULL,
    oleh text,
    CONSTRAINT lkps_fasilitas_k3l_jumlah_unit_check CHECK (((jumlah_unit IS NULL) OR (jumlah_unit >= 0))),
    CONSTRAINT lkps_fasilitas_k3l_kondisi_check CHECK (((kondisi IS NULL) OR (kondisi = ANY (ARRAY['terawat'::text, 'tidak_terawat'::text]))))
);

ALTER TABLE public.lkps_fasilitas_k3l ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.lkps_fasilitas_k3l_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

CREATE TABLE public.lkps_kepuasan_pengguna (
    id bigint NOT NULL,
    tahun_akademik text NOT NULL,
    aspek text NOT NULL,
    sangat_baik numeric NOT NULL,
    baik numeric NOT NULL,
    cukup numeric NOT NULL,
    kurang numeric NOT NULL,
    rencana_tindak_lanjut text,
    bukti_url text,
    diperbarui timestamp with time zone DEFAULT now() NOT NULL,
    oleh text,
    CONSTRAINT lkps_kepuasan_pengguna_aspek_check CHECK ((aspek = ANY (ARRAY['etika'::text, 'keahlian_bidang_ilmu'::text, 'bahasa_asing'::text, 'teknologi_informasi'::text, 'komunikasi'::text, 'kerja_sama_tim'::text, 'pengembangan_diri'::text]))),
    CONSTRAINT lkps_kepuasan_pengguna_baik_check CHECK (((baik >= (0)::numeric) AND (baik <= (100)::numeric))),
    CONSTRAINT lkps_kepuasan_pengguna_bukti_url_check CHECK ((bukti_url ~* '^https?://\S+$'::text)),
    CONSTRAINT lkps_kepuasan_pengguna_cukup_check CHECK (((cukup >= (0)::numeric) AND (cukup <= (100)::numeric))),
    CONSTRAINT lkps_kepuasan_pengguna_jumlah_check CHECK ((abs(((((sangat_baik + baik) + cukup) + kurang) - (100)::numeric)) <= (1)::numeric)),
    CONSTRAINT lkps_kepuasan_pengguna_kurang_check CHECK (((kurang >= (0)::numeric) AND (kurang <= (100)::numeric))),
    CONSTRAINT lkps_kepuasan_pengguna_sangat_baik_check CHECK (((sangat_baik >= (0)::numeric) AND (sangat_baik <= (100)::numeric))),
    CONSTRAINT lkps_kepuasan_pengguna_tahun_akademik_check CHECK ((tahun_akademik ~ '^\d{4}/\d{4}$'::text))
);

ALTER TABLE public.lkps_kepuasan_pengguna ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.lkps_kepuasan_pengguna_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

CREATE TABLE public.lkps_kerjasama (
    id bigint NOT NULL,
    mitra text NOT NULL,
    jenis text NOT NULL,
    tingkat text NOT NULL,
    kegiatan text,
    tahun_mulai integer NOT NULL,
    tahun_selesai integer,
    tautan_bukti text,
    diperbarui timestamp with time zone DEFAULT now() NOT NULL,
    oleh text,
    manfaat text,
    tanggal_mulai date,
    tanggal_selesai date,
    jenis_bukti text,
    sembunyikan_publik boolean DEFAULT false NOT NULL,
    CONSTRAINT lkps_kerjasama_jenis_bukti_check CHECK (((jenis_bukti IS NULL) OR (jenis_bukti = ANY (ARRAY['surat_penugasan'::text, 'spk'::text, 'bukti_pelaksanaan'::text, 'lainnya'::text])))),
    CONSTRAINT lkps_kerjasama_jenis_check CHECK ((jenis = ANY (ARRAY['pendidikan'::text, 'penelitian'::text, 'pkm'::text]))),
    CONSTRAINT lkps_kerjasama_tahun_mulai_check CHECK (((tahun_mulai >= 1990) AND (tahun_mulai <= 2100))),
    CONSTRAINT lkps_kerjasama_tahun_selesai_check CHECK (((tahun_selesai >= 1990) AND (tahun_selesai <= 2100))),
    CONSTRAINT lkps_kerjasama_tanggal_check CHECK (((tanggal_selesai IS NULL) OR (tanggal_mulai IS NULL) OR (tanggal_selesai >= tanggal_mulai))),
    CONSTRAINT lkps_kerjasama_tautan_bukti_check CHECK ((tautan_bukti ~* '^https?://\S+$'::text)),
    CONSTRAINT lkps_kerjasama_tingkat_check CHECK ((tingkat = ANY (ARRAY['internasional'::text, 'nasional'::text, 'wilayah'::text])))
);

ALTER TABLE public.lkps_kerjasama ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.lkps_kerjasama_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

CREATE TABLE public.lkps_keuangan (
    id bigint NOT NULL,
    tahun_akademik text NOT NULL,
    pos text NOT NULL,
    dana_upps numeric,
    dana_ps numeric,
    keterangan text,
    diperbarui timestamp with time zone DEFAULT now() NOT NULL,
    oleh text,
    CONSTRAINT lkps_keuangan_dana_ps_check CHECK (((dana_ps IS NULL) OR (dana_ps >= (0)::numeric))),
    CONSTRAINT lkps_keuangan_dana_upps_check CHECK (((dana_upps IS NULL) OR (dana_upps >= (0)::numeric))),
    CONSTRAINT lkps_keuangan_keterangan_check CHECK (((keterangan IS NULL) OR (length(keterangan) <= 500))),
    CONSTRAINT lkps_keuangan_pos_check CHECK ((pos ~ '^[a-z0-9_]{2,60}$'::text)),
    CONSTRAINT lkps_keuangan_tahun_akademik_check CHECK ((tahun_akademik ~ '^\d{4}/\d{4}$'::text))
);

ALTER TABLE public.lkps_keuangan ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.lkps_keuangan_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

CREATE TABLE public.lkps_kohort_lulusan (
    id bigint NOT NULL,
    tahun_masuk integer NOT NULL,
    jumlah_masuk integer,
    lulus_3_5_sd_4_5 integer,
    lulus_4_5_sd_5_5 integer,
    lulus_5_5_sd_6_5 integer,
    lulus_6_5_sd_8 integer,
    bukti_url text,
    diperbarui timestamp with time zone DEFAULT now() NOT NULL,
    oleh text,
    CONSTRAINT lkps_kohort_lulusan_bukti_url_check CHECK ((bukti_url ~* '^https?://\S+$'::text)),
    CONSTRAINT lkps_kohort_lulusan_jumlah_masuk_check CHECK ((jumlah_masuk >= 0)),
    CONSTRAINT lkps_kohort_lulusan_lulus_3_5_sd_4_5_check CHECK ((lulus_3_5_sd_4_5 >= 0)),
    CONSTRAINT lkps_kohort_lulusan_lulus_4_5_sd_5_5_check CHECK ((lulus_4_5_sd_5_5 >= 0)),
    CONSTRAINT lkps_kohort_lulusan_lulus_5_5_sd_6_5_check CHECK ((lulus_5_5_sd_6_5 >= 0)),
    CONSTRAINT lkps_kohort_lulusan_lulus_6_5_sd_8_check CHECK ((lulus_6_5_sd_8 >= 0)),
    CONSTRAINT lkps_kohort_lulusan_tahun_masuk_check CHECK (((tahun_masuk >= 1990) AND (tahun_masuk <= 2100)))
);

ALTER TABLE public.lkps_kohort_lulusan ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.lkps_kohort_lulusan_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

CREATE TABLE public.lkps_luaran_mahasiswa (
    id bigint NOT NULL,
    tahun integer NOT NULL,
    bulan smallint,
    jenis text NOT NULL,
    judul text NOT NULL,
    nama_mahasiswa text,
    nim text,
    bukti_url text,
    diperbarui timestamp with time zone DEFAULT now() NOT NULL,
    oleh text,
    status_hki text,
    nomor text,
    tkt integer,
    CONSTRAINT lkps_luaran_mahasiswa_bukti_url_check CHECK ((bukti_url ~* '^https?://\S+$'::text)),
    CONSTRAINT lkps_luaran_mahasiswa_bulan_check CHECK (((bulan >= 1) AND (bulan <= 12))),
    CONSTRAINT lkps_luaran_mahasiswa_jenis_check CHECK ((jenis = ANY (ARRAY['paten'::text, 'paten_sederhana'::text, 'hak_cipta'::text, 'desain_industri'::text, 'merek'::text, 'ttg'::text, 'produk'::text, 'buku_isbn'::text, 'book_chapter'::text]))),
    CONSTRAINT lkps_luaran_mahasiswa_lkps26_check CHECK ((((status_hki IS NULL) OR (status_hki = ANY (ARRAY['registered'::text, 'granted'::text, 'komersial'::text]))) AND ((tkt IS NULL) OR ((tkt >= 1) AND (tkt <= 9))))),
    CONSTRAINT lkps_luaran_mahasiswa_tahun_check CHECK (((tahun >= 1990) AND (tahun <= 2100)))
);

ALTER TABLE public.lkps_luaran_mahasiswa ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.lkps_luaran_mahasiswa_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

CREATE TABLE public.lkps_mahasiswa_angkatan (
    id bigint NOT NULL,
    tahun_akademik text NOT NULL,
    daya_tampung integer,
    pendaftar integer,
    lulus_seleksi integer,
    afirmasi integer,
    transfer integer,
    asing integer,
    aktif integer,
    tidak_aktif integer,
    lulus integer,
    gagal integer,
    asing_penuh_waktu integer,
    asing_satu_semester integer,
    asing_pendek_kredit integer,
    asing_tanpa_kredit integer,
    keterangan text,
    diperbarui timestamp with time zone DEFAULT now() NOT NULL,
    oleh text,
    CONSTRAINT lkps_mahasiswa_angkatan_afirmasi_check CHECK ((afirmasi >= 0)),
    CONSTRAINT lkps_mahasiswa_angkatan_aktif_check CHECK ((aktif >= 0)),
    CONSTRAINT lkps_mahasiswa_angkatan_asing_check CHECK ((asing >= 0)),
    CONSTRAINT lkps_mahasiswa_angkatan_asing_pendek_kredit_check CHECK ((asing_pendek_kredit >= 0)),
    CONSTRAINT lkps_mahasiswa_angkatan_asing_penuh_waktu_check CHECK ((asing_penuh_waktu >= 0)),
    CONSTRAINT lkps_mahasiswa_angkatan_asing_satu_semester_check CHECK ((asing_satu_semester >= 0)),
    CONSTRAINT lkps_mahasiswa_angkatan_asing_tanpa_kredit_check CHECK ((asing_tanpa_kredit >= 0)),
    CONSTRAINT lkps_mahasiswa_angkatan_daya_tampung_check CHECK ((daya_tampung >= 0)),
    CONSTRAINT lkps_mahasiswa_angkatan_gagal_check CHECK ((gagal >= 0)),
    CONSTRAINT lkps_mahasiswa_angkatan_keterangan_check CHECK (((keterangan IS NULL) OR (length(keterangan) <= 500))),
    CONSTRAINT lkps_mahasiswa_angkatan_lulus_check CHECK ((lulus >= 0)),
    CONSTRAINT lkps_mahasiswa_angkatan_lulus_seleksi_check CHECK ((lulus_seleksi >= 0)),
    CONSTRAINT lkps_mahasiswa_angkatan_pendaftar_check CHECK ((pendaftar >= 0)),
    CONSTRAINT lkps_mahasiswa_angkatan_tahun_akademik_check CHECK ((tahun_akademik ~ '^\d{4}/\d{4}$'::text)),
    CONSTRAINT lkps_mahasiswa_angkatan_tidak_aktif_check CHECK ((tidak_aktif >= 0)),
    CONSTRAINT lkps_mahasiswa_angkatan_transfer_check CHECK ((transfer >= 0))
);

ALTER TABLE public.lkps_mahasiswa_angkatan ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.lkps_mahasiswa_angkatan_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

CREATE TABLE public.lkps_mahasiswa_ta (
    id bigint NOT NULL,
    tahun_akademik text NOT NULL,
    jumlah_mahasiswa_aktif integer,
    jumlah_lulusan integer,
    rerata_ipk_lulusan numeric,
    jumlah_mahasiswa_asing integer,
    rerata_masa_studi_tahun numeric,
    persen_lulus_tepat_waktu numeric,
    bukti_url text,
    diperbarui timestamp with time zone DEFAULT now() NOT NULL,
    oleh text,
    jumlah_mahasiswa_asing_penuh integer,
    jumlah_mahasiswa_asing_paruh integer,
    ipk_min numeric,
    ipk_maks numeric,
    CONSTRAINT lkps_mahasiswa_ta_bukti_url_check CHECK ((bukti_url ~* '^https?://\S+$'::text)),
    CONSTRAINT lkps_mahasiswa_ta_jumlah_lulusan_check CHECK ((jumlah_lulusan >= 0)),
    CONSTRAINT lkps_mahasiswa_ta_jumlah_mahasiswa_aktif_check CHECK ((jumlah_mahasiswa_aktif >= 0)),
    CONSTRAINT lkps_mahasiswa_ta_jumlah_mahasiswa_asing_check CHECK ((jumlah_mahasiswa_asing >= 0)),
    CONSTRAINT lkps_mahasiswa_ta_lkps26_check CHECK (((COALESCE(jumlah_mahasiswa_asing_penuh, 0) >= 0) AND (COALESCE(jumlah_mahasiswa_asing_paruh, 0) >= 0) AND ((ipk_min IS NULL) OR ((ipk_min >= (0)::numeric) AND (ipk_min <= (4)::numeric))) AND ((ipk_maks IS NULL) OR ((ipk_maks >= (0)::numeric) AND (ipk_maks <= (4)::numeric))) AND ((ipk_min IS NULL) OR (ipk_maks IS NULL) OR (ipk_min <= ipk_maks)))),
    CONSTRAINT lkps_mahasiswa_ta_persen_lulus_tepat_waktu_check CHECK (((persen_lulus_tepat_waktu >= (0)::numeric) AND (persen_lulus_tepat_waktu <= (100)::numeric))),
    CONSTRAINT lkps_mahasiswa_ta_rerata_ipk_lulusan_check CHECK (((rerata_ipk_lulusan >= (0)::numeric) AND (rerata_ipk_lulusan <= (4)::numeric))),
    CONSTRAINT lkps_mahasiswa_ta_rerata_masa_studi_tahun_check CHECK (((rerata_masa_studi_tahun >= (0)::numeric) AND (rerata_masa_studi_tahun <= (15)::numeric))),
    CONSTRAINT lkps_mahasiswa_ta_tahun_akademik_check CHECK ((tahun_akademik ~ '^\d{4}/\d{4}$'::text))
);

ALTER TABLE public.lkps_mahasiswa_ta ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.lkps_mahasiswa_ta_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

CREATE TABLE public.lkps_penggunaan_dana (
    id bigint NOT NULL,
    tahun_akademik text NOT NULL,
    jenis text NOT NULL,
    dana_upps numeric,
    dana_ps numeric,
    diperbarui timestamp with time zone DEFAULT now() NOT NULL,
    oleh text,
    CONSTRAINT lkps_penggunaan_dana_dana_ps_check CHECK (((dana_ps IS NULL) OR (dana_ps >= (0)::numeric))),
    CONSTRAINT lkps_penggunaan_dana_dana_upps_check CHECK (((dana_upps IS NULL) OR (dana_upps >= (0)::numeric))),
    CONSTRAINT lkps_penggunaan_dana_jenis_check CHECK ((jenis = ANY (ARRAY['biaya_dosen'::text, 'biaya_tendik'::text, 'operasional_pembelajaran'::text, 'operasional_tidak_langsung'::text, 'operasional_luar_pt'::text, 'investasi'::text, 'kemahasiswaan'::text, 'penelitian'::text, 'pkm'::text]))),
    CONSTRAINT lkps_penggunaan_dana_tahun_akademik_check CHECK ((tahun_akademik ~ '^\d{4}/\d{4}$'::text))
);

ALTER TABLE public.lkps_penggunaan_dana ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.lkps_penggunaan_dana_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

CREATE TABLE public.lkps_peta_jalan (
    id bigint NOT NULL,
    jenis text NOT NULL,
    judul text NOT NULL,
    tahun_mulai integer,
    tahun_selesai integer,
    keterangan text,
    urutan integer DEFAULT 100 NOT NULL,
    oleh text,
    diperbarui timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT lkps_peta_jalan_jenis_check CHECK ((jenis = ANY (ARRAY['penelitian'::text, 'pkm'::text]))),
    CONSTRAINT lkps_peta_jalan_tahun_check CHECK (((tahun_mulai IS NULL) OR (tahun_selesai IS NULL) OR (tahun_selesai >= tahun_mulai))),
    CONSTRAINT lkps_peta_jalan_tahun_mulai_check CHECK (((tahun_mulai >= 2000) AND (tahun_mulai <= 2100))),
    CONSTRAINT lkps_peta_jalan_tahun_selesai_check CHECK (((tahun_selesai >= 2000) AND (tahun_selesai <= 2100)))
);

ALTER TABLE public.lkps_peta_jalan ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.lkps_peta_jalan_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

CREATE TABLE public.lkps_prasarana (
    id bigint NOT NULL,
    prasarana text NOT NULL,
    jumlah_prasarana integer,
    alat text,
    jumlah_standar integer,
    jumlah_dimiliki integer,
    kepemilikan text,
    kondisi text,
    urutan integer DEFAULT 100 NOT NULL,
    diperbarui timestamp with time zone DEFAULT now() NOT NULL,
    oleh text,
    CONSTRAINT lkps_prasarana_jumlah_dimiliki_check CHECK (((jumlah_dimiliki IS NULL) OR (jumlah_dimiliki >= 0))),
    CONSTRAINT lkps_prasarana_jumlah_prasarana_check CHECK (((jumlah_prasarana IS NULL) OR (jumlah_prasarana >= 0))),
    CONSTRAINT lkps_prasarana_jumlah_standar_check CHECK (((jumlah_standar IS NULL) OR (jumlah_standar >= 0))),
    CONSTRAINT lkps_prasarana_kepemilikan_check CHECK (((kepemilikan IS NULL) OR (kepemilikan = ANY (ARRAY['sendiri'::text, 'sewa'::text])))),
    CONSTRAINT lkps_prasarana_kondisi_check CHECK (((kondisi IS NULL) OR (kondisi = ANY (ARRAY['terawat'::text, 'tidak_terawat'::text]))))
);

ALTER TABLE public.lkps_prasarana ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.lkps_prasarana_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

CREATE TABLE public.lkps_prestasi_mahasiswa (
    id bigint NOT NULL,
    nama_mahasiswa text,
    nim text,
    nama_kegiatan text NOT NULL,
    penyelenggara text,
    bidang text NOT NULL,
    bulan smallint,
    tingkat text NOT NULL,
    capaian text,
    tahun integer NOT NULL,
    nidn_pembimbing text,
    tautan_bukti text,
    diperbarui timestamp with time zone DEFAULT now() NOT NULL,
    oleh text,
    pembimbing text[] DEFAULT '{}'::text[] NOT NULL,
    status text DEFAULT 'terverifikasi'::text NOT NULL,
    catatan text,
    dilaporkan_oleh uuid,
    dibuat timestamp with time zone DEFAULT now() NOT NULL,
    tampil_nama boolean DEFAULT false NOT NULL,
    cerita text,
    sembunyikan_publik boolean DEFAULT false NOT NULL,
    CONSTRAINT lkps_prestasi_mahasiswa_bidang_check CHECK ((bidang = ANY (ARRAY['akademik'::text, 'non_akademik'::text]))),
    CONSTRAINT lkps_prestasi_mahasiswa_bulan_check CHECK (((bulan >= 1) AND (bulan <= 12))),
    CONSTRAINT lkps_prestasi_mahasiswa_cerita_check CHECK (((cerita IS NULL) OR (length(cerita) <= 600))),
    CONSTRAINT lkps_prestasi_mahasiswa_tahun_check CHECK (((tahun >= 1990) AND (tahun <= 2100))),
    CONSTRAINT lkps_prestasi_mahasiswa_tautan_bukti_check CHECK ((tautan_bukti ~* '^https?://\S+$'::text)),
    CONSTRAINT lkps_prestasi_mahasiswa_tingkat_check CHECK ((tingkat = ANY (ARRAY['internasional'::text, 'nasional'::text, 'wilayah_lokal'::text]))),
    CONSTRAINT lkps_prestasi_status_check CHECK ((status = ANY (ARRAY['diajukan'::text, 'terverifikasi'::text, 'ditolak'::text])))
);

ALTER TABLE public.lkps_prestasi_mahasiswa ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.lkps_prestasi_mahasiswa_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

CREATE TABLE public.lkps_prodi_upps (
    id bigint NOT NULL,
    jenis_program text NOT NULL,
    nama_prodi text NOT NULL,
    diakreditasi boolean DEFAULT false NOT NULL,
    status_akreditasi text,
    nomor_sk text,
    tanggal_sk date,
    tanggal_kedaluwarsa date,
    mahasiswa_ts2 integer,
    mahasiswa_ts1 integer,
    mahasiswa_ts integer,
    urutan integer DEFAULT 100 NOT NULL,
    diperbarui timestamp with time zone DEFAULT now() NOT NULL,
    oleh text,
    CONSTRAINT lkps_prodi_upps_mahasiswa_ts1_check CHECK (((mahasiswa_ts1 IS NULL) OR (mahasiswa_ts1 >= 0))),
    CONSTRAINT lkps_prodi_upps_mahasiswa_ts2_check CHECK (((mahasiswa_ts2 IS NULL) OR (mahasiswa_ts2 >= 0))),
    CONSTRAINT lkps_prodi_upps_mahasiswa_ts_check CHECK (((mahasiswa_ts IS NULL) OR (mahasiswa_ts >= 0))),
    CONSTRAINT lkps_prodi_upps_status_akreditasi_check CHECK (((status_akreditasi IS NULL) OR (status_akreditasi = ANY (ARRAY['unggul'::text, 'a'::text, 'baik_sekali'::text, 'b'::text, 'baik'::text, 'c'::text, 'minimum'::text, 'tidak_terakreditasi'::text]))))
);

ALTER TABLE public.lkps_prodi_upps ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.lkps_prodi_upps_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

CREATE TABLE public.lkps_publikasi_mahasiswa (
    id bigint NOT NULL,
    tahun integer NOT NULL,
    judul text NOT NULL,
    nama_mahasiswa text,
    nim text,
    jenis text,
    tingkat text,
    indeksasi text,
    bulan smallint,
    bukti_url text,
    diperbarui timestamp with time zone DEFAULT now() NOT NULL,
    oleh text,
    CONSTRAINT lkps_publikasi_mahasiswa_bukti_url_check CHECK ((bukti_url ~* '^https?://\S+$'::text)),
    CONSTRAINT lkps_publikasi_mahasiswa_bulan_check CHECK (((bulan >= 1) AND (bulan <= 12))),
    CONSTRAINT lkps_publikasi_mahasiswa_indeksasi_check CHECK ((indeksasi = ANY (ARRAY['scopus'::text, 'wos'::text, 'bereputasi'::text, 'sinta'::text, 'tidak_terindeks'::text]))),
    CONSTRAINT lkps_publikasi_mahasiswa_jenis_check CHECK ((jenis = ANY (ARRAY['jurnal'::text, 'prosiding'::text, 'buku'::text, 'lainnya'::text]))),
    CONSTRAINT lkps_publikasi_mahasiswa_tahun_check CHECK (((tahun >= 1990) AND (tahun <= 2100)))
);

ALTER TABLE public.lkps_publikasi_mahasiswa ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.lkps_publikasi_mahasiswa_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

CREATE TABLE public.lkps_sarana_standar (
    id bigint NOT NULL,
    jenis text NOT NULL,
    kategori text,
    nama text NOT NULL,
    lokasi text,
    ukuran text,
    nama_standar text,
    occupancy text,
    standar_ditetapkan text,
    ukuran_eksisting text,
    urutan integer DEFAULT 100 NOT NULL,
    diperbarui timestamp with time zone DEFAULT now() NOT NULL,
    oleh text,
    CONSTRAINT lkps_sarana_standar_jenis_check CHECK ((jenis = ANY (ARRAY['belajar'::text, 'kerja'::text, 'diseminasi'::text, 'kesejahteraan'::text]))),
    CONSTRAINT lkps_sarana_standar_kategori_belajar CHECK (((jenis <> 'belajar'::text) OR (kategori IS NOT NULL))),
    CONSTRAINT lkps_sarana_standar_kategori_check CHECK (((kategori IS NULL) OR (kategori = ANY (ARRAY['perabot'::text, 'media'::text, 'kenyamanan'::text, 'administrasi'::text, 'k3'::text])))),
    CONSTRAINT lkps_sarana_standar_lokasi_check CHECK (((lokasi IS NULL) OR (length(lokasi) <= 200))),
    CONSTRAINT lkps_sarana_standar_nama_check CHECK (((length(btrim(nama)) >= 1) AND (length(btrim(nama)) <= 300))),
    CONSTRAINT lkps_sarana_standar_nama_standar_check CHECK (((nama_standar IS NULL) OR (length(nama_standar) <= 500))),
    CONSTRAINT lkps_sarana_standar_occupancy_check CHECK (((occupancy IS NULL) OR (length(occupancy) <= 300))),
    CONSTRAINT lkps_sarana_standar_standar_ditetapkan_check CHECK (((standar_ditetapkan IS NULL) OR (length(standar_ditetapkan) <= 300))),
    CONSTRAINT lkps_sarana_standar_ukuran_check CHECK (((ukuran IS NULL) OR (length(ukuran) <= 300))),
    CONSTRAINT lkps_sarana_standar_ukuran_eksisting_check CHECK (((ukuran_eksisting IS NULL) OR (length(ukuran_eksisting) <= 300)))
);

ALTER TABLE public.lkps_sarana_standar ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.lkps_sarana_standar_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

CREATE TABLE public.lkps_spmi_ppepp (
    id bigint NOT NULL,
    tahap text NOT NULL,
    dokumen_id bigint,
    audit_dokumen_id bigint,
    rtm_dokumen_id bigint,
    peningkatan_dokumen_id bigint,
    keterangan text,
    diperbarui timestamp with time zone DEFAULT now() NOT NULL,
    oleh text,
    CONSTRAINT lkps_spmi_ppepp_tahap_check CHECK ((tahap = ANY (ARRAY['penetapan'::text, 'pelaksanaan'::text, 'evaluasi'::text, 'pengendalian'::text, 'peningkatan'::text])))
);

ALTER TABLE public.lkps_spmi_ppepp ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.lkps_spmi_ppepp_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

CREATE TABLE public.lkps_target_kinerja (
    id bigint NOT NULL,
    jenis text NOT NULL,
    bidang text,
    nama text NOT NULL,
    butir smallint,
    satuan text,
    arah text DEFAULT 'minimal'::text NOT NULL,
    target numeric,
    capaian numeric,
    tahun_ts integer NOT NULL,
    tujuan_strategis text,
    dampak text,
    daya_saing text,
    analisis text,
    urutan integer DEFAULT 100 NOT NULL,
    oleh text,
    diperbarui timestamp with time zone DEFAULT now() NOT NULL,
    sumber text,
    rencana_perbaikan text,
    standar_id bigint,
    CONSTRAINT lkps_target_kinerja_arah_check CHECK ((arah = ANY (ARRAY['minimal'::text, 'maksimal'::text]))),
    CONSTRAINT lkps_target_kinerja_bidang_check CHECK ((bidang = ANY (ARRAY['pendidikan'::text, 'penelitian'::text, 'pkm'::text, 'tata_kelola'::text, 'lainnya'::text]))),
    CONSTRAINT lkps_target_kinerja_butir_rentang CHECK (((butir IS NULL) OR ((butir >= 1) AND (butir <= 999)))),
    CONSTRAINT lkps_target_kinerja_jenis_check CHECK ((jenis = ANY (ARRAY['iku'::text, 'ikt'::text]))),
    CONSTRAINT lkps_target_kinerja_sumber_check CHECK (((sumber IS NULL) OR (sumber ~ '^[a-z0-9_]{2,40}$'::text))),
    CONSTRAINT lkps_target_kinerja_tahun_ts_check CHECK (((tahun_ts >= 2000) AND (tahun_ts <= 2100)))
);

ALTER TABLE public.lkps_target_kinerja ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.lkps_target_kinerja_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

CREATE TABLE public.lkps_tendik (
    id bigint NOT NULL,
    nama text NOT NULL,
    jabatan text,
    pendidikan text,
    sertifikat text,
    unit_kerja text,
    aktif boolean DEFAULT true NOT NULL,
    diperbarui timestamp with time zone DEFAULT now() NOT NULL,
    oleh text,
    status_kerja text DEFAULT 'tetap'::text NOT NULL,
    laboratorium_id bigint,
    boleh_tampil boolean DEFAULT false NOT NULL,
    CONSTRAINT lkps_tendik_jabatan_check CHECK (((jabatan IS NULL) OR (jabatan = ANY (ARRAY['admin_prodi'::text, 'laboran'::text, 'asisten_lab'::text, 'teknisi'::text, 'administrator_sistem'::text, 'lainnya'::text])))),
    CONSTRAINT lkps_tendik_pendidikan_check CHECK (((pendidikan IS NULL) OR (pendidikan = ANY (ARRAY['s3'::text, 's2'::text, 's1'::text, 'd4'::text, 'd3'::text, 'd2'::text, 'd1'::text, 'sma_smk'::text])))),
    CONSTRAINT lkps_tendik_status_kerja_check CHECK ((status_kerja = ANY (ARRAY['tetap'::text, 'kontrak'::text, 'magang'::text]))),
    CONSTRAINT lkps_tendik_unit_kerja_check CHECK (((unit_kerja IS NULL) OR (unit_kerja = ANY (ARRAY['upps'::text, 'prodi'::text, 'institusi'::text]))))
);

ALTER TABLE public.lkps_tendik ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.lkps_tendik_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

CREATE TABLE public.lkps_tracer_lulusan (
    id bigint NOT NULL,
    tahun_lulus integer NOT NULL,
    jumlah_lulusan integer,
    jumlah_terlacak integer,
    rata_rata_waktu_tunggu_bulan numeric,
    bekerja_sesuai_bidang integer,
    kerja_internasional integer,
    kerja_nasional integer,
    kerja_wilayah integer,
    bukti_url text,
    diperbarui timestamp with time zone DEFAULT now() NOT NULL,
    oleh text,
    wt_kurang_3 integer,
    wt_3_18 integer,
    wt_lebih_18 integer,
    kesesuaian_rendah integer,
    kesesuaian_sedang integer,
    kesesuaian_tinggi integer,
    pengguna_tanggapan integer,
    CONSTRAINT lkps_tracer_lulusan_bekerja_sesuai_bidang_check CHECK ((bekerja_sesuai_bidang >= 0)),
    CONSTRAINT lkps_tracer_lulusan_bukti_url_check CHECK ((bukti_url ~* '^https?://\S+$'::text)),
    CONSTRAINT lkps_tracer_lulusan_jumlah_lulusan_check CHECK ((jumlah_lulusan >= 0)),
    CONSTRAINT lkps_tracer_lulusan_jumlah_terlacak_check CHECK ((jumlah_terlacak >= 0)),
    CONSTRAINT lkps_tracer_lulusan_kerja_internasional_check CHECK ((kerja_internasional >= 0)),
    CONSTRAINT lkps_tracer_lulusan_kerja_nasional_check CHECK ((kerja_nasional >= 0)),
    CONSTRAINT lkps_tracer_lulusan_kerja_wilayah_check CHECK ((kerja_wilayah >= 0)),
    CONSTRAINT lkps_tracer_lulusan_lkps26_check CHECK (((COALESCE(wt_kurang_3, 0) >= 0) AND (COALESCE(wt_3_18, 0) >= 0) AND (COALESCE(wt_lebih_18, 0) >= 0) AND (COALESCE(kesesuaian_rendah, 0) >= 0) AND (COALESCE(kesesuaian_sedang, 0) >= 0) AND (COALESCE(kesesuaian_tinggi, 0) >= 0))),
    CONSTRAINT lkps_tracer_lulusan_rata_rata_waktu_tunggu_bulan_check CHECK ((rata_rata_waktu_tunggu_bulan >= (0)::numeric)),
    CONSTRAINT lkps_tracer_lulusan_tahun_lulus_check CHECK (((tahun_lulus >= 1990) AND (tahun_lulus <= 2100))),
    CONSTRAINT lkps_tracer_pengguna_check CHECK (((pengguna_tanggapan IS NULL) OR (pengguna_tanggapan >= 0)))
);

ALTER TABLE public.lkps_tracer_lulusan ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.lkps_tracer_lulusan_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

CREATE TABLE public.lkps_vmts (
    id bigint NOT NULL,
    jenis text NOT NULL,
    visi text,
    misi text,
    tujuan text,
    strategi text,
    nomor_sk text,
    tautan text,
    diperbarui timestamp with time zone DEFAULT now() NOT NULL,
    oleh text,
    CONSTRAINT lkps_vmts_jenis_check CHECK ((jenis = ANY (ARRAY['pt'::text, 'upps'::text, 'ps'::text]))),
    CONSTRAINT lkps_vmts_tautan_check CHECK (((tautan IS NULL) OR (tautan ~* '^https?://\S+$'::text)))
);

ALTER TABLE public.lkps_vmts ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.lkps_vmts_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

CREATE TABLE public.lowongan (
    id bigint NOT NULL,
    judul text NOT NULL,
    organisasi text NOT NULL,
    jenis text DEFAULT 'kerja'::text NOT NULL,
    bidang text,
    lokasi text,
    deskripsi text,
    syarat text,
    cara_melamar text,
    tautan text,
    kontak_email text,
    batas date,
    sumber text DEFAULT 'lainnya'::text NOT NULL,
    kerjasama_id bigint,
    pemangku_id bigint,
    status text DEFAULT 'tayang'::text NOT NULL,
    pengusul_nama text,
    pengusul_email text,
    catatan text,
    diusulkan timestamp with time zone,
    tayang_pada timestamp with time zone,
    oleh text,
    diperbarui timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT lowongan_bidang_check CHECK (((bidang IS NULL) OR (length(bidang) <= 120))),
    CONSTRAINT lowongan_cara_melamar_check CHECK (((cara_melamar IS NULL) OR (length(cara_melamar) <= 1000))),
    CONSTRAINT lowongan_catatan_check CHECK (((catatan IS NULL) OR (length(catatan) <= 1000))),
    CONSTRAINT lowongan_check CHECK (((tautan IS NOT NULL) OR (kontak_email IS NOT NULL) OR (length(btrim(COALESCE(cara_melamar, ''::text))) >= 5))),
    CONSTRAINT lowongan_deskripsi_check CHECK (((deskripsi IS NULL) OR (length(deskripsi) <= 4000))),
    CONSTRAINT lowongan_jenis_check CHECK ((jenis = ANY (ARRAY['kerja'::text, 'magang'::text, 'lainnya'::text]))),
    CONSTRAINT lowongan_judul_check CHECK (((length(btrim(judul)) >= 3) AND (length(btrim(judul)) <= 200))),
    CONSTRAINT lowongan_kontak_email_check CHECK (((kontak_email IS NULL) OR (kontak_email ~ '^[^@\s]+@[^@\s]+\.[^@\s]+$'::text))),
    CONSTRAINT lowongan_lokasi_check CHECK (((lokasi IS NULL) OR (length(lokasi) <= 200))),
    CONSTRAINT lowongan_organisasi_check CHECK (((length(btrim(organisasi)) >= 2) AND (length(btrim(organisasi)) <= 200))),
    CONSTRAINT lowongan_pengusul_email_check CHECK (((pengusul_email IS NULL) OR (length(pengusul_email) <= 200))),
    CONSTRAINT lowongan_pengusul_nama_check CHECK (((pengusul_nama IS NULL) OR (length(pengusul_nama) <= 120))),
    CONSTRAINT lowongan_status_check CHECK ((status = ANY (ARRAY['usulan'::text, 'tayang'::text, 'tutup'::text, 'ditolak'::text]))),
    CONSTRAINT lowongan_sumber_check CHECK ((sumber = ANY (ARRAY['mitra'::text, 'alumni'::text, 'pemangku'::text, 'dosen'::text, 'lainnya'::text]))),
    CONSTRAINT lowongan_syarat_check CHECK (((syarat IS NULL) OR (length(syarat) <= 3000))),
    CONSTRAINT lowongan_tautan_check CHECK (((tautan IS NULL) OR (tautan ~* '^https://\S+$'::text)))
);

ALTER TABLE public.lowongan ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.lowongan_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

CREATE TABLE public.mahasiswa (
    nim text NOT NULL,
    nama text NOT NULL,
    email text,
    angkatan integer,
    diperbarui timestamp with time zone DEFAULT now() NOT NULL,
    lulus_periode text,
    CONSTRAINT mahasiswa_angkatan_check CHECK (((angkatan IS NULL) OR ((angkatan >= 2000) AND (angkatan <= 2100)))),
    CONSTRAINT mahasiswa_email_check CHECK (((email IS NULL) OR (length(email) <= 200))),
    CONSTRAINT mahasiswa_lulus_periode_cek CHECK (((lulus_periode IS NULL) OR (lulus_periode ~ '^20[0-9]{2}-(0[1-9]|1[0-2])$'::text))),
    CONSTRAINT mahasiswa_nama_check CHECK (((length(btrim(nama)) >= 1) AND (length(btrim(nama)) <= 200))),
    CONSTRAINT mahasiswa_nim_check CHECK ((nim ~ '^[0-9]{6,15}$'::text))
);

CREATE TABLE public.mahasiswa_semester (
    nim text NOT NULL,
    ts integer NOT NULL,
    semester text NOT NULL,
    sks_total integer,
    ipk numeric(3,2),
    wali_id uuid,
    diimpor timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT mahasiswa_semester_ipk_check CHECK (((ipk IS NULL) OR ((ipk >= (0)::numeric) AND (ipk <= (4)::numeric)))),
    CONSTRAINT mahasiswa_semester_semester_check CHECK ((semester = ANY (ARRAY['Ganjil'::text, 'Genap'::text]))),
    CONSTRAINT mahasiswa_semester_sks_total_check CHECK (((sks_total IS NULL) OR ((sks_total >= 0) AND (sks_total <= 400)))),
    CONSTRAINT mahasiswa_semester_ts_check CHECK (((ts >= 2000) AND (ts <= 2100)))
);

CREATE TABLE public.masukan_mahasiswa (
    id bigint NOT NULL,
    jenis text NOT NULL,
    isi text NOT NULL,
    nama text,
    email text,
    status text DEFAULT 'baru'::text NOT NULL,
    catatan text,
    dikirim timestamp with time zone DEFAULT now() NOT NULL,
    diubah timestamp with time zone,
    diubah_oleh text,
    kategori text,
    kode text,
    tindak_publik text,
    selesai_pada timestamp with time zone,
    CONSTRAINT masukan_mahasiswa_catatan_check CHECK (((catatan IS NULL) OR (length(catatan) <= 4000))),
    CONSTRAINT masukan_mahasiswa_email_check CHECK (((email IS NULL) OR (length(email) <= 200))),
    CONSTRAINT masukan_mahasiswa_isi_check CHECK (((length(btrim(isi)) >= 10) AND (length(btrim(isi)) <= 3000))),
    CONSTRAINT masukan_mahasiswa_jenis_check CHECK ((jenis = ANY (ARRAY['tanya'::text, 'masukan'::text, 'pengaduan'::text]))),
    CONSTRAINT masukan_mahasiswa_kategori_check CHECK (((kategori IS NULL) OR (kategori = ANY (ARRAY['perkuliahan'::text, 'fasilitas'::text, 'layanan'::text, 'perilaku'::text, 'lain'::text])))),
    CONSTRAINT masukan_mahasiswa_nama_check CHECK (((nama IS NULL) OR (length(nama) <= 120))),
    CONSTRAINT masukan_mahasiswa_status_check CHECK ((status = ANY (ARRAY['baru'::text, 'ditindaklanjuti'::text, 'selesai'::text]))),
    CONSTRAINT masukan_mahasiswa_tindak_publik_check CHECK (((tindak_publik IS NULL) OR (length(tindak_publik) <= 1000)))
);

CREATE SEQUENCE public.masukan_mahasiswa_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;

ALTER SEQUENCE public.masukan_mahasiswa_id_seq OWNED BY public.masukan_mahasiswa.id;

CREATE TABLE public.mhs_ajakan_terkirim (
    pengajuan_id bigint NOT NULL,
    jenis text NOT NULL,
    acuan timestamp with time zone NOT NULL,
    dikirim timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT mhs_ajakan_terkirim_jenis_check CHECK ((jenis = ANY (ARRAY['draf1'::text, 'draf2'::text, 'nilai'::text])))
);

CREATE TABLE public.mhs_email_alt (
    nim text NOT NULL,
    email text,
    calon text,
    calon_hash text,
    calon_dikirim timestamp with time zone,
    oleh text DEFAULT 'mahasiswa'::text NOT NULL,
    diperbarui timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT mhs_email_alt_calon_check CHECK (((calon IS NULL) OR ((calon = lower(calon)) AND (calon ~ '^[^@\s]+@[^@\s]+\.[^@\s]+$'::text)))),
    CONSTRAINT mhs_email_alt_email_check CHECK (((email IS NULL) OR ((email = lower(email)) AND (email ~ '^[^@\s]+@[^@\s]+\.[^@\s]+$'::text)))),
    CONSTRAINT mhs_email_alt_nim_check CHECK ((nim ~ '^[0-9]{6,15}$'::text))
);

CREATE TABLE public.mhs_email_alt_riwayat (
    id bigint NOT NULL,
    nim text NOT NULL,
    email text,
    aksi text NOT NULL,
    oleh text NOT NULL,
    waktu timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT mhs_email_alt_riwayat_aksi_check CHECK ((aksi = ANY (ARRAY['diminta'::text, 'aktif'::text, 'dicabut'::text])))
);

ALTER TABLE public.mhs_email_alt_riwayat ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.mhs_email_alt_riwayat_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

CREATE TABLE public.mhs_kabar_antre (
    id bigint NOT NULL,
    pengajuan_id bigint NOT NULL,
    dibuat timestamp with time zone DEFAULT now() NOT NULL,
    ke text NOT NULL,
    balas text,
    subjek text NOT NULL,
    isi text NOT NULL,
    selesai timestamp with time zone,
    lewat boolean
);

ALTER TABLE public.mhs_kabar_antre ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.mhs_kabar_antre_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

CREATE TABLE public.mk_koordinator_semester (
    kurikulum text NOT NULL,
    kode_mk text NOT NULL,
    tahun_akademik text NOT NULL,
    semester text NOT NULL,
    koordinator_nidn text,
    dicatat timestamp with time zone DEFAULT now() NOT NULL,
    oleh text,
    CONSTRAINT mk_koordinator_semester_semester_check CHECK ((semester = ANY (ARRAY['Ganjil'::text, 'Genap'::text]))),
    CONSTRAINT mk_koordinator_semester_tahun_akademik_check CHECK ((tahun_akademik ~ '^\d{4}/\d{4}$'::text))
);

CREATE TABLE public.mk_padanan_sah (
    kurikulum_lama text NOT NULL,
    kurikulum_baru text NOT NULL,
    status text DEFAULT 'draf'::text NOT NULL,
    usulan jsonb,
    sah_pada timestamp with time zone,
    sah_oleh uuid,
    sah_nama text,
    tetap_pada timestamp with time zone,
    tetap_oleh uuid,
    tetap_nama text,
    terbit jsonb,
    terbit_pada timestamp with time zone,
    revisi integer DEFAULT 0 NOT NULL,
    catatan text,
    diperbarui timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT mk_padanan_sah_catatan_check CHECK (((catatan IS NULL) OR (length(catatan) <= 2000))),
    CONSTRAINT mk_padanan_sah_check CHECK ((kurikulum_lama <> kurikulum_baru)),
    CONSTRAINT mk_padanan_sah_kurikulum_baru_check CHECK ((kurikulum_baru ~ '^K[0-9]{2}$'::text)),
    CONSTRAINT mk_padanan_sah_kurikulum_lama_check CHECK ((kurikulum_lama ~ '^K[0-9]{2}$'::text)),
    CONSTRAINT mk_padanan_sah_status_check CHECK ((status = ANY (ARRAY['draf'::text, 'disahkan'::text, 'ditetapkan'::text])))
);

CREATE TABLE public.mk_padanan_sah_log (
    id bigint NOT NULL,
    kurikulum_lama text NOT NULL,
    kurikulum_baru text NOT NULL,
    aksi text NOT NULL,
    oleh_id uuid,
    oleh_nama text,
    catatan text,
    revisi integer,
    pada timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT mk_padanan_sah_log_aksi_check CHECK ((aksi = ANY (ARRAY['sahkan'::text, 'tetapkan'::text, 'kembalikan'::text, 'berubah'::text]))),
    CONSTRAINT mk_padanan_sah_log_catatan_check CHECK (((catatan IS NULL) OR (length(catatan) <= 2000)))
);

ALTER TABLE public.mk_padanan_sah_log ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.mk_padanan_sah_log_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

CREATE TABLE public.mk_rps (
    kurikulum text NOT NULL,
    kode_mk text NOT NULL,
    data jsonb NOT NULL,
    status text DEFAULT 'draf'::text NOT NULL,
    oleh text,
    diperbarui timestamp with time zone DEFAULT now() NOT NULL,
    revisi integer DEFAULT 0 NOT NULL,
    sah jsonb,
    sah_pada timestamp with time zone,
    sah_oleh uuid,
    sah_atas_nama uuid,
    tetap_pada timestamp with time zone,
    tetap_oleh uuid,
    tetap_atas_nama uuid,
    kode_verifikasi uuid,
    CONSTRAINT mk_rps_data_check CHECK (((jsonb_typeof(data) = 'object'::text) AND ((data ->> 'versi'::text) = '1'::text) AND (pg_column_size(data) <= 300000))),
    CONSTRAINT mk_rps_status_check CHECK ((status = ANY (ARRAY['draf'::text, 'diajukan'::text, 'dikembalikan'::text, 'disahkan'::text])))
);

CREATE TABLE public.mk_rps_pengesahan (
    id bigint NOT NULL,
    kurikulum text NOT NULL,
    kode_mk text NOT NULL,
    aksi text NOT NULL,
    oleh_id uuid,
    oleh_nama text,
    catatan text,
    revisi integer,
    waktu timestamp with time zone DEFAULT now() NOT NULL,
    penyusun_sendiri boolean DEFAULT false NOT NULL,
    atas_nama_id uuid,
    atas_nama_nama text,
    CONSTRAINT mk_rps_pengesahan_aksi_check CHECK ((aksi = ANY (ARRAY['ajukan'::text, 'kembalikan'::text, 'sahkan'::text, 'tetapkan'::text]))),
    CONSTRAINT mk_rps_pengesahan_catatan_check CHECK (((catatan IS NULL) OR (length(catatan) <= 2000)))
);

ALTER TABLE public.mk_rps_pengesahan ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.mk_rps_pengesahan_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

CREATE TABLE public.mk_rps_review (
    id bigint NOT NULL,
    kurikulum text NOT NULL,
    kode_mk text NOT NULL,
    reviewer_id uuid NOT NULL,
    ditunjuk_oleh uuid,
    ditunjuk_pada timestamp with time zone DEFAULT now() NOT NULL,
    skor jsonb DEFAULT '{}'::jsonb NOT NULL,
    catatan jsonb DEFAULT '{}'::jsonb NOT NULL,
    umum text,
    kesimpulan text,
    revisi integer,
    sidik text,
    kirim_pada timestamp with time zone,
    diperbarui timestamp with time zone DEFAULT now() NOT NULL,
    tanggapan jsonb DEFAULT '{}'::jsonb NOT NULL,
    tanggapan_umum text,
    tanggapan_pada timestamp with time zone,
    tanggapan_oleh uuid,
    dikabari_pada timestamp with time zone,
    CONSTRAINT mk_rps_review_catatan_check CHECK (((jsonb_typeof(catatan) = 'object'::text) AND (pg_column_size(catatan) <= 60000))),
    CONSTRAINT mk_rps_review_kesimpulan_check CHECK (((kesimpulan IS NULL) OR (kesimpulan = ANY (ARRAY['layak'::text, 'perbaikan_kecil'::text, 'perbaikan_besar'::text])))),
    CONSTRAINT mk_rps_review_skor_check CHECK (((jsonb_typeof(skor) = 'object'::text) AND (pg_column_size(skor) <= 20000))),
    CONSTRAINT mk_rps_review_tanggapan_check CHECK (((jsonb_typeof(tanggapan) = 'object'::text) AND (pg_column_size(tanggapan) <= 60000))),
    CONSTRAINT mk_rps_review_tanggapan_umum_check CHECK (((tanggapan_umum IS NULL) OR (length(tanggapan_umum) <= 8000))),
    CONSTRAINT mk_rps_review_umum_check CHECK (((umum IS NULL) OR (length(umum) <= 8000)))
);

ALTER TABLE public.mk_rps_review ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.mk_rps_review_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

CREATE TABLE public.mk_rps_riwayat (
    id bigint NOT NULL,
    kurikulum text NOT NULL,
    kode_mk text NOT NULL,
    data jsonb NOT NULL,
    status text,
    oleh text,
    waktu timestamp with time zone DEFAULT now() NOT NULL
);

ALTER TABLE public.mk_rps_riwayat ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.mk_rps_riwayat_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

CREATE TABLE public.mk_rps_tinjauan (
    id bigint NOT NULL,
    kurikulum text NOT NULL,
    kode_mk text NOT NULL,
    tahun_akademik text NOT NULL,
    semester text NOT NULL,
    term_order integer GENERATED ALWAYS AS (public.term_urut(tahun_akademik, semester)) STORED,
    data jsonb NOT NULL,
    keputusan text,
    status text DEFAULT 'draf'::text NOT NULL,
    rps_dasar jsonb,
    disetujui_pada timestamp with time zone,
    disetujui_oleh uuid,
    oleh text,
    diperbarui timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT mk_rps_tinjauan_data_check CHECK (((jsonb_typeof(data) = 'object'::text) AND ((data ->> 'versi'::text) = '1'::text) AND (pg_column_size(data) <= 100000))),
    CONSTRAINT mk_rps_tinjauan_keputusan_check CHECK (((keputusan IS NULL) OR (keputusan = ANY (ARRAY['tetap'::text, 'revisi'::text, 'tidak_berlanjut'::text])))),
    CONSTRAINT mk_rps_tinjauan_semester_check CHECK ((semester = ANY (ARRAY['Ganjil'::text, 'Genap'::text]))),
    CONSTRAINT mk_rps_tinjauan_status_check CHECK ((status = ANY (ARRAY['draf'::text, 'diajukan'::text, 'dikembalikan'::text, 'disetujui'::text]))),
    CONSTRAINT mk_rps_tinjauan_tahun_akademik_check CHECK ((tahun_akademik ~ '^\d{4}/\d{4}$'::text))
);

ALTER TABLE public.mk_rps_tinjauan ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.mk_rps_tinjauan_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

CREATE TABLE public.mk_rps_tinjauan_log (
    id bigint NOT NULL,
    tinjauan_id bigint NOT NULL,
    aksi text NOT NULL,
    oleh_id uuid,
    oleh_nama text,
    catatan text,
    penyusun_sendiri boolean DEFAULT false NOT NULL,
    waktu timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT mk_rps_tinjauan_log_aksi_check CHECK ((aksi = ANY (ARRAY['ajukan'::text, 'kembalikan'::text, 'setujui'::text]))),
    CONSTRAINT mk_rps_tinjauan_log_catatan_check CHECK (((catatan IS NULL) OR (length(catatan) <= 2000)))
);

ALTER TABLE public.mk_rps_tinjauan_log ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.mk_rps_tinjauan_log_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

CREATE TABLE public.mk_rps_ttd (
    id bigint NOT NULL,
    kurikulum text NOT NULL,
    kode_mk text NOT NULL,
    url text NOT NULL,
    nama text,
    revisi integer,
    oleh text,
    waktu timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT mk_rps_ttd_nama_check CHECK (((nama IS NULL) OR (length(nama) <= 200))),
    CONSTRAINT mk_rps_ttd_url_check CHECK ((url ~* '^https://\S+$'::text))
);

ALTER TABLE public.mk_rps_ttd ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.mk_rps_ttd_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

CREATE TABLE public.mk_silabus (
    kurikulum text NOT NULL,
    kode_mk text NOT NULL,
    data jsonb NOT NULL,
    status text DEFAULT 'draf'::text NOT NULL,
    revisi integer DEFAULT 0 NOT NULL,
    sah jsonb,
    sah_pada timestamp with time zone,
    sah_oleh uuid,
    oleh text,
    diperbarui timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT mk_silabus_data_check CHECK (((jsonb_typeof(data) = 'object'::text) AND ((data ->> 'versi'::text) = '1'::text) AND (pg_column_size(data) <= 100000))),
    CONSTRAINT mk_silabus_status_check CHECK ((status = ANY (ARRAY['draf'::text, 'diajukan'::text, 'dikembalikan'::text, 'disahkan'::text])))
);

CREATE TABLE public.mk_silabus_log (
    id bigint NOT NULL,
    kurikulum text NOT NULL,
    kode_mk text NOT NULL,
    aksi text NOT NULL,
    oleh_id uuid,
    oleh_nama text,
    catatan text,
    revisi integer,
    waktu timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT mk_silabus_log_aksi_check CHECK ((aksi = ANY (ARRAY['impor'::text, 'ajukan'::text, 'kembalikan'::text, 'sahkan'::text]))),
    CONSTRAINT mk_silabus_log_catatan_check CHECK (((catatan IS NULL) OR (length(catatan) <= 2000)))
);

ALTER TABLE public.mk_silabus_log ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.mk_silabus_log_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

CREATE TABLE public.mk_struktur (
    kurikulum text NOT NULL,
    kode_mk text NOT NULL,
    data jsonb NOT NULL,
    oleh text,
    diperbarui timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT mk_struktur_data_check CHECK (((jsonb_typeof(data) = 'object'::text) AND ((data ->> 'versi'::text) = '1'::text) AND (jsonb_typeof((data -> 'cpmk'::text)) = 'array'::text) AND (jsonb_typeof((data -> 'sub'::text)) = 'array'::text) AND (jsonb_typeof((data -> 'asesmen'::text)) = 'array'::text) AND (jsonb_typeof((data -> 'bobot'::text)) = 'object'::text) AND (jsonb_array_length((data -> 'cpmk'::text)) <= 10) AND (jsonb_array_length((data -> 'sub'::text)) <= 50) AND (jsonb_array_length((data -> 'asesmen'::text)) <= 50) AND (pg_column_size(data) <= 300000)))
);

CREATE TABLE public.mk_struktur_riwayat (
    id bigint NOT NULL,
    kurikulum text NOT NULL,
    kode_mk text NOT NULL,
    data jsonb NOT NULL,
    oleh text,
    waktu timestamp with time zone DEFAULT now() NOT NULL
);

ALTER TABLE public.mk_struktur_riwayat ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.mk_struktur_riwayat_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

CREATE TABLE public.pemakaian_halaman (
    tanggal date NOT NULL,
    halaman text NOT NULL,
    dosen_id uuid NOT NULL,
    peran text,
    jabatan text[] DEFAULT '{}'::text[] NOT NULL,
    n integer DEFAULT 1 NOT NULL,
    CONSTRAINT pemakaian_halaman_halaman_check CHECK ((halaman ~ '^[a-z0-9._-]{1,80}$'::text))
);

CREATE TABLE public.pemakaian_harian (
    tanggal date NOT NULL,
    db_mb numeric NOT NULL,
    storage_mb numeric,
    dicatat timestamp with time zone DEFAULT now() NOT NULL
);

CREATE TABLE public.pemangku (
    id bigint NOT NULL,
    nama text NOT NULL,
    organisasi text,
    jabatan text,
    kategori text DEFAULT 'industri'::text NOT NULL,
    email text,
    anggota_forum boolean DEFAULT false NOT NULL,
    periode_mulai date,
    periode_selesai date,
    aktif boolean DEFAULT true NOT NULL,
    catatan text,
    oleh text,
    diperbarui timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT pemangku_catatan_check CHECK (((catatan IS NULL) OR (length(catatan) <= 1000))),
    CONSTRAINT pemangku_check CHECK (((periode_selesai IS NULL) OR (periode_mulai IS NULL) OR (periode_selesai >= periode_mulai))),
    CONSTRAINT pemangku_email_check CHECK (((email IS NULL) OR (email ~ '^[^@\s]+@[^@\s]+\.[^@\s]+$'::text))),
    CONSTRAINT pemangku_jabatan_check CHECK (((jabatan IS NULL) OR (length(jabatan) <= 120))),
    CONSTRAINT pemangku_kategori_check CHECK ((kategori = ANY (ARRAY['industri'::text, 'alumni'::text, 'pengguna_lulusan'::text, 'asosiasi_profesi'::text, 'pemerintah'::text, 'akademisi'::text, 'lainnya'::text]))),
    CONSTRAINT pemangku_nama_check CHECK (((length(btrim(nama)) >= 2) AND (length(btrim(nama)) <= 120))),
    CONSTRAINT pemangku_organisasi_check CHECK (((organisasi IS NULL) OR (length(organisasi) <= 200)))
);

ALTER TABLE public.pemangku ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.pemangku_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

CREATE TABLE public.pemangku_masukan (
    id bigint NOT NULL,
    tanggal date NOT NULL,
    pemangku_id bigint,
    sumber_nama text,
    sumber_kategori text,
    rapat_id bigint,
    saluran text DEFAULT 'forum'::text NOT NULL,
    topik text NOT NULL,
    isi text NOT NULL,
    status text DEFAULT 'baru'::text NOT NULL,
    tindak_lanjut text,
    alasan text,
    pj_dosen_id uuid,
    tenggat date,
    bukti_url text,
    oleh text,
    diperbarui timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT pemangku_masukan_alasan_check CHECK (((alasan IS NULL) OR (length(alasan) <= 1000))),
    CONSTRAINT pemangku_masukan_bukti_url_check CHECK (((bukti_url IS NULL) OR (bukti_url ~* '^https://\S+$'::text))),
    CONSTRAINT pemangku_masukan_check CHECK (((pemangku_id IS NOT NULL) OR (sumber_nama IS NOT NULL))),
    CONSTRAINT pemangku_masukan_check1 CHECK (((status <> 'tidak_diadopsi'::text) OR (length(btrim(COALESCE(alasan, ''::text))) >= 5))),
    CONSTRAINT pemangku_masukan_check2 CHECK (((status <> 'diadopsi'::text) OR (length(btrim(COALESCE(tindak_lanjut, ''::text))) >= 5))),
    CONSTRAINT pemangku_masukan_isi_check CHECK (((length(btrim(isi)) >= 5) AND (length(btrim(isi)) <= 2000))),
    CONSTRAINT pemangku_masukan_saluran_check CHECK ((saluran = ANY (ARRAY['forum'::text, 'rapat'::text, 'survei'::text, 'kunjungan'::text, 'email'::text, 'lainnya'::text]))),
    CONSTRAINT pemangku_masukan_status_check CHECK ((status = ANY (ARRAY['baru'::text, 'dikaji'::text, 'diadopsi'::text, 'tidak_diadopsi'::text]))),
    CONSTRAINT pemangku_masukan_sumber_kategori_check CHECK (((sumber_kategori IS NULL) OR (sumber_kategori = ANY (ARRAY['industri'::text, 'alumni'::text, 'pengguna_lulusan'::text, 'asosiasi_profesi'::text, 'pemerintah'::text, 'akademisi'::text, 'mahasiswa'::text, 'lainnya'::text])))),
    CONSTRAINT pemangku_masukan_sumber_nama_check CHECK (((sumber_nama IS NULL) OR (length(sumber_nama) <= 200))),
    CONSTRAINT pemangku_masukan_tindak_lanjut_check CHECK (((tindak_lanjut IS NULL) OR (length(tindak_lanjut) <= 2000))),
    CONSTRAINT pemangku_masukan_topik_check CHECK ((topik = ANY (ARRAY['vmts'::text, 'kurikulum'::text, 'cpl'::text, 'pembelajaran'::text, 'penelitian_pkm'::text, 'sarana'::text, 'kerja_sama'::text, 'lulusan'::text, 'lainnya'::text])))
);

ALTER TABLE public.pemangku_masukan ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.pemangku_masukan_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

ALTER TABLE public.pengajuan_berkas ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.pengajuan_berkas_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

ALTER TABLE public.pengajuan_mahasiswa ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.pengajuan_mahasiswa_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

CREATE TABLE public.pengajuan_riwayat (
    id bigint NOT NULL,
    pengajuan_id bigint NOT NULL,
    status text NOT NULL,
    oleh text NOT NULL,
    catatan text,
    waktu timestamp with time zone DEFAULT now() NOT NULL,
    tahap text DEFAULT 'pengajuan'::text NOT NULL,
    CONSTRAINT pengajuan_riwayat_catatan_check CHECK (((catatan IS NULL) OR (length(catatan) <= 2000)))
);

ALTER TABLE public.pengajuan_riwayat ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.pengajuan_riwayat_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

CREATE TABLE public.pengajuan_token_lain (
    token_hash text NOT NULL,
    pengajuan_id bigint NOT NULL,
    asal_id bigint NOT NULL,
    dibuat timestamp with time zone DEFAULT now() NOT NULL
);

CREATE TABLE public.pengaturan (
    kunci text NOT NULL,
    nilai numeric,
    keterangan text
);

CREATE TABLE public.pengelola_prodi (
    id bigint NOT NULL,
    jabatan text NOT NULL,
    nidn text,
    nama text,
    urutan integer DEFAULT 100 NOT NULL,
    oleh text,
    diperbarui timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT pengelola_prodi_check CHECK (((nidn IS NOT NULL) OR (nama IS NOT NULL))),
    CONSTRAINT pengelola_prodi_jabatan_check CHECK (((length(btrim(jabatan)) >= 3) AND (length(btrim(jabatan)) <= 120))),
    CONSTRAINT pengelola_prodi_nama_check CHECK (((nama IS NULL) OR ((length(btrim(nama)) >= 3) AND (length(btrim(nama)) <= 160)))),
    CONSTRAINT pengelola_prodi_nidn_check CHECK (((nidn IS NULL) OR (length(nidn) <= 20)))
);

ALTER TABLE public.pengelola_prodi ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.pengelola_prodi_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

CREATE TABLE public.pengumuman_mahasiswa (
    id bigint NOT NULL,
    judul text NOT NULL,
    isi text DEFAULT ''::text NOT NULL,
    berlaku_sampai date,
    oleh text,
    dibuat timestamp with time zone DEFAULT now() NOT NULL,
    diperbarui timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT pengumuman_mahasiswa_isi_check CHECK ((length(isi) <= 4000)),
    CONSTRAINT pengumuman_mahasiswa_judul_check CHECK (((length(btrim(judul)) >= 1) AND (length(btrim(judul)) <= 200)))
);

CREATE SEQUENCE public.pengumuman_mahasiswa_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;

ALTER SEQUENCE public.pengumuman_mahasiswa_id_seq OWNED BY public.pengumuman_mahasiswa.id;

CREATE TABLE public.peringatan_keamanan (
    id bigint NOT NULL,
    waktu timestamp with time zone DEFAULT now() NOT NULL,
    jenis text NOT NULL,
    oleh text NOT NULL,
    rinci text NOT NULL,
    dikirim timestamp with time zone,
    CONSTRAINT peringatan_keamanan_jenis_check CHECK ((jenis = ANY (ARRAY['akun_baru'::text, 'peran'::text, 'email'::text, 'akun_dihapus'::text, 'koordinator'::text, 'hapus_massal'::text])))
);

ALTER TABLE public.peringatan_keamanan ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.peringatan_keamanan_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

CREATE TABLE public.perwalian_catatan (
    id bigint NOT NULL,
    nim text NOT NULL,
    ts integer NOT NULL,
    semester text NOT NULL,
    tanggal date NOT NULL,
    jenis text DEFAULT 'lainnya'::text NOT NULL,
    cara text DEFAULT 'tatap_muka'::text NOT NULL,
    topik text NOT NULL,
    tindak_lanjut text,
    dosen_id uuid NOT NULL,
    dibuat timestamp with time zone DEFAULT now() NOT NULL,
    diperbarui timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT perwalian_catatan_cara_check CHECK ((cara = ANY (ARRAY['tatap_muka'::text, 'daring'::text]))),
    CONSTRAINT perwalian_catatan_jenis_check CHECK ((jenis = ANY (ARRAY['awal'::text, 'tengah'::text, 'akhir'::text, 'lainnya'::text]))),
    CONSTRAINT perwalian_catatan_tindak_lanjut_check CHECK (((tindak_lanjut IS NULL) OR (length(tindak_lanjut) <= 2000))),
    CONSTRAINT perwalian_catatan_topik_check CHECK (((length(btrim(topik)) >= 3) AND (length(btrim(topik)) <= 2000)))
);

ALTER TABLE public.perwalian_catatan ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.perwalian_catatan_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

CREATE TABLE public.pintasan_saya (
    dosen_id uuid NOT NULL,
    halaman text[] DEFAULT '{}'::text[] NOT NULL,
    diperbarui timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT pintasan_saya_halaman_check CHECK ((cardinality(halaman) <= 24))
);

CREATE TABLE public.portofolio_berkas (
    id bigint NOT NULL,
    tahun_akademik text NOT NULL,
    semester text NOT NULL,
    kurikulum text NOT NULL,
    kode_mk text NOT NULL,
    kelas text,
    komponen text NOT NULL,
    asesmen text,
    nama_berkas text,
    url text NOT NULL,
    oleh text,
    diunggah timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT portofolio_berkas_asesmen_check CHECK (((asesmen IS NULL) OR ((length(asesmen) >= 1) AND (length(asesmen) <= 100)))),
    CONSTRAINT portofolio_berkas_check CHECK (((komponen = 'lainnya'::text) OR ((komponen = ANY (ARRAY['materi'::text, 'soal'::text, 'kunci'::text, 'rubrik'::text])) = (kelas IS NULL)))),
    CONSTRAINT portofolio_berkas_kelas_check CHECK (((kelas IS NULL) OR ((length(kelas) >= 1) AND (length(kelas) <= 10)))),
    CONSTRAINT portofolio_berkas_komponen_check CHECK ((komponen = ANY (ARRAY['materi'::text, 'soal'::text, 'kunci'::text, 'rubrik'::text, 'contoh_tinggi'::text, 'contoh_sedang'::text, 'contoh_rendah'::text, 'presensi'::text, 'bap'::text, 'lainnya'::text]))),
    CONSTRAINT portofolio_berkas_nama_berkas_check CHECK (((nama_berkas IS NULL) OR (length(nama_berkas) <= 200))),
    CONSTRAINT portofolio_berkas_semester_check CHECK ((semester = ANY (ARRAY['Ganjil'::text, 'Genap'::text]))),
    CONSTRAINT portofolio_berkas_tahun_akademik_check CHECK ((tahun_akademik ~ '^\d{4}/\d{4}$'::text)),
    CONSTRAINT portofolio_berkas_url_check CHECK ((url ~* '^https://'::text))
);

ALTER TABLE public.portofolio_berkas ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.portofolio_berkas_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

CREATE TABLE public.potret_skor (
    id bigint NOT NULL,
    diambil timestamp with time zone DEFAULT now() NOT NULL,
    bulan date NOT NULL,
    otomatis boolean DEFAULT false NOT NULL,
    ts integer NOT NULL,
    na numeric NOT NULL,
    na_maks numeric,
    cakupan numeric,
    status text,
    butir_terisi integer,
    butir_total integer,
    skor jsonb DEFAULT '{}'::jsonb NOT NULL,
    syarat jsonb DEFAULT '{}'::jsonb NOT NULL,
    catatan text,
    oleh text,
    CONSTRAINT potret_skor_bulan_check CHECK ((EXTRACT(day FROM bulan) = (1)::numeric)),
    CONSTRAINT potret_skor_butir_terisi_check CHECK ((butir_terisi >= 0)),
    CONSTRAINT potret_skor_butir_total_check CHECK ((butir_total >= 0)),
    CONSTRAINT potret_skor_cakupan_check CHECK (((cakupan >= (0)::numeric) AND (cakupan <= (100)::numeric))),
    CONSTRAINT potret_skor_catatan_check CHECK ((length(catatan) <= 200)),
    CONSTRAINT potret_skor_na_check CHECK (((na >= (0)::numeric) AND (na <= (400)::numeric))),
    CONSTRAINT potret_skor_na_maks_check CHECK (((na_maks >= (0)::numeric) AND (na_maks <= (400)::numeric))),
    CONSTRAINT potret_skor_skor_check CHECK ((jsonb_typeof(skor) = 'object'::text)),
    CONSTRAINT potret_skor_status_check CHECK ((length(status) <= 80)),
    CONSTRAINT potret_skor_syarat_check CHECK ((jsonb_typeof(syarat) = 'object'::text)),
    CONSTRAINT potret_skor_ts_check CHECK (((ts >= 2000) AND (ts <= 2100)))
);

ALTER TABLE public.potret_skor ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.potret_skor_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

CREATE TABLE public.profil_prodi (
    id smallint DEFAULT 1 NOT NULL,
    sejarah text,
    sambutan text,
    penyambut_nidn text,
    oleh text,
    diperbarui timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT profil_prodi_id_check CHECK ((id = 1)),
    CONSTRAINT profil_prodi_penyambut_nidn_check CHECK (((penyambut_nidn IS NULL) OR (length(penyambut_nidn) <= 20))),
    CONSTRAINT profil_prodi_sambutan_check CHECK (((sambutan IS NULL) OR (length(sambutan) <= 2500))),
    CONSTRAINT profil_prodi_sejarah_check CHECK (((sejarah IS NULL) OR (length(sejarah) <= 4000)))
);

CREATE TABLE public.rapat (
    id bigint NOT NULL,
    judul text NOT NULL,
    jenis text DEFAULT 'rapat_prodi'::text NOT NULL,
    tanggal date NOT NULL,
    mulai time without time zone,
    selesai time without time zone,
    tempat text,
    pimpinan text,
    notulis text,
    agenda text,
    pembahasan text,
    terbatas boolean DEFAULT false NOT NULL,
    status text DEFAULT 'draf'::text NOT NULL,
    dokumen_id bigint,
    token_hadir text,
    hadir_sampai timestamp with time zone,
    dibuat_oleh uuid NOT NULL,
    oleh text,
    dibuat timestamp with time zone DEFAULT now() NOT NULL,
    diperbarui timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT rapat_jenis_check CHECK ((jenis ~ '^[a-z0-9_]{2,40}$'::text)),
    CONSTRAINT rapat_judul_check CHECK (((length(judul) >= 1) AND (length(judul) <= 300))),
    CONSTRAINT rapat_status_check CHECK ((status = ANY (ARRAY['draf'::text, 'final'::text]))),
    CONSTRAINT rapat_token_hadir_check CHECK (((token_hadir IS NULL) OR (length(token_hadir) >= 32)))
);

ALTER TABLE public.rapat ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.rapat_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

CREATE TABLE public.rapat_peserta (
    id bigint NOT NULL,
    rapat_id bigint NOT NULL,
    dosen_id uuid,
    nama text NOT NULL,
    instansi text,
    peran text DEFAULT 'peserta'::text NOT NULL,
    hadir boolean DEFAULT true NOT NULL,
    cara text DEFAULT 'dicatat'::text NOT NULL,
    klien uuid,
    waktu timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT rapat_peserta_cara_check CHECK ((cara = ANY (ARRAY['dicatat'::text, 'daring'::text]))),
    CONSTRAINT rapat_peserta_instansi_check CHECK (((instansi IS NULL) OR (length(instansi) <= 160))),
    CONSTRAINT rapat_peserta_nama_check CHECK (((length(TRIM(BOTH FROM nama)) >= 2) AND (length(TRIM(BOTH FROM nama)) <= 120))),
    CONSTRAINT rapat_peserta_peran_check CHECK ((peran = ANY (ARRAY['pimpinan'::text, 'notulis'::text, 'narasumber'::text, 'peserta'::text])))
);

ALTER TABLE public.rapat_peserta ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.rapat_peserta_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

CREATE TABLE public.rapat_tindak (
    id bigint NOT NULL,
    rapat_id bigint NOT NULL,
    urutan integer DEFAULT 1 NOT NULL,
    keputusan text NOT NULL,
    pj_dosen_id uuid,
    pj_nama text,
    tenggat date,
    status text DEFAULT 'terbuka'::text NOT NULL,
    tanggal_selesai date,
    catatan text,
    diperbarui timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT rapat_tindak_keputusan_check CHECK ((length(TRIM(BOTH FROM keputusan)) >= 2)),
    CONSTRAINT rapat_tindak_status_check CHECK ((status = ANY (ARRAY['terbuka'::text, 'proses'::text, 'selesai'::text, 'batal'::text])))
);

ALTER TABLE public.rapat_tindak ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.rapat_tindak_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

CREATE TABLE public.ref_bidang_keahlian (
    id bigint NOT NULL,
    kode text NOT NULL,
    nama text NOT NULL,
    nama_en text NOT NULL,
    cakupan text,
    urutan integer DEFAULT 100 NOT NULL,
    aktif boolean DEFAULT true NOT NULL,
    oleh text,
    diperbarui timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT ref_bidang_keahlian_kode_check CHECK ((kode ~ '^[A-Z]{3}$'::text))
);

ALTER TABLE public.ref_bidang_keahlian ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.ref_bidang_keahlian_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

CREATE TABLE public.ref_cpl (
    id bigint NOT NULL,
    kurikulum text NOT NULL,
    kode text NOT NULL,
    ranah text,
    rumusan text NOT NULL,
    rumusan_en text,
    indikator text,
    urutan integer DEFAULT 100 NOT NULL,
    oleh text,
    diperbarui timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT ref_cpl_indikator_check CHECK (((indikator IS NULL) OR (length(indikator) <= 5000))),
    CONSTRAINT ref_cpl_kode_check CHECK ((kode ~ '^[A-Za-z0-9.-]{1,10}$'::text)),
    CONSTRAINT ref_cpl_kurikulum_check CHECK ((kurikulum ~ '^K[0-9]{2}$'::text)),
    CONSTRAINT ref_cpl_ranah_check CHECK (((ranah IS NULL) OR (length(ranah) <= 100))),
    CONSTRAINT ref_cpl_rumusan_check CHECK (((length(rumusan) >= 1) AND (length(rumusan) <= 2000))),
    CONSTRAINT ref_cpl_rumusan_en_check CHECK (((rumusan_en IS NULL) OR (length(rumusan_en) <= 2000)))
);

ALTER TABLE public.ref_cpl ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.ref_cpl_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

CREATE TABLE public.ref_cpl_korelasi (
    id bigint NOT NULL,
    kurikulum_asal text NOT NULL,
    cpl_asal text NOT NULL,
    kurikulum_tujuan text NOT NULL,
    cpl_tujuan text NOT NULL,
    tingkat text NOT NULL,
    alasan text,
    status text DEFAULT 'usulan'::text NOT NULL,
    oleh text,
    diperbarui timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT ref_cpl_korelasi_alasan_check CHECK (((alasan IS NULL) OR (length(alasan) <= 1000))),
    CONSTRAINT ref_cpl_korelasi_check CHECK ((kurikulum_asal <> kurikulum_tujuan)),
    CONSTRAINT ref_cpl_korelasi_status_check CHECK ((status = ANY (ARRAY['usulan'::text, 'disetujui'::text]))),
    CONSTRAINT ref_cpl_korelasi_tingkat_check CHECK ((tingkat = ANY (ARRAY['setara'::text, 'sebagian'::text])))
);

ALTER TABLE public.ref_cpl_korelasi ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.ref_cpl_korelasi_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

CREATE TABLE public.ref_kata_visi (
    kata text NOT NULL
);

CREATE TABLE public.ref_kategori_publikasi (
    kode text NOT NULL,
    nama text NOT NULL,
    tingkat_lkps text NOT NULL,
    indeksasi_lkps text,
    lembar_lkps text,
    aktif boolean DEFAULT true NOT NULL,
    urutan integer DEFAULT 0 NOT NULL,
    CONSTRAINT ref_kategori_publikasi_tingkat_lkps_check CHECK ((tingkat_lkps = ANY (ARRAY['internasional'::text, 'nasional'::text, 'wilayah_lokal'::text])))
);

CREATE TABLE public.ref_kelompok_dana (
    kode text NOT NULL,
    nama text NOT NULL,
    urutan integer DEFAULT 0 NOT NULL
);

CREATE TABLE public.ref_mata_kuliah (
    kode text NOT NULL,
    nama text NOT NULL,
    sks numeric,
    semester integer,
    inti boolean DEFAULT false NOT NULL,
    aktif boolean DEFAULT true NOT NULL,
    urutan integer DEFAULT 100 NOT NULL,
    id bigint NOT NULL,
    sks_kuliah numeric,
    sks_seminar numeric,
    sks_praktikum numeric,
    rps_ada boolean,
    rps_url text,
    unit_penyelenggara text,
    basic_science boolean DEFAULT false NOT NULL,
    capstone boolean DEFAULT false NOT NULL,
    capstone_cakupan text,
    capstone_pendukung text[] DEFAULT '{}'::text[] NOT NULL,
    pengampu text[] DEFAULT '{}'::text[] NOT NULL,
    oleh text,
    diperbarui timestamp with time zone DEFAULT now() NOT NULL,
    rps_9_komponen boolean,
    sifat text,
    kurikulum text NOT NULL,
    nama_en text,
    peminatan text,
    koordinator_nidn text,
    CONSTRAINT ref_mata_kuliah_koordinator_tim_check CHECK (((koordinator_nidn IS NULL) OR (koordinator_nidn = ANY (pengampu)))),
    CONSTRAINT ref_mata_kuliah_kurikulum_check CHECK ((kurikulum ~ '^K[0-9]{2}$'::text)),
    CONSTRAINT ref_mata_kuliah_nama_en_check CHECK (((nama_en IS NULL) OR (length(nama_en) <= 200))),
    CONSTRAINT ref_mata_kuliah_peminatan_check CHECK (((peminatan IS NULL) OR (peminatan ~ '^[A-Z0-9]{2,12}$'::text))),
    CONSTRAINT ref_mata_kuliah_semester_check CHECK (((semester IS NULL) OR ((semester >= 1) AND (semester <= 14)))),
    CONSTRAINT ref_mata_kuliah_sifat_check CHECK (((sifat IS NULL) OR (sifat = ANY (ARRAY['wajib'::text, 'pilihan'::text])))),
    CONSTRAINT ref_mata_kuliah_sks_check CHECK (((COALESCE(sks_kuliah, (0)::numeric) >= (0)::numeric) AND (COALESCE(sks_seminar, (0)::numeric) >= (0)::numeric) AND (COALESCE(sks_praktikum, (0)::numeric) >= (0)::numeric) AND (COALESCE(sks, (0)::numeric) >= (0)::numeric))),
    CONSTRAINT ref_mata_kuliah_unit_check CHECK (((unit_penyelenggara IS NULL) OR (unit_penyelenggara = ANY (ARRAY['universitas'::text, 'fakultas'::text, 'prodi'::text]))))
);

COMMENT ON COLUMN public.ref_mata_kuliah.koordinator_nidn IS 'Koordinator MK (158, pemilik 2026-11-23); salah satu anggota pengampu (tim). Ditetapkan Kaprodi aktif atau admin.';

ALTER TABLE public.ref_mata_kuliah ALTER COLUMN id ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME public.ref_mata_kuliah_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

CREATE TABLE public.ref_mk_cpl (
    id bigint NOT NULL,
    kurikulum text NOT NULL,
    kode_mk text NOT NULL,
    cpl text NOT NULL,
    indikator text,
    bobot numeric,
    oleh text,
    diperbarui timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT ref_mk_cpl_bobot_check CHECK (((bobot IS NULL) OR ((bobot > (0)::numeric) AND (bobot <= (100)::numeric)))),
    CONSTRAINT ref_mk_cpl_indikator_check CHECK (((indikator IS NULL) OR (length(indikator) <= 300)))
);

ALTER TABLE public.ref_mk_cpl ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.ref_mk_cpl_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

CREATE TABLE public.ref_mk_padanan (
    id bigint NOT NULL,
    kurikulum_lama text NOT NULL,
    kode_lama text NOT NULL,
    kurikulum_baru text,
    kode_baru text,
    model text,
    tidak_berlanjut boolean DEFAULT false NOT NULL,
    catatan text,
    oleh text,
    diperbarui timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT ref_mk_padanan_catatan_check CHECK (((catatan IS NULL) OR (length(catatan) <= 500))),
    CONSTRAINT ref_mk_padanan_check CHECK (((tidak_berlanjut = (kode_baru IS NULL)) AND ((kode_baru IS NULL) = (kurikulum_baru IS NULL)))),
    CONSTRAINT ref_mk_padanan_model_check CHECK (((model IS NULL) OR (model = ANY (ARRAY['1:1'::text, '1:2'::text, '2:1'::text, 'nama sama'::text]))))
);

ALTER TABLE public.ref_mk_padanan ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.ref_mk_padanan_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

CREATE TABLE public.ref_profil_lulusan (
    id bigint NOT NULL,
    kurikulum text NOT NULL,
    kode text NOT NULL,
    nama text NOT NULL,
    nama_en text,
    deskripsi text,
    cpl text,
    urutan integer DEFAULT 100 NOT NULL,
    oleh text,
    diperbarui timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT ref_profil_lulusan_cpl_check CHECK (((cpl IS NULL) OR (length(cpl) <= 300))),
    CONSTRAINT ref_profil_lulusan_deskripsi_check CHECK (((deskripsi IS NULL) OR (length(deskripsi) <= 3000))),
    CONSTRAINT ref_profil_lulusan_kode_check CHECK ((kode ~ '^[A-Za-z0-9.-]{1,10}$'::text)),
    CONSTRAINT ref_profil_lulusan_kurikulum_check CHECK ((kurikulum ~ '^K[0-9]{2}$'::text)),
    CONSTRAINT ref_profil_lulusan_nama_check CHECK (((length(btrim(nama)) >= 1) AND (length(btrim(nama)) <= 200))),
    CONSTRAINT ref_profil_lulusan_nama_en_check CHECK (((nama_en IS NULL) OR (length(nama_en) <= 200)))
);

ALTER TABLE public.ref_profil_lulusan ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.ref_profil_lulusan_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

CREATE TABLE public.ref_skema_dana (
    kode text NOT NULL,
    nama text NOT NULL,
    kelompok text NOT NULL,
    kategori text DEFAULT 'keduanya'::text NOT NULL,
    sumber_dana_lkps text NOT NULL,
    penyelenggara text,
    aktif boolean DEFAULT true NOT NULL,
    urutan integer DEFAULT 0 NOT NULL,
    catatan text,
    CONSTRAINT ref_skema_dana_kategori_check CHECK ((kategori = ANY (ARRAY['penelitian'::text, 'pkm'::text, 'keduanya'::text]))),
    CONSTRAINT ref_skema_dana_sumber_dana_lkps_check CHECK ((sumber_dana_lkps = ANY (ARRAY['mandiri'::text, 'perguruan_tinggi'::text, 'dalam_negeri'::text, 'luar_negeri'::text])))
);

CREATE TABLE public.ref_tema_peta_jalan (
    id bigint NOT NULL,
    nama text NOT NULL,
    jenis text DEFAULT 'keduanya'::text NOT NULL,
    keterangan text,
    aktif boolean DEFAULT true NOT NULL,
    urutan integer DEFAULT 100 NOT NULL,
    oleh text,
    diperbarui timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT ref_tema_peta_jalan_jenis_check CHECK ((jenis = ANY (ARRAY['penelitian'::text, 'pkm'::text, 'keduanya'::text])))
);

ALTER TABLE public.ref_tema_peta_jalan ALTER COLUMN id ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME public.ref_tema_peta_jalan_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

CREATE TABLE public.ref_topik_keahlian (
    id bigint NOT NULL,
    kode text NOT NULL,
    bidang text NOT NULL,
    nama text NOT NULL,
    nama_en text NOT NULL,
    sinonim text,
    padanan text,
    urutan integer DEFAULT 100 NOT NULL,
    aktif boolean DEFAULT true NOT NULL,
    oleh text,
    diperbarui timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT ref_topik_keahlian_kode_check CHECK ((kode ~ '^[A-Z]{3}[0-9]{2,3}$'::text))
);

ALTER TABLE public.ref_topik_keahlian ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.ref_topik_keahlian_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

CREATE TABLE public.sdm_rencana (
    id bigint NOT NULL,
    dosen_id uuid,
    tendik_id bigint,
    jenis text NOT NULL,
    uraian text NOT NULL,
    tahun_target integer NOT NULL,
    status text DEFAULT 'rencana'::text NOT NULL,
    selesai_pada date,
    dana text,
    bukti_url text,
    catatan text,
    oleh text,
    diperbarui timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT sdm_rencana_bukti_url_check CHECK (((bukti_url IS NULL) OR (bukti_url ~* '^https://\S+$'::text))),
    CONSTRAINT sdm_rencana_catatan_check CHECK (((catatan IS NULL) OR (length(catatan) <= 1000))),
    CONSTRAINT sdm_rencana_check CHECK (((dosen_id IS NULL) <> (tendik_id IS NULL))),
    CONSTRAINT sdm_rencana_check1 CHECK (((status <> 'selesai'::text) OR (selesai_pada IS NOT NULL))),
    CONSTRAINT sdm_rencana_dana_check CHECK (((dana IS NULL) OR (dana = ANY (ARRAY['prodi'::text, 'universitas'::text, 'hibah'::text, 'mandiri'::text, 'lainnya'::text])))),
    CONSTRAINT sdm_rencana_jenis_check CHECK ((jenis = ANY (ARRAY['studi_lanjut'::text, 'sertifikasi'::text, 'pelatihan'::text, 'jabatan'::text, 'lainnya'::text]))),
    CONSTRAINT sdm_rencana_status_check CHECK ((status = ANY (ARRAY['rencana'::text, 'berjalan'::text, 'selesai'::text, 'batal'::text]))),
    CONSTRAINT sdm_rencana_tahun_target_check CHECK (((tahun_target >= 2015) AND (tahun_target <= 2045))),
    CONSTRAINT sdm_rencana_uraian_check CHECK (((length(btrim(uraian)) >= 3) AND (length(btrim(uraian)) <= 300)))
);

ALTER TABLE public.sdm_rencana ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.sdm_rencana_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

CREATE TABLE public.sidik_pdf (
    sidik text NOT NULL,
    sumber text NOT NULL,
    kode text NOT NULL,
    ket text NOT NULL,
    dibuat timestamp with time zone DEFAULT now() NOT NULL,
    oleh uuid,
    CONSTRAINT sidik_pdf_ket_check CHECK ((char_length(ket) <= 40)),
    CONSTRAINT sidik_pdf_kode_check CHECK ((kode ~ '^[0-9a-f-]{36}$'::text)),
    CONSTRAINT sidik_pdf_sidik_check CHECK ((sidik ~ '^[0-9a-f]{64}$'::text)),
    CONSTRAINT sidik_pdf_sumber_check CHECK ((sumber = ANY (ARRAY['ttd'::text, 'mhs'::text, 'yudisium'::text])))
);

CREATE TABLE public.soal_validasi (
    id bigint NOT NULL,
    tahun_akademik text NOT NULL,
    semester text NOT NULL,
    kurikulum text NOT NULL,
    kode_mk text NOT NULL,
    asesmen text NOT NULL,
    status text DEFAULT 'diajukan'::text NOT NULL,
    cek jsonb DEFAULT '{}'::jsonb NOT NULL,
    catatan text,
    diajukan_oleh text,
    diajukan_pada timestamp with time zone DEFAULT now() NOT NULL,
    validator_id uuid,
    divalidasi_pada timestamp with time zone,
    riwayat jsonb DEFAULT '[]'::jsonb NOT NULL,
    CONSTRAINT soal_validasi_asesmen_check CHECK (((length(btrim(asesmen)) >= 1) AND (length(btrim(asesmen)) <= 100))),
    CONSTRAINT soal_validasi_catatan_check CHECK (((catatan IS NULL) OR (length(catatan) <= 2000))),
    CONSTRAINT soal_validasi_cek_check CHECK ((jsonb_typeof(cek) = 'object'::text)),
    CONSTRAINT soal_validasi_riwayat_check CHECK ((jsonb_typeof(riwayat) = 'array'::text)),
    CONSTRAINT soal_validasi_semester_check CHECK ((semester = ANY (ARRAY['Ganjil'::text, 'Genap'::text]))),
    CONSTRAINT soal_validasi_status_check CHECK ((status = ANY (ARRAY['diajukan'::text, 'layak'::text, 'revisi'::text]))),
    CONSTRAINT soal_validasi_tahun_akademik_check CHECK ((tahun_akademik ~ '^\d{4}/\d{4}$'::text))
);

ALTER TABLE public.soal_validasi ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.soal_validasi_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

CREATE TABLE public.spmi_capaian (
    standar_id bigint NOT NULL,
    tahun_ts integer NOT NULL,
    target text,
    capaian text,
    status text,
    bukti_url text,
    dokumen_id bigint,
    analisis text,
    rencana text,
    oleh text,
    diperbarui timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT spmi_capaian_analisis_check CHECK (((analisis IS NULL) OR (length(analisis) <= 4000))),
    CONSTRAINT spmi_capaian_bukti_url_check CHECK (((bukti_url IS NULL) OR (bukti_url ~* '^https?://'::text))),
    CONSTRAINT spmi_capaian_capaian_check CHECK (((capaian IS NULL) OR (length(capaian) <= 4000))),
    CONSTRAINT spmi_capaian_rencana_check CHECK (((rencana IS NULL) OR (length(rencana) <= 4000))),
    CONSTRAINT spmi_capaian_status_check CHECK ((status = ANY (ARRAY['tercapai'::text, 'belum'::text, 'tidak_berlaku'::text]))),
    CONSTRAINT spmi_capaian_tahun_ts_check CHECK (((tahun_ts >= 2000) AND (tahun_ts <= 2100))),
    CONSTRAINT spmi_capaian_target_check CHECK (((target IS NULL) OR (length(target) <= 4000)))
);

CREATE TABLE public.spmi_standar (
    id bigint NOT NULL,
    kode text NOT NULL,
    induk text,
    sub text,
    lembar text,
    pernyataan text NOT NULL,
    luaran text,
    pic text,
    referensi text,
    asal text DEFAULT 'institusi'::text NOT NULL,
    dipantau boolean DEFAULT true NOT NULL,
    dokumen_id bigint,
    berlaku_sejak date,
    aktif boolean DEFAULT true NOT NULL,
    urutan integer DEFAULT 100 NOT NULL,
    oleh text,
    diperbarui timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT spmi_standar_asal_check CHECK ((asal = ANY (ARRAY['institusi'::text, 'prodi'::text]))),
    CONSTRAINT spmi_standar_induk_check CHECK (((induk IS NULL) OR (length(induk) <= 200))),
    CONSTRAINT spmi_standar_kode_check CHECK (((length(kode) >= 1) AND (length(kode) <= 30))),
    CONSTRAINT spmi_standar_lembar_check CHECK (((lembar IS NULL) OR (length(lembar) <= 100))),
    CONSTRAINT spmi_standar_luaran_check CHECK (((luaran IS NULL) OR (length(luaran) <= 8000))),
    CONSTRAINT spmi_standar_pernyataan_check CHECK (((length(pernyataan) >= 1) AND (length(pernyataan) <= 8000))),
    CONSTRAINT spmi_standar_pic_check CHECK (((pic IS NULL) OR (length(pic) <= 200))),
    CONSTRAINT spmi_standar_referensi_check CHECK (((referensi IS NULL) OR (length(referensi) <= 1000))),
    CONSTRAINT spmi_standar_sub_check CHECK (((sub IS NULL) OR (length(sub) <= 300)))
);

ALTER TABLE public.spmi_standar ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.spmi_standar_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

CREATE TABLE public.spmi_standar_revisi (
    id bigint NOT NULL,
    standar_id bigint NOT NULL,
    tanggal date NOT NULL,
    versi text,
    perubahan text NOT NULL,
    dasar text DEFAULT 'rtm'::text NOT NULL,
    rapat_id bigint,
    temuan_id bigint,
    dokumen_id bigint,
    oleh text,
    diperbarui timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT spmi_standar_revisi_dasar_check CHECK ((dasar = ANY (ARRAY['rtm'::text, 'ami'::text, 'evaluasi_capaian'::text, 'kebijakan'::text, 'lainnya'::text]))),
    CONSTRAINT spmi_standar_revisi_perubahan_check CHECK (((length(perubahan) >= 1) AND (length(perubahan) <= 4000))),
    CONSTRAINT spmi_standar_revisi_versi_check CHECK (((versi IS NULL) OR (length(versi) <= 30)))
);

ALTER TABLE public.spmi_standar_revisi ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.spmi_standar_revisi_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

CREATE TABLE public.status_sistem (
    kunci text NOT NULL,
    waktu timestamp with time zone DEFAULT now() NOT NULL,
    ok boolean DEFAULT true NOT NULL,
    isi jsonb DEFAULT '{}'::jsonb NOT NULL,
    CONSTRAINT status_sistem_kunci_check CHECK ((kunci ~ '^[a-z_]{3,40}$'::text))
);

CREATE TABLE public.surat (
    id bigint NOT NULL,
    jenis text NOT NULL,
    perihal text NOT NULL,
    tujuan text,
    isi text,
    dosen_ids uuid[] DEFAULT '{}'::uuid[] NOT NULL,
    pengajuan_id bigint,
    lampiran_url text,
    arsip_url text,
    status text DEFAULT 'draf'::text NOT NULL,
    nomor text,
    urut integer,
    tanggal date,
    penandatangan text,
    sah_pada timestamp with time zone,
    sah_oleh uuid,
    sah jsonb,
    kode_verifikasi uuid,
    catatan text,
    alasan_batal text,
    batal_pada timestamp with time zone,
    dibuat_oleh uuid,
    oleh text,
    diperbarui timestamp with time zone DEFAULT now() NOT NULL,
    kategori text,
    tahun_akademik text,
    semester text,
    rincian jsonb,
    CONSTRAINT surat_alasan_batal_check CHECK (((alasan_batal IS NULL) OR (length(alasan_batal) <= 1000))),
    CONSTRAINT surat_arsip_url_check CHECK (((arsip_url IS NULL) OR (arsip_url ~* '^https://\S+$'::text))),
    CONSTRAINT surat_catatan_check CHECK (((catatan IS NULL) OR (length(catatan) <= 2000))),
    CONSTRAINT surat_check CHECK (((status <> ALL (ARRAY['disahkan'::text, 'dibatalkan'::text, 'arsip'::text])) OR ((nomor IS NOT NULL) AND (tanggal IS NOT NULL)))),
    CONSTRAINT surat_isi_check CHECK (((isi IS NULL) OR (length(isi) <= 20000))),
    CONSTRAINT surat_kategori_check CHECK (((kategori IS NULL) OR (kategori = ANY (ARRAY['pengajaran'::text, 'pembimbing_ta'::text, 'penguji_ta'::text, 'pembimbing_kp'::text, 'panitia'::text, 'lainnya'::text])))),
    CONSTRAINT surat_lampiran_url_check CHECK (((lampiran_url IS NULL) OR (lampiran_url ~* '^https://\S+$'::text))),
    CONSTRAINT surat_nomor_check CHECK (((nomor IS NULL) OR ((length(btrim(nomor)) >= 1) AND (length(btrim(nomor)) <= 120)))),
    CONSTRAINT surat_penandatangan_check CHECK (((penandatangan IS NULL) OR (penandatangan = ANY (ARRAY['kaprodi'::text, 'dekan'::text])))),
    CONSTRAINT surat_perihal_check CHECK (((length(btrim(perihal)) >= 3) AND (length(btrim(perihal)) <= 300))),
    CONSTRAINT surat_rincian_check CHECK (((rincian IS NULL) OR ((jsonb_typeof(rincian) = 'array'::text) AND ((jsonb_array_length(rincian) >= 1) AND (jsonb_array_length(rincian) <= 1000)) AND (length((rincian)::text) <= 300000)))),
    CONSTRAINT surat_semester_check CHECK (((semester IS NULL) OR (semester = ANY (ARRAY['Ganjil'::text, 'Genap'::text, 'Pendek'::text])))),
    CONSTRAINT surat_status_check CHECK ((status = ANY (ARRAY['draf'::text, 'diajukan'::text, 'dikembalikan'::text, 'disahkan'::text, 'dibatalkan'::text, 'arsip'::text]))),
    CONSTRAINT surat_tahun_akademik_check CHECK (((tahun_akademik IS NULL) OR (tahun_akademik ~ '^\d{4}/\d{4}$'::text))),
    CONSTRAINT surat_tujuan_check CHECK (((tujuan IS NULL) OR (length(tujuan) <= 500)))
);

ALTER TABLE public.surat ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.surat_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

CREATE TABLE public.surat_jejak (
    id bigint NOT NULL,
    surat_id bigint NOT NULL,
    aksi text NOT NULL,
    oleh_id uuid,
    oleh_nama text,
    catatan text,
    waktu timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT surat_jejak_aksi_check CHECK ((aksi = ANY (ARRAY['ajukan'::text, 'tarik'::text, 'kembalikan'::text, 'sahkan'::text, 'batalkan'::text, 'unggah'::text])))
);

ALTER TABLE public.surat_jejak ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.surat_jejak_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

CREATE TABLE public.surat_jenis (
    kode text NOT NULL,
    nama text NOT NULL,
    kode_nomor text,
    pola text DEFAULT '{urut}/{kode}/{bulan_romawi}/{tahun}'::text NOT NULL,
    urutan text NOT NULL,
    lebar_urut integer DEFAULT 3 NOT NULL,
    penandatangan text DEFAULT 'kaprodi'::text NOT NULL,
    aktif boolean DEFAULT true NOT NULL,
    urut_tampil integer DEFAULT 100 NOT NULL,
    oleh text,
    diperbarui timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT surat_jenis_kode_check CHECK ((kode ~ '^[a-z][a-z0-9_]{1,30}$'::text)),
    CONSTRAINT surat_jenis_kode_nomor_check CHECK (((kode_nomor IS NULL) OR ((length(kode_nomor) >= 1) AND (length(kode_nomor) <= 60)))),
    CONSTRAINT surat_jenis_lebar_urut_check CHECK (((lebar_urut >= 1) AND (lebar_urut <= 6))),
    CONSTRAINT surat_jenis_nama_check CHECK (((length(btrim(nama)) >= 2) AND (length(btrim(nama)) <= 120))),
    CONSTRAINT surat_jenis_penandatangan_check CHECK ((penandatangan = ANY (ARRAY['kaprodi'::text, 'dekan'::text]))),
    CONSTRAINT surat_jenis_pola_check CHECK (((pola ~~ '%{urut}%'::text) AND (length(pola) <= 120))),
    CONSTRAINT surat_jenis_urutan_check CHECK ((urutan ~ '^[a-z][a-z0-9_]{1,30}$'::text))
);

CREATE TABLE public.surat_kabar (
    surat_id bigint NOT NULL,
    dosen_id uuid NOT NULL,
    dibuat timestamp with time zone DEFAULT now() NOT NULL,
    dikabari timestamp with time zone
);

CREATE TABLE public.surat_nomor_urut (
    urutan text NOT NULL,
    tahun integer NOT NULL,
    terakhir integer DEFAULT 0 NOT NULL,
    oleh text,
    diperbarui timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT surat_nomor_urut_tahun_check CHECK (((tahun >= 2015) AND (tahun <= 2100))),
    CONSTRAINT surat_nomor_urut_terakhir_check CHECK ((terakhir >= 0))
);

CREATE TABLE public.survei (
    id bigint NOT NULL,
    kelompok text NOT NULL,
    judul text NOT NULL,
    tahun_ts integer NOT NULL,
    mulai date NOT NULL,
    selesai date NOT NULL,
    token text DEFAULT replace((gen_random_uuid())::text, '-'::text, ''::text) NOT NULL,
    pertanyaan jsonb NOT NULL,
    pengantar text,
    publik boolean DEFAULT true NOT NULL,
    dicabut boolean DEFAULT false NOT NULL,
    oleh text,
    dibuat timestamp with time zone DEFAULT now() NOT NULL,
    identitas text DEFAULT 'tidak'::text NOT NULL,
    ambang_puas numeric DEFAULT 75 NOT NULL,
    ambang_rerata numeric DEFAULT 3 NOT NULL,
    judul_en text,
    pengantar_en text,
    rekap_terbit jsonb,
    terbit_pada timestamp with time zone,
    terbit_oleh text,
    CONSTRAINT survei_ambang_puas_check CHECK (((ambang_puas >= (0)::numeric) AND (ambang_puas <= (100)::numeric))),
    CONSTRAINT survei_ambang_rerata_check CHECK (((ambang_rerata >= (1)::numeric) AND (ambang_rerata <= (4)::numeric))),
    CONSTRAINT survei_identitas_check CHECK ((identitas = ANY (ARRAY['tidak'::text, 'opsional'::text, 'wajib'::text]))),
    CONSTRAINT survei_judul_check CHECK (((length(judul) >= 3) AND (length(judul) <= 150))),
    CONSTRAINT survei_judul_en_check CHECK (((judul_en IS NULL) OR ((length(judul_en) >= 3) AND (length(judul_en) <= 150)))),
    CONSTRAINT survei_kelompok_check CHECK ((kelompok = ANY (ARRAY['mahasiswa'::text, 'dosen'::text, 'tendik'::text, 'mitra'::text, 'pengguna'::text, 'alumni'::text]))),
    CONSTRAINT survei_pengantar_check CHECK ((length(pengantar) <= 2000)),
    CONSTRAINT survei_pengantar_en_check CHECK (((pengantar_en IS NULL) OR (length(pengantar_en) <= 2000))),
    CONSTRAINT survei_pertanyaan_jumlah_cek CHECK (((jsonb_typeof(pertanyaan) = 'array'::text) AND ((jsonb_array_length(pertanyaan) >= 1) AND (jsonb_array_length(pertanyaan) <= 100)))),
    CONSTRAINT survei_tahun_ts_check CHECK (((tahun_ts >= 2000) AND (tahun_ts <= 2100))),
    CONSTRAINT survei_tanggal_check CHECK ((selesai >= mulai))
);

ALTER TABLE public.survei ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.survei_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

CREATE TABLE public.survei_jawaban (
    id bigint NOT NULL,
    survei_id bigint NOT NULL,
    klien uuid NOT NULL,
    diisi timestamp with time zone DEFAULT now() NOT NULL,
    jawaban jsonb NOT NULL,
    nama text,
    nim text,
    email text,
    CONSTRAINT survei_jawaban_email_check CHECK (((email IS NULL) OR ((length(email) <= 120) AND (email ~* '^[^@\s]+@[^@\s]+\.[^@\s]+$'::text)))),
    CONSTRAINT survei_jawaban_jawaban_check CHECK ((jsonb_typeof(jawaban) = 'object'::text)),
    CONSTRAINT survei_jawaban_nama_check CHECK ((length(nama) <= 120)),
    CONSTRAINT survei_jawaban_nim_check CHECK ((length(nim) <= 30))
);

ALTER TABLE public.survei_jawaban ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.survei_jawaban_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

CREATE TABLE public.ta_arsip (
    nim text NOT NULL,
    nama text NOT NULL,
    url text NOT NULL,
    oleh text,
    dibuat timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT ta_arsip_nama_check CHECK (((length(btrim(nama)) >= 2) AND (length(btrim(nama)) <= 200))),
    CONSTRAINT ta_arsip_nim_check CHECK (((length(btrim(nim)) >= 3) AND (length(btrim(nim)) <= 30))),
    CONSTRAINT ta_arsip_url_check CHECK ((url ~ '^https://(drive|docs)\.google\.com/\S+$'::text))
);

CREATE TABLE public.ta_berkas (
    tahap text NOT NULL,
    kode text NOT NULL,
    label text NOT NULL,
    keterangan text DEFAULT ''::text NOT NULL,
    wajib boolean DEFAULT true NOT NULL,
    urut integer DEFAULT 100 NOT NULL,
    aktif boolean DEFAULT true NOT NULL,
    diperbarui timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT ta_berkas_keterangan_check CHECK ((length(keterangan) <= 500)),
    CONSTRAINT ta_berkas_kode_check CHECK (((kode = 'naskah_ta'::text) OR (kode ~ '^ta_[a-z0-9_]{2,40}$'::text))),
    CONSTRAINT ta_berkas_label_check CHECK (((length(btrim(label)) >= 2) AND (length(btrim(label)) <= 200))),
    CONSTRAINT ta_berkas_naskah_cek CHECK (((kode <> 'naskah_ta'::text) OR (wajib AND aktif))),
    CONSTRAINT ta_berkas_naskah_tahap_cek CHECK (((kode <> 'naskah_ta'::text) OR (tahap <> 'penetapan_pembimbing'::text))),
    CONSTRAINT ta_berkas_tahap_check CHECK ((tahap = ANY (ARRAY['penetapan_pembimbing'::text, 'seminar_proposal'::text, 'seminar_kemajuan'::text, 'sidang_akhir'::text])))
);

CREATE TABLE public.ta_bimbingan (
    id bigint NOT NULL,
    nim text NOT NULL,
    nama text NOT NULL,
    tanggal date NOT NULL,
    cara text NOT NULL,
    pembimbing_id uuid,
    topik text NOT NULL,
    arahan text DEFAULT ''::text NOT NULL,
    status text DEFAULT 'menunggu'::text NOT NULL,
    catatan_pembimbing text,
    konfirmasi_oleh text,
    konfirmasi_pada timestamp with time zone,
    diajukan timestamp with time zone DEFAULT now() NOT NULL,
    dibuat timestamp with time zone DEFAULT now() NOT NULL,
    diperbarui timestamp with time zone DEFAULT now() NOT NULL,
    lampiran_nama text,
    lampiran_url text,
    lampiran_dihapus timestamp with time zone,
    CONSTRAINT ta_bimbingan_arahan_check CHECK ((length(arahan) <= 2000)),
    CONSTRAINT ta_bimbingan_cara_check CHECK ((cara = ANY (ARRAY['tatap_muka'::text, 'daring'::text]))),
    CONSTRAINT ta_bimbingan_catatan_pembimbing_check CHECK (((catatan_pembimbing IS NULL) OR (length(catatan_pembimbing) <= 1000))),
    CONSTRAINT ta_bimbingan_lampiran_cek CHECK (((lampiran_url IS NULL) OR (lampiran_url ~ '^https://(drive|docs)\.google\.com/\S+$'::text))),
    CONSTRAINT ta_bimbingan_lampiran_nama_cek CHECK (((lampiran_nama IS NULL) OR (length(lampiran_nama) <= 200))),
    CONSTRAINT ta_bimbingan_nama_check CHECK (((length(btrim(nama)) >= 2) AND (length(btrim(nama)) <= 200))),
    CONSTRAINT ta_bimbingan_nim_check CHECK (((length(btrim(nim)) >= 3) AND (length(btrim(nim)) <= 30))),
    CONSTRAINT ta_bimbingan_status_check CHECK ((status = ANY (ARRAY['menunggu'::text, 'dikonfirmasi'::text, 'dikembalikan'::text]))),
    CONSTRAINT ta_bimbingan_topik_check CHECK (((length(btrim(topik)) >= 5) AND (length(btrim(topik)) <= 1000)))
);

ALTER TABLE public.ta_bimbingan ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.ta_bimbingan_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

CREATE TABLE public.ta_kecuali_urutan (
    id bigint NOT NULL,
    nim text NOT NULL,
    tahap text NOT NULL,
    alasan text NOT NULL,
    oleh text,
    dibuat timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT ta_kecuali_urutan_alasan_check CHECK (((length(btrim(alasan)) >= 5) AND (length(btrim(alasan)) <= 500))),
    CONSTRAINT ta_kecuali_urutan_nim_check CHECK (((length(btrim(nim)) >= 3) AND (length(btrim(nim)) <= 30))),
    CONSTRAINT ta_kecuali_urutan_tahap_check CHECK ((tahap = ANY (ARRAY['seminar_kemajuan'::text, 'sidang_akhir'::text])))
);

ALTER TABLE public.ta_kecuali_urutan ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.ta_kecuali_urutan_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

CREATE TABLE public.ta_kk_dekat (
    kk_a text NOT NULL,
    kk_b text NOT NULL,
    CONSTRAINT ta_kk_dekat_check CHECK ((kk_a < kk_b)),
    CONSTRAINT ta_kk_dekat_kk_a_check CHECK ((kk_a ~ '^[A-Z0-9]{2,12}$'::text)),
    CONSTRAINT ta_kk_dekat_kk_b_check CHECK ((kk_b ~ '^[A-Z0-9]{2,12}$'::text))
);

CREATE TABLE public.ta_kuota (
    id bigint NOT NULL,
    ts integer NOT NULL,
    dosen_id uuid,
    kuota integer NOT NULL,
    diubah timestamp with time zone DEFAULT now() NOT NULL,
    semester text NOT NULL,
    CONSTRAINT ta_kuota_kuota_check CHECK (((kuota >= 0) AND (kuota <= 100))),
    CONSTRAINT ta_kuota_semester_check CHECK ((semester = ANY (ARRAY['Ganjil'::text, 'Genap'::text]))),
    CONSTRAINT ta_kuota_ts_check CHECK (((ts >= 2000) AND (ts <= 2100)))
);

ALTER TABLE public.ta_kuota ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.ta_kuota_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

CREATE TABLE public.ta_nilai (
    id bigint NOT NULL,
    jadwal_id bigint NOT NULL,
    rubrik_id bigint NOT NULL,
    peran text NOT NULL,
    penilai_nidn text,
    penilai_nama text NOT NULL,
    nilai jsonb NOT NULL,
    total numeric(5,2) NOT NULL,
    catatan text,
    diisi_oleh text,
    diwakilkan boolean DEFAULT false NOT NULL,
    diperbarui timestamp with time zone DEFAULT now() NOT NULL,
    bagian text DEFAULT 'seminar'::text NOT NULL,
    CONSTRAINT ta_nilai_bagian_cek CHECK ((bagian = ANY (ARRAY['seminar'::text, 'bimbingan'::text]))),
    CONSTRAINT ta_nilai_bimbingan_cek CHECK (((bagian = 'seminar'::text) OR (peran = 'pembimbing'::text))),
    CONSTRAINT ta_nilai_catatan_check CHECK (((catatan IS NULL) OR (length(catatan) <= 2000))),
    CONSTRAINT ta_nilai_nilai_check CHECK ((jsonb_typeof(nilai) = 'object'::text)),
    CONSTRAINT ta_nilai_penilai_nama_check CHECK (((length(btrim(penilai_nama)) >= 2) AND (length(btrim(penilai_nama)) <= 200))),
    CONSTRAINT ta_nilai_penilai_nidn_check CHECK (((penilai_nidn IS NULL) OR (length(penilai_nidn) <= 30))),
    CONSTRAINT ta_nilai_peran_check CHECK ((peran = ANY (ARRAY['pembimbing'::text, 'penguji'::text]))),
    CONSTRAINT ta_nilai_total_check CHECK (((total >= (0)::numeric) AND (total <= (100)::numeric)))
);

ALTER TABLE public.ta_nilai ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.ta_nilai_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

CREATE TABLE public.ta_pengingat_terkirim (
    jadwal_id bigint NOT NULL,
    jenis text NOT NULL,
    tanggal date NOT NULL,
    dikirim timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT ta_pengingat_terkirim_jenis_check CHECK ((jenis = ANY (ARRAY['jadwal'::text, 'revisi'::text])))
);

ALTER TABLE public.ta_rubrik ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.ta_rubrik_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

CREATE TABLE public.ta_syarat_bimbingan (
    tahap text NOT NULL,
    minimal integer DEFAULT 4 NOT NULL,
    oleh text,
    diperbarui timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT ta_syarat_bimbingan_minimal_check CHECK (((minimal >= 0) AND (minimal <= 50))),
    CONSTRAINT ta_syarat_bimbingan_tahap_check CHECK ((tahap = ANY (ARRAY['seminar_proposal'::text, 'seminar_kemajuan'::text, 'sidang_akhir'::text])))
);

ALTER TABLE public.ta_ubah ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.ta_ubah_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

CREATE TABLE public.ta_ubah_ttd (
    id bigint NOT NULL,
    ubah_id bigint NOT NULL,
    urut smallint NOT NULL,
    peran text NOT NULL,
    ke smallint,
    dosen_id uuid,
    keputusan text,
    skala text,
    waktu timestamp with time zone,
    catatan text,
    kode uuid,
    terlewati boolean DEFAULT false NOT NULL,
    CONSTRAINT ta_ubah_ttd_catatan_check CHECK ((char_length(catatan) <= 600)),
    CONSTRAINT ta_ubah_ttd_ke_check CHECK ((ke = ANY (ARRAY[1, 2]))),
    CONSTRAINT ta_ubah_ttd_keputusan_check CHECK ((keputusan = ANY (ARRAY['setuju'::text, 'tolak'::text]))),
    CONSTRAINT ta_ubah_ttd_peran_check CHECK ((peran = ANY (ARRAY['pembimbing_lama'::text, 'pembimbing_baru'::text, 'pembimbing'::text, 'koordinator'::text]))),
    CONSTRAINT ta_ubah_ttd_skala_check CHECK ((skala = ANY (ARRAY['kecil'::text, 'besar'::text])))
);

ALTER TABLE public.ta_ubah_ttd ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.ta_ubah_ttd_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

CREATE TABLE public.tanya_jawab (
    id bigint NOT NULL,
    topik text,
    pertanyaan text NOT NULL,
    jawaban text NOT NULL,
    urutan integer DEFAULT 100 NOT NULL,
    tampil boolean DEFAULT true NOT NULL,
    sumber_id bigint,
    oleh text,
    diperbarui timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT tanya_jawab_jawaban_check CHECK (((length(btrim(jawaban)) >= 1) AND (length(btrim(jawaban)) <= 6000))),
    CONSTRAINT tanya_jawab_pertanyaan_check CHECK (((length(btrim(pertanyaan)) >= 3) AND (length(btrim(pertanyaan)) <= 1000))),
    CONSTRAINT tanya_jawab_topik_check CHECK (((topik IS NULL) OR (length(topik) <= 80)))
);

CREATE SEQUENCE public.tanya_jawab_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;

ALTER SEQUENCE public.tanya_jawab_id_seq OWNED BY public.tanya_jawab.id;

CREATE TABLE public.target_baku (
    tahun integer NOT NULL,
    jabatan text NOT NULL,
    indikator text NOT NULL,
    target numeric(6,2) NOT NULL,
    oleh text,
    diperbarui timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT target_baku_indikator_check CHECK ((indikator ~ '^[a-z_]{2,40}$'::text)),
    CONSTRAINT target_baku_jabatan_check CHECK ((jabatan = ANY (ARRAY['tenaga_pengajar'::text, 'asisten_ahli'::text, 'lektor'::text, 'lektor_kepala'::text, 'guru_besar'::text]))),
    CONSTRAINT target_baku_tahun_check CHECK (((tahun >= 2000) AND (tahun <= 2100))),
    CONSTRAINT target_baku_target_check CHECK ((target >= (0)::numeric))
);

CREATE TABLE public.target_dosen (
    tahun integer NOT NULL,
    dosen_id uuid NOT NULL,
    indikator text NOT NULL,
    target numeric(6,2) NOT NULL,
    catatan text,
    oleh text,
    diperbarui timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT target_dosen_catatan_check CHECK (((catatan IS NULL) OR (length(catatan) <= 500))),
    CONSTRAINT target_dosen_indikator_check CHECK ((indikator ~ '^[a-z_]{2,40}$'::text)),
    CONSTRAINT target_dosen_tahun_check CHECK (((tahun >= 2000) AND (tahun <= 2100))),
    CONSTRAINT target_dosen_target_check CHECK ((target >= (0)::numeric))
);

CREATE TABLE public.tautan_ami (
    id bigint NOT NULL,
    token text DEFAULT replace((gen_random_uuid())::text, '-'::text, ''::text) NOT NULL,
    judul text NOT NULL,
    mode text DEFAULT 'ts'::text NOT NULL,
    periode text DEFAULT 'ts3'::text NOT NULL,
    akhir integer,
    ts_iku integer,
    sampai timestamp with time zone NOT NULL,
    dicabut boolean DEFAULT false NOT NULL,
    oleh text,
    dibuat_pada timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT tautan_ami_akhir_check CHECK (((akhir >= 2000) AND (akhir <= 2100))),
    CONSTRAINT tautan_ami_judul_check CHECK (((length(judul) >= 3) AND (length(judul) <= 120))),
    CONSTRAINT tautan_ami_mode_check CHECK ((mode = ANY (ARRAY['kal'::text, 'ts'::text]))),
    CONSTRAINT tautan_ami_periode_check CHECK ((periode ~ '^(ts3|semua|[0-9]{4})$'::text)),
    CONSTRAINT tautan_ami_ts_iku_check CHECK (((ts_iku >= 2000) AND (ts_iku <= 2100)))
);

ALTER TABLE public.tautan_ami ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.tautan_ami_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

CREATE TABLE public.templat_email (
    kunci text NOT NULL,
    subjek text NOT NULL,
    isi text NOT NULL,
    oleh text,
    diperbarui timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT templat_email_isi_check CHECK (((length(isi) >= 1) AND (length(isi) <= 10000))),
    CONSTRAINT templat_email_kunci_check CHECK ((kunci ~ '^[a-z0-9_]{2,40}$'::text)),
    CONSTRAINT templat_email_subjek_check CHECK (((length(subjek) >= 1) AND (length(subjek) <= 200)))
);

CREATE TABLE public.testimoni (
    id bigint NOT NULL,
    nama text NOT NULL,
    peran text DEFAULT 'alumni'::text NOT NULL,
    angkatan integer,
    tahun_lulus integer,
    pekerjaan text,
    kutipan text NOT NULL,
    persetujuan_tanggal date,
    persetujuan_cara text,
    tampil boolean DEFAULT true NOT NULL,
    urutan integer DEFAULT 100 NOT NULL,
    oleh text,
    diperbarui timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT testimoni_angkatan_check CHECK (((angkatan IS NULL) OR ((angkatan >= 2000) AND (angkatan <= 2100)))),
    CONSTRAINT testimoni_kutipan_check CHECK (((length(btrim(kutipan)) >= 20) AND (length(btrim(kutipan)) <= 400))),
    CONSTRAINT testimoni_nama_check CHECK (((length(btrim(nama)) >= 3) AND (length(btrim(nama)) <= 120))),
    CONSTRAINT testimoni_pekerjaan_check CHECK (((pekerjaan IS NULL) OR (length(pekerjaan) <= 160))),
    CONSTRAINT testimoni_peran_check CHECK ((peran = ANY (ARRAY['alumni'::text, 'mahasiswa'::text]))),
    CONSTRAINT testimoni_persetujuan_cara_check CHECK (((persetujuan_cara IS NULL) OR (length(persetujuan_cara) <= 200))),
    CONSTRAINT testimoni_tahun_lulus_check CHECK (((tahun_lulus IS NULL) OR ((tahun_lulus >= 2000) AND (tahun_lulus <= 2100))))
);

ALTER TABLE public.testimoni ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.testimoni_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

CREATE TABLE public.ttd_dokumen (
    id bigint NOT NULL,
    judul text NOT NULL,
    catatan text,
    jabatan text DEFAULT 'kaprodi'::text NOT NULL,
    nama_berkas text NOT NULL,
    url text,
    status text DEFAULT 'menunggu'::text NOT NULL,
    diajukan_oleh uuid,
    diajukan timestamp with time zone DEFAULT now() NOT NULL,
    diputuskan timestamp with time zone,
    diputuskan_oleh uuid,
    catatan_penanda text,
    jumlah_ttd integer,
    jumlah_paraf integer,
    diunduh timestamp with time zone,
    diunduh_oleh uuid,
    dihapus timestamp with time zone,
    dihapus_oleh uuid,
    dikabari text,
    mendesak boolean DEFAULT false NOT NULL,
    CONSTRAINT ttd_dokumen_catatan_check CHECK ((char_length(catatan) <= 2000)),
    CONSTRAINT ttd_dokumen_catatan_penanda_check CHECK ((char_length(catatan_penanda) <= 2000)),
    CONSTRAINT ttd_dokumen_jabatan_check CHECK ((jabatan = 'kaprodi'::text)),
    CONSTRAINT ttd_dokumen_judul_check CHECK (((char_length(btrim(judul)) >= 3) AND (char_length(btrim(judul)) <= 200))),
    CONSTRAINT ttd_dokumen_status_check CHECK ((status = ANY (ARRAY['menunggu'::text, 'ditandatangani'::text, 'dikembalikan'::text, 'dibatalkan'::text])))
);

ALTER TABLE public.ttd_dokumen ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.ttd_dokumen_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

CREATE TABLE public.ttd_spesimen (
    dosen_id uuid NOT NULL,
    ttd_url text,
    paraf_url text,
    diperbarui timestamp with time zone DEFAULT now() NOT NULL,
    publik_png text,
    publik_diperbarui timestamp with time zone,
    CONSTRAINT ttd_spesimen_publik_png_cek CHECK (((publik_png IS NULL) OR ((publik_png ~~ 'data:image/png;base64,%'::text) AND (char_length(publik_png) <= 300000))))
);

CREATE TABLE public.ujian_jadwal (
    id bigint NOT NULL,
    kelas_id bigint NOT NULL,
    jenis text NOT NULL,
    tanggal date NOT NULL,
    mulai time without time zone NOT NULL,
    selesai time without time zone NOT NULL,
    ruang text,
    catatan text,
    oleh text,
    diperbarui timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT ujian_jadwal_catatan_check CHECK (((catatan IS NULL) OR (length(catatan) <= 500))),
    CONSTRAINT ujian_jadwal_check CHECK ((selesai > mulai)),
    CONSTRAINT ujian_jadwal_jenis_check CHECK ((jenis = ANY (ARRAY['uts'::text, 'uas'::text]))),
    CONSTRAINT ujian_jadwal_ruang_check CHECK (((ruang IS NULL) OR ((length(btrim(ruang)) >= 1) AND (length(btrim(ruang)) <= 60))))
);

ALTER TABLE public.ujian_jadwal ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.ujian_jadwal_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

CREATE TABLE public.ujian_pengawas (
    ujian_id bigint NOT NULL,
    dosen_id uuid NOT NULL
);

CREATE VIEW public.v_mahasiswa_terlibat WITH (security_invoker='true') AS
 SELECT k.tahun,
    k.kategori,
    (count(DISTINCT km.nim))::integer AS mahasiswa_unik,
    (count(*))::integer AS keterlibatan,
    (count(*) FILTER (WHERE (km.peran = 'penulis_pertama'::text)))::integer AS penulis_pertama,
    (count(*) FILTER (WHERE km.korespondensi))::integer AS korespondensi,
    (count(*) FILTER (WHERE (km.peran = 'ketua'::text)))::integer AS ketua
   FROM (public.karya_mahasiswa km
     JOIN public.karya k ON ((k.id = km.karya_id)))
  WHERE (k.status = 'terverifikasi'::text)
  GROUP BY k.tahun, k.kategori;

CREATE VIEW public.v_mitra WITH (security_invoker='true') AS
 SELECT lower(TRIM(BOTH FROM m.institusi)) AS kunci,
    min(TRIM(BOTH FROM m.institusi)) AS nama,
    max(m.negara) AS negara,
    max(m.tingkat) AS tingkat,
    (count(*) FILTER (WHERE (k.kategori = 'publikasi'::text)))::integer AS publikasi,
    (count(*) FILTER (WHERE (k.kategori = 'penelitian'::text)))::integer AS penelitian,
    (count(*) FILTER (WHERE (k.kategori = 'pkm'::text)))::integer AS pkm,
    (count(*))::integer AS total,
    min(k.tahun) AS tahun_awal,
    max(k.tahun) AS tahun_akhir
   FROM (public.karya_mitra m
     JOIN public.karya k ON ((k.id = m.karya_id)))
  WHERE (k.status = 'terverifikasi'::text)
  GROUP BY (lower(TRIM(BOTH FROM m.institusi)));

CREATE VIEW public.v_penulis_utama WITH (security_invoker='true') AS
 SELECT k.tahun,
    d.nidn,
    d.nama,
    (count(*) FILTER (WHERE (kp.peran = 'penulis_pertama'::text)))::integer AS jml_penulis_pertama,
    (count(*) FILTER (WHERE kp.korespondensi))::integer AS jml_korespondensi,
    (count(*) FILTER (WHERE ((kp.peran = 'penulis_pertama'::text) OR kp.korespondensi)))::integer AS jml_utama
   FROM ((public.karya_penulis kp
     JOIN public.karya k ON ((k.id = kp.karya_id)))
     JOIN public.dosen d ON ((d.id = kp.dosen_id)))
  WHERE ((k.status = 'terverifikasi'::text) AND (k.kategori = 'publikasi'::text))
  GROUP BY k.tahun, d.nidn, d.nama;

CREATE VIEW public.v_rekap_karya WITH (security_invoker='true') AS
 SELECT tahun,
    kategori,
    tingkat,
    sumber_dana,
    (count(*))::integer AS jumlah
   FROM public.karya
  WHERE (status = 'terverifikasi'::text)
  GROUP BY tahun, kategori, tingkat, sumber_dana;

CREATE VIEW public.v_rekap_skema WITH (security_invoker='true') AS
 SELECT k.tahun,
    k.kategori,
    s.kelompok,
    s.nama AS skema,
    (count(*))::integer AS jumlah,
    COALESCE(sum(k.besaran_dana), (0)::numeric) AS total_dana
   FROM (public.karya k
     JOIN public.ref_skema_dana s ON ((s.kode = k.skema_kode)))
  WHERE (k.status = 'terverifikasi'::text)
  GROUP BY k.tahun, k.kategori, s.kelompok, s.nama;

CREATE TABLE public.yudisium_berkas (
    kode text NOT NULL,
    label text NOT NULL,
    keterangan text DEFAULT ''::text NOT NULL,
    wajib boolean DEFAULT true NOT NULL,
    urut integer DEFAULT 100 NOT NULL,
    aktif boolean DEFAULT true NOT NULL,
    diperbarui timestamp with time zone DEFAULT now() NOT NULL,
    info_url text,
    templat_url text,
    CONSTRAINT yudisium_berkas_info_url_check CHECK (((info_url IS NULL) OR ((info_url ~ '^https://\S+$'::text) AND (length(info_url) <= 500)))),
    CONSTRAINT yudisium_berkas_kode_check CHECK ((kode ~ '^yud_[a-z0-9_]{2,40}$'::text)),
    CONSTRAINT yudisium_berkas_label_check CHECK (((length(btrim(label)) >= 2) AND (length(btrim(label)) <= 200))),
    CONSTRAINT yudisium_berkas_templat_url_check CHECK (((templat_url IS NULL) OR ((templat_url ~ '^https://\S+$'::text) AND (length(templat_url) <= 500))))
);

CREATE TABLE public.yudisium_kabar (
    pengajuan_id bigint NOT NULL,
    berubah timestamp with time zone DEFAULT now() NOT NULL,
    terkirim timestamp with time zone
);

CREATE TABLE public.yudisium_periode (
    id bigint NOT NULL,
    nama text NOT NULL,
    tutup date NOT NULL,
    aktif boolean DEFAULT true NOT NULL,
    folder_tujuan text,
    dibuat timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT yudisium_periode_folder_tujuan_check CHECK (((folder_tujuan IS NULL) OR (folder_tujuan ~ '^https://drive\.google\.com/drive/(u/[0-9]+/)?folders/[A-Za-z0-9_-]{10,}([/?#]\S*)?$'::text))),
    CONSTRAINT yudisium_periode_nama_check CHECK (((length(btrim(nama)) >= 3) AND (length(btrim(nama)) <= 120)))
);

ALTER TABLE public.yudisium_periode ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.yudisium_periode_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

CREATE TABLE public.yudisium_salinan (
    id bigint NOT NULL,
    periode_id bigint NOT NULL,
    pengajuan_id bigint NOT NULL,
    berkas_id bigint,
    jenis text NOT NULL,
    folder_id text NOT NULL,
    salinan_url text NOT NULL,
    disalin timestamp with time zone DEFAULT now() NOT NULL,
    oleh uuid,
    dibuang timestamp with time zone
);

ALTER TABLE public.yudisium_salinan ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.yudisium_salinan_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

ALTER TABLE ONLY public.masukan_mahasiswa ALTER COLUMN id SET DEFAULT nextval('public.masukan_mahasiswa_id_seq'::regclass);

ALTER TABLE ONLY public.pengumuman_mahasiswa ALTER COLUMN id SET DEFAULT nextval('public.pengumuman_mahasiswa_id_seq'::regclass);

ALTER TABLE ONLY public.tanya_jawab ALTER COLUMN id SET DEFAULT nextval('public.tanya_jawab_id_seq'::regclass);

INSERT INTO public.layanan_kunci (id) VALUES (1);

INSERT INTO public.pengaturan (kunci, nilai, keterangan) VALUES ('bop', NULL, 'Butir 9. Rata-rata dana operasional pendidikan per mahasiswa per tahun, 3 tahun terakhir, rupiah penuh.');
INSERT INTO public.pengaturan (kunci, nilai, keterangan) VALUES ('kerjasama_pendidikan_3th', NULL, 'Butir 6-I. Jumlah kerja sama PENDIDIKAN 3 tahun terakhir (penelitian dan PkM dihitung otomatis dari mitra karya).');
INSERT INTO public.pengaturan (kunci, nilai, keterangan) VALUES ('ndtt', NULL, 'Butir 26. Jumlah dosen tidak tetap pengampu mata kuliah di prodi.');
INSERT INTO public.pengaturan (kunci, nilai, keterangan) VALUES ('sks_basic_sciences', NULL, 'Butir 19. Jumlah SKS mata kuliah basic sciences + matematika.');
INSERT INTO public.pengaturan (kunci, nilai, keterangan) VALUES ('kib_3th', NULL, 'Butir 36. Jumlah karya bereputasi DTPS yang disitasi, 3 tahun terakhir (dari Scopus/Google Scholar).');
INSERT INTO public.pengaturan (kunci, nilai, keterangan) VALUES ('ambang_edom', 3.00, 'Evaluasi pembelajaran (patch 68): EDOM di bawah angka ini (skala 0-4) perlu tindak lanjut. Bawaan 3,00 (pemilik 2026-11-12).');
INSERT INTO public.pengaturan (kunci, nilai, keterangan) VALUES ('tinjauan_rps_mulai', 20252, 'Tinjauan RPS (patch 115): semester pertama yang ditinjau, tahun awal x 10 + 1 Ganjil / 2 Genap. Bawaan 20252 = 2025/2026 Genap (pemilik 2026-11-19).');
INSERT INTO public.pengaturan (kunci, nilai, keterangan) VALUES ('rps_tanggal_ganjil', NULL, 'Tanggal dokumen RPS MK semester ganjil (TTTTBBHH, mis. 20260902), dicetak di Word; patch 117, pemilik 2026-11-19.');
INSERT INTO public.pengaturan (kunci, nilai, keterangan) VALUES ('rps_tanggal_genap', NULL, 'Tanggal dokumen RPS MK semester genap (TTTTBBHH), dicetak di Word; patch 117, pemilik 2026-11-19.');
INSERT INTO public.pengaturan (kunci, nilai, keterangan) VALUES ('rps_tenggat_ganjil', NULL, 'Tenggat pengajuan RPS MK semester ganjil ke Kaprodi (TTTTBBHH); patch 120, pemilik 2026-11-19.');
INSERT INTO public.pengaturan (kunci, nilai, keterangan) VALUES ('rps_tenggat_genap', NULL, 'Tenggat pengajuan RPS MK semester genap ke Kaprodi (TTTTBBHH); patch 120, pemilik 2026-11-19.');
INSERT INTO public.pengaturan (kunci, nilai, keterangan) VALUES ('rps_review_hari', 14, 'Tenggat review RPS: jumlah hari sejak reviewer ditunjuk; patch 120, pemilik 2026-11-19.');
INSERT INTO public.pengaturan (kunci, nilai, keterangan) VALUES ('ta_peringatan_bimbingan_hari', 60, 'Peringatan dini TA: hari tanpa catatan bimbingan (183, pemilik 2026-11-26)');
INSERT INTO public.pengaturan (kunci, nilai, keterangan) VALUES ('ta_peringatan_tahap_hari', 180, 'Peringatan dini TA: hari di satu tahap tanpa lulus tahap berikutnya (183, pemilik 2026-11-26)');
INSERT INTO public.pengaturan (kunci, nilai, keterangan) VALUES ('ta_batas_kemiripan', 25, 'Batas persen kemiripan laporan akhir TA sebelum sidang akhir (185, pemilik 2026-11-26)');
INSERT INTO public.pengaturan (kunci, nilai, keterangan) VALUES ('perwalian_minimal', 2, 'Minimal pertemuan perwalian per mahasiswa per semester (186, pemilik 2026-11-26)');
INSERT INTO public.pengaturan (kunci, nilai, keterangan) VALUES ('ta_kk_wajib', 0, 'Pembimbing 1 TA: 0 = boleh lintas kelompok keahlian (pemilik 2026-12-01), 1 = harus KK sama/berdekatan (110)');
INSERT INTO public.pengaturan (kunci, nilai, keterangan) VALUES ('kp_bimbingan_minimal', 4, 'Minimal bimbingan KP terkonfirmasi sebelum lapor selesai/daftar seminar KP (0 = tanpa syarat; pemilik 2026-11-30)');
INSERT INTO public.pengaturan (kunci, nilai, keterangan) VALUES ('kp_bobot_instansi', 70, 'Bobot nilai pembimbing instansi KP dalam persen; sisanya pembimbing prodi (pedoman 60-70; pemilik 2026-11-30: 70)');
INSERT INTO public.pengaturan (kunci, nilai, keterangan) VALUES ('ttd_dokumen_simpan_hari', 30, 'Tanda tangan dokumen: hari berkas disimpan di Drive setelah diputuskan, lalu dihapus otomatis (254, pemilik 2026-12-03)');

INSERT INTO public.ref_kelompok_dana (kode, nama, urutan) VALUES ('mandiri', 'Mandiri / biaya sendiri', 1);
INSERT INTO public.ref_kelompok_dana (kode, nama, urutan) VALUES ('internal', 'Hibah internal perguruan tinggi', 2);
INSERT INTO public.ref_kelompok_dana (kode, nama, urutan) VALUES ('nasional', 'Kemendiktisaintek / DPPM', 3);
INSERT INTO public.ref_kelompok_dana (kode, nama, urutan) VALUES ('pemerintah', 'Kementerian / lembaga lain / pemda', 4);
INSERT INTO public.ref_kelompok_dana (kode, nama, urutan) VALUES ('industri', 'Kerja sama industri / swasta', 5);
INSERT INTO public.ref_kelompok_dana (kode, nama, urutan) VALUES ('internasional', 'Pendanaan luar negeri', 6);

INSERT INTO public.ref_skema_dana (kode, nama, kelompok, kategori, sumber_dana_lkps, penyelenggara, aktif, urutan, catatan) VALUES ('mandiri', 'Mandiri / biaya sendiri', 'mandiri', 'keduanya', 'mandiri', NULL, true, 10, NULL);
INSERT INTO public.ref_skema_dana (kode, nama, kelompok, kategori, sumber_dana_lkps, penyelenggara, aktif, urutan, catatan) VALUES ('pmp', 'PMP — Pemberdayaan Masyarakat Pemula', 'nasional', 'pkm', 'dalam_negeri', 'DPPM Kemendiktisaintek', true, 50, NULL);
INSERT INTO public.ref_skema_dana (kode, nama, kelompok, kategori, sumber_dana_lkps, penyelenggara, aktif, urutan, catatan) VALUES ('pkm_dppm', 'PKM — Pemberdayaan Kemitraan Masyarakat', 'nasional', 'pkm', 'dalam_negeri', 'DPPM Kemendiktisaintek', true, 51, NULL);
INSERT INTO public.ref_skema_dana (kode, nama, kelompok, kategori, sumber_dana_lkps, penyelenggara, aktif, urutan, catatan) VALUES ('pmm', 'PMM — Pemberdayaan Masyarakat oleh Mahasiswa', 'nasional', 'pkm', 'dalam_negeri', 'DPPM Kemendiktisaintek', true, 52, NULL);
INSERT INTO public.ref_skema_dana (kode, nama, kelompok, kategori, sumber_dana_lkps, penyelenggara, aktif, urutan, catatan) VALUES ('pm_upud', 'PM-UPUD — Mitra Usaha Produk Unggulan Daerah', 'nasional', 'pkm', 'dalam_negeri', 'DPPM Kemendiktisaintek', true, 53, NULL);
INSERT INTO public.ref_skema_dana (kode, nama, kelompok, kategori, sumber_dana_lkps, penyelenggara, aktif, urutan, catatan) VALUES ('pw', 'PW — Pemberdayaan Wilayah', 'nasional', 'pkm', 'dalam_negeri', 'DPPM Kemendiktisaintek', true, 54, NULL);
INSERT INTO public.ref_skema_dana (kode, nama, kelompok, kategori, sumber_dana_lkps, penyelenggara, aktif, urutan, catatan) VALUES ('pdb', 'PDB — Pemberdayaan Desa Binaan', 'nasional', 'pkm', 'dalam_negeri', 'DPPM Kemendiktisaintek', true, 55, NULL);
INSERT INTO public.ref_skema_dana (kode, nama, kelompok, kategori, sumber_dana_lkps, penyelenggara, aktif, urutan, catatan) VALUES ('pupr', 'Kementerian PUPR', 'pemerintah', 'keduanya', 'dalam_negeri', NULL, true, 60, NULL);
INSERT INTO public.ref_skema_dana (kode, nama, kelompok, kategori, sumber_dana_lkps, penyelenggara, aktif, urutan, catatan) VALUES ('brin', 'BRIN / RIIM', 'pemerintah', 'penelitian', 'dalam_negeri', NULL, true, 61, NULL);
INSERT INTO public.ref_skema_dana (kode, nama, kelompok, kategori, sumber_dana_lkps, penyelenggara, aktif, urutan, catatan) VALUES ('pemda', 'Pemerintah daerah / Balitbangda', 'pemerintah', 'keduanya', 'dalam_negeri', NULL, true, 62, NULL);
INSERT INTO public.ref_skema_dana (kode, nama, kelompok, kategori, sumber_dana_lkps, penyelenggara, aktif, urutan, catatan) VALUES ('lpdp', 'LPDP / dana abadi', 'pemerintah', 'penelitian', 'dalam_negeri', NULL, true, 63, NULL);
INSERT INTO public.ref_skema_dana (kode, nama, kelompok, kategori, sumber_dana_lkps, penyelenggara, aktif, urutan, catatan) VALUES ('kl_lainnya', 'Kementerian / lembaga lain', 'pemerintah', 'keduanya', 'dalam_negeri', NULL, true, 69, NULL);
INSERT INTO public.ref_skema_dana (kode, nama, kelompok, kategori, sumber_dana_lkps, penyelenggara, aktif, urutan, catatan) VALUES ('industri', 'Kerja sama industri / BUMN / swasta', 'industri', 'keduanya', 'dalam_negeri', NULL, true, 70, NULL);
INSERT INTO public.ref_skema_dana (kode, nama, kelompok, kategori, sumber_dana_lkps, penyelenggara, aktif, urutan, catatan) VALUES ('ln_hibah', 'Hibah lembaga luar negeri', 'internasional', 'keduanya', 'luar_negeri', NULL, true, 80, NULL);
INSERT INTO public.ref_skema_dana (kode, nama, kelompok, kategori, sumber_dana_lkps, penyelenggara, aktif, urutan, catatan) VALUES ('ln_kerjasama', 'Kerja sama riset internasional — dana dari mitra luar negeri', 'internasional', 'keduanya', 'luar_negeri', NULL, true, 81, NULL);
INSERT INTO public.ref_skema_dana (kode, nama, kelompok, kategori, sumber_dana_lkps, penyelenggara, aktif, urutan, catatan) VALUES ('lainnya', 'Lainnya — sebutkan di keterangan', 'pemerintah', 'keduanya', 'dalam_negeri', NULL, true, 99, NULL);
INSERT INTO public.ref_skema_dana (kode, nama, kelompok, kategori, sumber_dana_lkps, penyelenggara, aktif, urutan, catatan) VALUES ('int_reguler', 'Hibah internal universitas', 'internal', 'keduanya', 'perguruan_tinggi', NULL, true, 20, NULL);
INSERT INTO public.ref_skema_dana (kode, nama, kelompok, kategori, sumber_dana_lkps, penyelenggara, aktif, urutan, catatan) VALUES ('int_kolab_ln', 'Kerja sama riset dengan PT luar negeri — dana kampus sendiri', 'internal', 'keduanya', 'perguruan_tinggi', NULL, true, 21, 'Kedua pihak mengajukan proposal dan dibiayai kampus masing-masing. Isi kolom mitra.');
INSERT INTO public.ref_skema_dana (kode, nama, kelompok, kategori, sumber_dana_lkps, penyelenggara, aktif, urutan, catatan) VALUES ('int_kolab_dn', 'Kerja sama riset dengan PT dalam negeri — dana kampus sendiri', 'internal', 'keduanya', 'perguruan_tinggi', NULL, true, 22, 'Kolaborasi antar PT dalam negeri, dana dari anggaran kampus sendiri.');
INSERT INTO public.ref_skema_dana (kode, nama, kelompok, kategori, sumber_dana_lkps, penyelenggara, aktif, urutan, catatan) VALUES ('ks_pt_dana_mitra', 'Kerja sama antar PT — dibiayai kampus mitra', 'internal', 'keduanya', 'dalam_negeri', NULL, true, 23, 'Dana masuk dari perguruan tinggi lain, bukan dari kampus sendiri.');
INSERT INTO public.ref_skema_dana (kode, nama, kelompok, kategori, sumber_dana_lkps, penyelenggara, aktif, urutan, catatan) VALUES ('int_lainnya', 'Hibah internal lainnya — sebutkan namanya', 'internal', 'keduanya', 'perguruan_tinggi', NULL, true, 29, 'Penampung sementara. Nama skema wajib ditulis di kolom keterangan.');
INSERT INTO public.ref_skema_dana (kode, nama, kelompok, kategori, sumber_dana_lkps, penyelenggara, aktif, urutan, catatan) VALUES ('pdp', 'PDP — Penelitian Dosen Pemula', 'nasional', 'penelitian', 'dalam_negeri', 'BIMA / DPPM', true, 30, NULL);
INSERT INTO public.ref_skema_dana (kode, nama, kelompok, kategori, sumber_dana_lkps, penyelenggara, aktif, urutan, catatan) VALUES ('ptm', 'PTM — Penelitian Tesis Magister', 'nasional', 'penelitian', 'dalam_negeri', 'BIMA / DPPM', true, 31, NULL);
INSERT INTO public.ref_skema_dana (kode, nama, kelompok, kategori, sumber_dana_lkps, penyelenggara, aktif, urutan, catatan) VALUES ('pdd', 'PDD — Penelitian Disertasi Doktor', 'nasional', 'penelitian', 'dalam_negeri', 'BIMA / DPPM', true, 32, NULL);
INSERT INTO public.ref_skema_dana (kode, nama, kelompok, kategori, sumber_dana_lkps, penyelenggara, aktif, urutan, catatan) VALUES ('pmdsu', 'PMDSU', 'nasional', 'penelitian', 'dalam_negeri', 'BIMA / DPPM', true, 33, NULL);
INSERT INTO public.ref_skema_dana (kode, nama, kelompok, kategori, sumber_dana_lkps, penyelenggara, aktif, urutan, catatan) VALUES ('pf', 'Penelitian Fundamental', 'nasional', 'penelitian', 'dalam_negeri', 'BIMA / DPPM', true, 34, NULL);
INSERT INTO public.ref_skema_dana (kode, nama, kelompok, kategori, sumber_dana_lkps, penyelenggara, aktif, urutan, catatan) VALUES ('pkpt', 'PKPT — Penelitian Kerja Sama antar PT', 'nasional', 'penelitian', 'dalam_negeri', 'BIMA / DPPM', true, 35, NULL);
INSERT INTO public.ref_skema_dana (kode, nama, kelompok, kategori, sumber_dana_lkps, penyelenggara, aktif, urutan, catatan) VALUES ('pt_prototipe', 'Penelitian Terapan — Luaran Prototipe', 'nasional', 'penelitian', 'dalam_negeri', 'BIMA / DPPM', true, 40, NULL);
INSERT INTO public.ref_skema_dana (kode, nama, kelompok, kategori, sumber_dana_lkps, penyelenggara, aktif, urutan, catatan) VALUES ('pt_model', 'Penelitian Terapan — Luaran Model', 'nasional', 'penelitian', 'dalam_negeri', 'BIMA / DPPM', true, 41, NULL);
INSERT INTO public.ref_skema_dana (kode, nama, kelompok, kategori, sumber_dana_lkps, penyelenggara, aktif, urutan, catatan) VALUES ('pbm_pkm', 'PBM: PKM — Pemberdayaan Kemitraan Masyarakat', 'nasional', 'pkm', 'dalam_negeri', 'BIMA / DPPM', true, 50, NULL);
INSERT INTO public.ref_skema_dana (kode, nama, kelompok, kategori, sumber_dana_lkps, penyelenggara, aktif, urutan, catatan) VALUES ('pbm_pmp', 'PBM: PMP — Pemberdayaan Masyarakat Pemula', 'nasional', 'pkm', 'dalam_negeri', 'BIMA / DPPM', true, 51, NULL);
INSERT INTO public.ref_skema_dana (kode, nama, kelompok, kategori, sumber_dana_lkps, penyelenggara, aktif, urutan, catatan) VALUES ('pbm_pmm', 'PBM: PMM — Pemberdayaan Masyarakat oleh Mahasiswa', 'nasional', 'pkm', 'dalam_negeri', 'BIMA / DPPM', true, 52, NULL);
INSERT INTO public.ref_skema_dana (kode, nama, kelompok, kategori, sumber_dana_lkps, penyelenggara, aktif, urutan, catatan) VALUES ('pbk_kbm', 'PBK: KBM — Kewirausahaan Berbasis Mahasiswa', 'nasional', 'pkm', 'dalam_negeri', 'BIMA / DPPM', true, 53, NULL);
INSERT INTO public.ref_skema_dana (kode, nama, kelompok, kategori, sumber_dana_lkps, penyelenggara, aktif, urutan, catatan) VALUES ('pbk_upud', 'PBK: PM-UPUD — Pemberdayaan Mitra Usaha Produk Unggulan Daerah', 'nasional', 'pkm', 'dalam_negeri', 'BIMA / DPPM', true, 54, NULL);
INSERT INTO public.ref_skema_dana (kode, nama, kelompok, kategori, sumber_dana_lkps, penyelenggara, aktif, urutan, catatan) VALUES ('pbw_pw', 'PBW: PW — Pemberdayaan Wilayah', 'nasional', 'pkm', 'dalam_negeri', 'BIMA / DPPM', true, 55, NULL);
INSERT INTO public.ref_skema_dana (kode, nama, kelompok, kategori, sumber_dana_lkps, penyelenggara, aktif, urutan, catatan) VALUES ('pbw_pdb', 'PBW: PDB — Pemberdayaan Desa Binaan', 'nasional', 'pkm', 'dalam_negeri', 'BIMA / DPPM', true, 56, NULL);
INSERT INTO public.ref_skema_dana (kode, nama, kelompok, kategori, sumber_dana_lkps, penyelenggara, aktif, urutan, catatan) VALUES ('riim_kompetisi', 'RIIM Kompetisi (BRIN x LPDP)', 'pemerintah', 'penelitian', 'dalam_negeri', 'BRIN', true, 60, NULL);
INSERT INTO public.ref_skema_dana (kode, nama, kelompok, kategori, sumber_dana_lkps, penyelenggara, aktif, urutan, catatan) VALUES ('riim_ekspedisi', 'RIIM Ekspedisi', 'pemerintah', 'penelitian', 'dalam_negeri', 'BRIN', true, 61, NULL);
INSERT INTO public.ref_skema_dana (kode, nama, kelompok, kategori, sumber_dana_lkps, penyelenggara, aktif, urutan, catatan) VALUES ('riim_kolab_int', 'RIIM Kolaborasi Internasional', 'pemerintah', 'penelitian', 'dalam_negeri', 'BRIN', true, 62, 'Pendanaan dari BRIN (dalam negeri) meski mitranya internasional.');
INSERT INTO public.ref_skema_dana (kode, nama, kelompok, kategori, sumber_dana_lkps, penyelenggara, aktif, urutan, catatan) VALUES ('riim_eksplorasi', 'RIIM Eksplorasi', 'pemerintah', 'penelitian', 'dalam_negeri', 'BRIN', true, 63, NULL);
INSERT INTO public.ref_skema_dana (kode, nama, kelompok, kategori, sumber_dana_lkps, penyelenggara, aktif, urutan, catatan) VALUES ('riim_startup', 'RIIM Start-Up', 'pemerintah', 'penelitian', 'dalam_negeri', 'BRIN', true, 64, NULL);
INSERT INTO public.ref_skema_dana (kode, nama, kelompok, kategori, sumber_dana_lkps, penyelenggara, aktif, urutan, catatan) VALUES ('riim_postdoc', 'RIIM Postdoctoral', 'pemerintah', 'penelitian', 'dalam_negeri', 'BRIN', true, 65, NULL);
INSERT INTO public.ref_skema_dana (kode, nama, kelompok, kategori, sumber_dana_lkps, penyelenggara, aktif, urutan, catatan) VALUES ('riim_cofunding', 'RIIM Co-funding', 'pemerintah', 'penelitian', 'dalam_negeri', 'BRIN', true, 66, NULL);
INSERT INTO public.ref_skema_dana (kode, nama, kelompok, kategori, sumber_dana_lkps, penyelenggara, aktif, urutan, catatan) VALUES ('rispro_komersial', 'RISPRO Komersial', 'pemerintah', 'penelitian', 'dalam_negeri', 'LPDP', true, 67, NULL);
INSERT INTO public.ref_skema_dana (kode, nama, kelompok, kategori, sumber_dana_lkps, penyelenggara, aktif, urutan, catatan) VALUES ('rispro_implementatif', 'RISPRO Implementatif', 'pemerintah', 'penelitian', 'dalam_negeri', 'LPDP', true, 68, NULL);
INSERT INTO public.ref_skema_dana (kode, nama, kelompok, kategori, sumber_dana_lkps, penyelenggara, aktif, urutan, catatan) VALUES ('rispro_ki', 'RISPRO Kolaborasi Internasional (RISPRO-KI)', 'pemerintah', 'penelitian', 'dalam_negeri', 'LPDP', true, 69, 'Pendanaan dari LPDP (dalam negeri) meski mitranya internasional.');
INSERT INTO public.ref_skema_dana (kode, nama, kelompok, kategori, sumber_dana_lkps, penyelenggara, aktif, urutan, catatan) VALUES ('rispro_invitasi', 'RISPRO Invitasi', 'pemerintah', 'penelitian', 'dalam_negeri', 'LPDP', true, 70, NULL);
INSERT INTO public.ref_skema_dana (kode, nama, kelompok, kategori, sumber_dana_lkps, penyelenggara, aktif, urutan, catatan) VALUES ('rispro_mandatori', 'RISPRO Mandatori / Tematik', 'pemerintah', 'penelitian', 'dalam_negeri', 'LPDP', true, 71, NULL);
INSERT INTO public.ref_skema_dana (kode, nama, kelompok, kategori, sumber_dana_lkps, penyelenggara, aktif, urutan, catatan) VALUES ('innovillage', 'Innovillage (pendanaan Telkom)', 'industri', 'pkm', 'dalam_negeri', 'PT Telkom', true, 75, NULL);
INSERT INTO public.ref_skema_dana (kode, nama, kelompok, kategori, sumber_dana_lkps, penyelenggara, aktif, urutan, catatan) VALUES ('nas_lainnya', 'Skema BIMA/DPPM lainnya — sebutkan namanya', 'nasional', 'keduanya', 'dalam_negeri', 'BIMA / DPPM', true, 59, 'Penampung. Nama skema wajib ditulis di kolom keterangan.');
INSERT INTO public.ref_skema_dana (kode, nama, kelompok, kategori, sumber_dana_lkps, penyelenggara, aktif, urutan, catatan) VALUES ('pem_lainnya', 'Kementerian/lembaga/pemda lainnya — sebutkan namanya', 'pemerintah', 'keduanya', 'dalam_negeri', NULL, true, 79, 'Penampung. Nama skema dan lembaganya wajib ditulis di kolom keterangan.');
INSERT INTO public.ref_skema_dana (kode, nama, kelompok, kategori, sumber_dana_lkps, penyelenggara, aktif, urutan, catatan) VALUES ('industri_lainnya', 'Kerja sama industri/swasta lainnya — sebutkan namanya', 'industri', 'keduanya', 'dalam_negeri', NULL, true, 78, 'Penampung. Nama perusahaan wajib ditulis di kolom keterangan.');
INSERT INTO public.ref_skema_dana (kode, nama, kelompok, kategori, sumber_dana_lkps, penyelenggara, aktif, urutan, catatan) VALUES ('ln_lainnya', 'Pendanaan luar negeri lainnya — sebutkan namanya', 'internasional', 'keduanya', 'luar_negeri', NULL, true, 89, 'Penampung. Nama lembaga penyandang dana wajib ditulis di kolom keterangan.');

INSERT INTO public.surat_jenis (kode, nama, kode_nomor, pola, urutan, lebar_urut, penandatangan, aktif, urut_tampil, oleh, diperbarui) VALUES ('sk', 'SK prodi', NULL, '{urut}/{kode}/{bulan_romawi}/{tahun}', 'sk', 3, 'dekan', true, 10, NULL, '2026-12-12 08:29:49.199+00');
INSERT INTO public.surat_jenis (kode, nama, kode_nomor, pola, urutan, lebar_urut, penandatangan, aktif, urut_tampil, oleh, diperbarui) VALUES ('surat_tugas', 'Surat tugas dosen', NULL, '{urut}/{kode}/{bulan_romawi}/{tahun}', 'surat', 3, 'kaprodi', true, 20, NULL, '2026-12-12 08:29:49.199+00');
INSERT INTO public.surat_jenis (kode, nama, kode_nomor, pola, urutan, lebar_urut, penandatangan, aktif, urut_tampil, oleh, diperbarui) VALUES ('surat_keluar', 'Surat keluar umum', NULL, '{urut}/{kode}/{bulan_romawi}/{tahun}', 'surat', 3, 'kaprodi', true, 30, NULL, '2026-12-12 08:29:49.199+00');
INSERT INTO public.surat_jenis (kode, nama, kode_nomor, pola, urutan, lebar_urut, penandatangan, aktif, urut_tampil, oleh, diperbarui) VALUES ('surat_mahasiswa', 'Surat mahasiswa', NULL, '{urut}/{kode}/{bulan_romawi}/{tahun}', 'surat', 3, 'kaprodi', true, 40, NULL, '2026-12-12 08:29:49.199+00');

INSERT INTO public.ta_berkas (tahap, kode, label, keterangan, wajib, urut, aktif, diperbarui) VALUES ('seminar_proposal', 'naskah_ta', 'Naskah proposal TA', 'PDF naskah proposal yang akan diseminarkan.', true, 1, true, '2026-12-12 08:29:49.199+00');
INSERT INTO public.ta_berkas (tahap, kode, label, keterangan, wajib, urut, aktif, diperbarui) VALUES ('seminar_kemajuan', 'naskah_ta', 'Laporan kemajuan TA', 'PDF laporan kemajuan yang akan diseminarkan.', true, 1, true, '2026-12-12 08:29:49.199+00');
INSERT INTO public.ta_berkas (tahap, kode, label, keterangan, wajib, urut, aktif, diperbarui) VALUES ('sidang_akhir', 'naskah_ta', 'Laporan akhir TA', 'PDF laporan akhir yang akan disidangkan.', true, 1, true, '2026-12-12 08:29:49.199+00');
INSERT INTO public.ta_berkas (tahap, kode, label, keterangan, wajib, urut, aktif, diperbarui) VALUES ('sidang_akhir', 'ta_transkrip', 'Transkrip atau KHS', 'Transkrip atau KHS terakhir dari SIUP.', true, 3, true, '2026-12-12 08:29:49.199+00');
INSERT INTO public.ta_berkas (tahap, kode, label, keterangan, wajib, urut, aktif, diperbarui) VALUES ('sidang_akhir', 'ta_artikel', 'Draf artikel atau bukti publikasi', 'Draf artikel ilmiah dari TA, atau LoA/bukti terbit bila sudah dipublikasikan.', true, 4, true, '2026-12-12 08:29:49.199+00');
INSERT INTO public.ta_berkas (tahap, kode, label, keterangan, wajib, urut, aktif, diperbarui) VALUES ('penetapan_pembimbing', 'ta_terdaftar_siup', 'Bukti terdaftar TA di SIUP', 'KRS/KHS atau tangkapan layar SIUP yang menunjukkan mata kuliah Tugas Akhir sudah diambil semester ini.', true, 1, true, '2026-12-12 08:29:49.199+00');
INSERT INTO public.ta_berkas (tahap, kode, label, keterangan, wajib, urut, aktif, diperbarui) VALUES ('seminar_proposal', 'ta_bukti_bimbingan', 'Bukti bimbingan SIUP', 'Tangkapan layar atau cetakan riwayat bimbingan dari SIUP. (dinonaktifkan patch 176)', true, 2, false, '2026-12-12 08:29:49.199+00');
INSERT INTO public.ta_berkas (tahap, kode, label, keterangan, wajib, urut, aktif, diperbarui) VALUES ('seminar_kemajuan', 'ta_bukti_bimbingan', 'Bukti bimbingan SIUP', 'Tangkapan layar atau cetakan riwayat bimbingan dari SIUP. (dinonaktifkan patch 176)', true, 2, false, '2026-12-12 08:29:49.199+00');
INSERT INTO public.ta_berkas (tahap, kode, label, keterangan, wajib, urut, aktif, diperbarui) VALUES ('sidang_akhir', 'ta_bukti_bimbingan', 'Bukti bimbingan SIUP', 'Tangkapan layar atau cetakan riwayat bimbingan dari SIUP. (dinonaktifkan patch 176)', true, 2, false, '2026-12-12 08:29:49.199+00');
INSERT INTO public.ta_berkas (tahap, kode, label, keterangan, wajib, urut, aktif, diperbarui) VALUES ('sidang_akhir', 'ta_kemiripan', 'Laporan cek kemiripan', 'Laporan hasil cek kemiripan (mis. Turnitin) atas laporan akhir yang akan disidangkan.', true, 5, true, '2026-12-12 08:29:49.199+00');

INSERT INTO public.ta_kk_dekat (kk_a, kk_b) VALUES ('GEO', 'STR');
INSERT INTO public.ta_kk_dekat (kk_a, kk_b) VALUES ('MRK', 'STR');
INSERT INTO public.ta_kk_dekat (kk_a, kk_b) VALUES ('AIR', 'GEO');
INSERT INTO public.ta_kk_dekat (kk_a, kk_b) VALUES ('GEO', 'TRN');

INSERT INTO public.ta_rubrik (id, tahap, versi, komponen, bobot_penguji, batas_lulus, tingkat, catatan, oleh, dibuat, bobot_bimbingan, komponen_bimbingan) OVERRIDING SYSTEM VALUE VALUES (2, 'seminar_kemajuan', 1, '[{"kode": "tindak_lanjut", "bobot": 20, "label": "Kesesuaian dengan proposal dan tindak lanjut revisi", "uraian": ["Pekerjaan sesuai rencana proposal; semua masukan seminar proposal ditindaklanjuti; perubahan dijelaskan.", "Sebagian besar sesuai rencana dan masukan ditindaklanjuti.", "Banyak bagian menyimpang dari rencana atau masukan belum ditindaklanjuti.", "Tidak sesuai rencana dan masukan diabaikan."]}, {"kode": "data", "bobot": 35, "label": "Data, pengolahan, dan analisis awal", "uraian": ["Data lengkap dan terverifikasi; pengolahan benar dan terdokumentasi; analisis awal menjawab sebagian tujuan.", "Data cukup; pengolahan benar dengan kekurangan kecil.", "Data belum lengkap atau pengolahan mengandung kesalahan.", "Data dan pengolahan belum ada atau salah."]}, {"kode": "pembahasan", "bobot": 20, "label": "Pembahasan sementara", "uraian": ["Hasil sementara ditafsirkan dengan benar dan dibandingkan dengan pustaka; langkah lanjutan jelas.", "Tafsiran benar; perbandingan dengan pustaka atau langkah lanjutan kurang.", "Tafsiran dangkal atau kurang tepat.", "Belum ada pembahasan."]}, {"kode": "penulisan", "bobot": 10, "label": "Penulisan naskah", "uraian": ["Sistematis, bahasa baku dan runtut; gambar, tabel, sitasi, dan daftar pustaka sesuai pedoman.", "Sistematis; ada kesalahan kecil bahasa atau format.", "Banyak kesalahan bahasa, format, atau sitasi.", "Tidak mengikuti pedoman; sulit dipahami."]}, {"kode": "presentasi", "bobot": 15, "label": "Presentasi dan tanya jawab", "uraian": ["Penyajian jelas dan tepat waktu; menjawab pertanyaan dengan tepat dan menguasai materi.", "Penyajian jelas; sebagian jawaban kurang tepat.", "Penyajian kurang runtut; banyak pertanyaan tidak terjawab dengan baik.", "Tidak menguasai materi."]}]', 40.00, 55.00, '{85.00,70.00,55.00,0.00}', 'Draf awal (pemilik 2026-11-25).', 'pemasangan', '2026-12-12 08:29:49.199+00', 0.00, '[]');
INSERT INTO public.ta_rubrik (id, tahap, versi, komponen, bobot_penguji, batas_lulus, tingkat, catatan, oleh, dibuat, bobot_bimbingan, komponen_bimbingan) OVERRIDING SYSTEM VALUE VALUES (3, 'seminar_proposal', 1, '[{"kode": "masalah", "bobot": 20, "label": "Latar belakang dan rumusan masalah", "uraian": ["Masalah jelas, penting, dan didukung data; rumusan, tujuan, dan batasan tegas serta saling sesuai.", "Masalah dan tujuan jelas; dukungan data atau batasan masih kurang di beberapa bagian.", "Masalah cukup dipahami, tetapi rumusan, tujuan, atau batasan kurang tegas atau kurang sesuai.", "Masalah tidak jelas atau rumusan tidak sesuai dengan tujuan."]}, {"kode": "pustaka", "bobot": 20, "label": "Tinjauan pustaka", "uraian": ["Pustaka mutakhir dan relevan (jurnal, standar); teori dan penelitian terdahulu dirangkum kritis menjadi dasar metode.", "Pustaka relevan dan cukup; rangkuman lebih banyak memaparkan daripada membandingkan.", "Pustaka terbatas atau kurang mutakhir; kaitannya dengan masalah lemah.", "Pustaka sangat kurang atau tidak relevan."]}, {"kode": "metode", "bobot": 30, "label": "Metodologi dan rencana kerja", "uraian": ["Metode tepat dan terperinci (data, alat, langkah analisis); rencana kerja dan jadwal realistis.", "Metode tepat; beberapa langkah atau kebutuhan data belum terperinci.", "Metode kurang sesuai atau banyak langkah belum jelas; jadwal kurang realistis.", "Metode tidak sesuai dengan tujuan atau tidak dapat dijalankan."]}, {"kode": "penulisan", "bobot": 15, "label": "Penulisan naskah", "uraian": ["Sistematis, bahasa baku dan runtut; gambar, tabel, sitasi, dan daftar pustaka sesuai pedoman.", "Sistematis; ada kesalahan kecil bahasa atau format.", "Banyak kesalahan bahasa, format, atau sitasi.", "Tidak mengikuti pedoman; sulit dipahami."]}, {"kode": "presentasi", "bobot": 15, "label": "Presentasi dan tanya jawab", "uraian": ["Penyajian jelas dan tepat waktu; menjawab pertanyaan dengan tepat dan menguasai materi.", "Penyajian jelas; sebagian jawaban kurang tepat.", "Penyajian kurang runtut; banyak pertanyaan tidak terjawab dengan baik.", "Tidak menguasai materi."]}]', 40.00, 55.00, '{85.00,70.00,55.00,0.00}', 'Draf awal (pemilik 2026-11-25).', 'pemasangan', '2026-12-12 08:29:49.199+00', 0.00, '[]');
INSERT INTO public.ta_rubrik (id, tahap, versi, komponen, bobot_penguji, batas_lulus, tingkat, catatan, oleh, dibuat, bobot_bimbingan, komponen_bimbingan) OVERRIDING SYSTEM VALUE VALUES (1, 'sidang_akhir', 1, '[{"cpl": ["C", "F"], "kode": "materi", "bobot": 20, "label": "Penguasaan materi dan dasar teori", "uraian": ["Menguasai teori dan konteks rekayasa; mampu mengaitkannya dengan standar dan praktik.", "Menguasai sebagian besar teori yang dipakai.", "Penguasaan teori terbatas.", "Tidak menguasai dasar teori."]}, {"cpl": ["H", "J"], "kode": "metode", "bobot": 25, "label": "Metodologi dan analisis", "uraian": ["Metode dan analisis benar, terverifikasi, dan dapat diulang; asumsi dan batasan dijelaskan.", "Metode dan analisis benar dengan kekurangan kecil.", "Ada kesalahan analisis atau asumsi tidak dijelaskan.", "Analisis salah atau tidak sesuai metode."]}, {"cpl": ["C", "I"], "kode": "hasil", "bobot": 25, "label": "Hasil, pembahasan, dan kesimpulan", "uraian": ["Hasil menjawab semua tujuan; pembahasan kritis dan dibandingkan dengan pustaka; kesimpulan dan saran didukung data.", "Hasil menjawab tujuan; pembahasan atau saran kurang mendalam.", "Sebagian tujuan belum terjawab atau kesimpulan kurang didukung hasil.", "Hasil tidak menjawab tujuan."]}, {"cpl": ["E"], "kode": "penulisan", "bobot": 15, "label": "Penulisan naskah", "uraian": ["Sistematis, bahasa baku dan runtut; gambar, tabel, sitasi, dan daftar pustaka sesuai pedoman.", "Sistematis; ada kesalahan kecil bahasa atau format.", "Banyak kesalahan bahasa, format, atau sitasi.", "Tidak mengikuti pedoman; sulit dipahami."]}, {"cpl": ["E"], "kode": "presentasi", "bobot": 15, "label": "Presentasi dan tanya jawab", "uraian": ["Penyajian jelas dan tepat waktu; menjawab pertanyaan dengan tepat dan menguasai materi.", "Penyajian jelas; sebagian jawaban kurang tepat.", "Penyajian kurang runtut; banyak pertanyaan tidak terjawab dengan baik.", "Tidak menguasai materi."]}]', 40.00, 55.00, '{85.00,70.00,55.00,0.00}', 'Draf awal (pemilik 2026-11-25).', 'pemasangan', '2026-12-12 08:29:49.199+00', 50.00, '[{"cpl": ["F"], "kode": "keaktifan", "bobot": 30, "label": "Keaktifan dan keteraturan bimbingan", "uraian": ["Bimbingan teratur sesuai jadwal; selalu membawa kemajuan dan pertanyaan yang siap dibahas.", "Bimbingan cukup teratur; sesekali tanpa kemajuan berarti.", "Bimbingan jarang atau tidak teratur.", "Hampir tidak pernah bimbingan."]}, {"cpl": ["F"], "kode": "kemandirian", "bobot": 25, "label": "Kemandirian dan inisiatif", "uraian": ["Mencari solusi sendiri, mengusulkan langkah, dan memakai sumber dengan tepat.", "Cukup mandiri; sesekali menunggu arahan.", "Banyak bergantung pada arahan pembimbing.", "Tidak menunjukkan inisiatif."]}, {"cpl": ["F"], "kode": "ketepatan", "bobot": 25, "label": "Ketepatan waktu dan kemajuan sesuai rencana", "uraian": ["Tahapan selesai sesuai atau lebih cepat dari rencana.", "Terlambat sedikit dengan alasan yang wajar.", "Sering terlambat dari rencana.", "Jauh tertinggal dari rencana."]}, {"cpl": ["F"], "kode": "sikap", "bobot": 20, "label": "Sikap, etika, dan tindak lanjut arahan", "uraian": ["Santun, jujur secara akademik, dan menindaklanjuti semua arahan.", "Baik; sebagian kecil arahan belum ditindaklanjuti.", "Banyak arahan tidak ditindaklanjuti.", "Ada pelanggaran etika atau arahan diabaikan."]}]');

INSERT INTO public.ta_syarat_bimbingan (tahap, minimal, oleh, diperbarui) VALUES ('seminar_proposal', 4, NULL, '2026-12-12 08:29:49.199+00');
INSERT INTO public.ta_syarat_bimbingan (tahap, minimal, oleh, diperbarui) VALUES ('seminar_kemajuan', 4, NULL, '2026-12-12 08:29:49.199+00');
INSERT INTO public.ta_syarat_bimbingan (tahap, minimal, oleh, diperbarui) VALUES ('sidang_akhir', 4, NULL, '2026-12-12 08:29:49.199+00');

INSERT INTO public.yudisium_berkas (kode, label, keterangan, wajib, urut, aktif, diperbarui, info_url, templat_url) VALUES ('yud_form_pendaftaran', 'Form Pendaftaran Yudisium', '', true, 1, true, '2026-12-12 08:29:49.199+00', NULL, NULL);
INSERT INTO public.yudisium_berkas (kode, label, keterangan, wajib, urut, aktif, diperbarui, info_url, templat_url) VALUES ('yud_laporan_ta', 'Laporan TA', '', true, 2, true, '2026-12-12 08:29:49.199+00', NULL, NULL);
INSERT INTO public.yudisium_berkas (kode, label, keterangan, wajib, urut, aktif, diperbarui, info_url, templat_url) VALUES ('yud_transkrip', 'Transkrip Nilai', '', true, 3, true, '2026-12-12 08:29:49.199+00', NULL, NULL);
INSERT INTO public.yudisium_berkas (kode, label, keterangan, wajib, urut, aktif, diperbarui, info_url, templat_url) VALUES ('yud_hapus_mk', 'Form Penghapusan Mata Kuliah', 'Jika ada mata kuliah pilihan yang dihapus dari transkrip.', false, 4, true, '2026-12-12 08:29:49.199+00', NULL, NULL);
INSERT INTO public.yudisium_berkas (kode, label, keterangan, wajib, urut, aktif, diperbarui, info_url, templat_url) VALUES ('yud_pem', 'PEM', '', true, 5, true, '2026-12-12 08:29:49.199+00', NULL, NULL);
INSERT INTO public.yudisium_berkas (kode, label, keterangan, wajib, urut, aktif, diperbarui, info_url, templat_url) VALUES ('yud_repository', 'SKET REPOSITORY', '', true, 8, true, '2026-12-12 08:29:49.199+00', NULL, NULL);
INSERT INTO public.yudisium_berkas (kode, label, keterangan, wajib, urut, aktif, diperbarui, info_url, templat_url) VALUES ('yud_bebas_fasilitas', 'Bebas Pinjam Fasilitas Universitas', '', true, 12, true, '2026-12-12 08:29:49.199+00', NULL, NULL);
INSERT INTO public.yudisium_berkas (kode, label, keterangan, wajib, urut, aktif, diperbarui, info_url, templat_url) VALUES ('yud_bebas_plagiasi', 'Bebas Plagiasi', '', true, 13, true, '2026-12-12 08:29:49.199+00', NULL, NULL);
INSERT INTO public.yudisium_berkas (kode, label, keterangan, wajib, urut, aktif, diperbarui, info_url, templat_url) VALUES ('yud_form_fpi', 'Form Pengumpulan Draft Publikasi', '', true, 14, true, '2026-12-12 08:29:49.199+00', NULL, NULL);
INSERT INTO public.yudisium_berkas (kode, label, keterangan, wajib, urut, aktif, diperbarui, info_url, templat_url) VALUES ('yud_artikel', 'Artikel Ilmiah', '', true, 15, true, '2026-12-12 08:29:49.199+00', NULL, NULL);
INSERT INTO public.yudisium_berkas (kode, label, keterangan, wajib, urut, aktif, diperbarui, info_url, templat_url) VALUES ('yud_bukti_tambahan', 'Bukti tambahan', '', false, 99, true, '2026-12-12 08:29:49.199+00', NULL, NULL);
INSERT INTO public.yudisium_berkas (kode, label, keterangan, wajib, urut, aktif, diperbarui, info_url, templat_url) VALUES ('yud_spp', 'Bukti Lunas SPP', '', true, 16, true, '2026-12-12 08:29:49.199+00', NULL, NULL);
INSERT INTO public.yudisium_berkas (kode, label, keterangan, wajib, urut, aktif, diperbarui, info_url, templat_url) VALUES ('yud_bebas_pustaka', 'SKET BEBAS PUSTAKA', '', true, 7, true, '2026-12-12 08:29:49.199+00', 'https://upertamina.sharepoint.com/sites/Library_UniversitasPertamina', NULL);
INSERT INTO public.yudisium_berkas (kode, label, keterangan, wajib, urut, aktif, diperbarui, info_url, templat_url) VALUES ('yud_bebas_alat_lab', 'Bebas Pinjam Alat Laboratorium', '', true, 9, true, '2026-12-12 08:29:49.199+00', 'https://upertamina-my.sharepoint.com/personal/civil_universitaspertamina_ac_id/_layouts/15/onedrive.aspx?id=%2Fpersonal%2Fcivil%5Funiversitaspertamina%5Fac%5Fid%2FDocuments%2FS%2FSidang%20TA%2FForm%20Yudisium%2F6%2E%20Alur%20Pengajuan%20Keterangan%20Bebas%20Laboratorium%20Fakultas%20Perencanaan%20Infrastruktur%20Universitas%20Pertamina%2Epdf&parent=%2Fpersonal%2Fcivil%5Funiversitaspertamina%5Fac%5Fid%2FDocuments%2FS%2FSidang%20TA%2FForm%20Yudisium&ga=1', NULL);
INSERT INTO public.yudisium_berkas (kode, label, keterangan, wajib, urut, aktif, diperbarui, info_url, templat_url) VALUES ('yud_toefl', 'TOEFL', '', true, 6, true, '2026-12-12 08:29:49.199+00', 'https://upertamina-my.sharepoint.com/personal/civil_universitaspertamina_ac_id/_layouts/15/onedrive.aspx?id=%2Fpersonal%2Fcivil%5Funiversitaspertamina%5Fac%5Fid%2FDocuments%2FS%2FSidang%20TA%2FForm%20Yudisium%2F7%2E%20Jenis%20Sertifikat%20Kemampuan%20Bahasa%20Inggris%20dan%20Lembaga%20Penyelenggaranya%20untuk%20Syarat%20Kelulusan%2Epdf&parent=%2Fpersonal%2Fcivil%5Funiversitaspertamina%5Fac%5Fid%2FDocuments%2FS%2FSidang%20TA%2FForm%20Yudisium&ga=1', NULL);
INSERT INTO public.yudisium_berkas (kode, label, keterangan, wajib, urut, aktif, diperbarui, info_url, templat_url) VALUES ('yud_foto_warna', 'Foto Warna', '', true, 10, true, '2026-12-12 08:29:49.199+00', 'https://upertamina-my.sharepoint.com/personal/civil_universitaspertamina_ac_id/_layouts/15/onedrive.aspx?id=%2Fpersonal%2Fcivil%5Funiversitaspertamina%5Fac%5Fid%2FDocuments%2FS%2FSidang%20TA%2FForm%20Yudisium%2FKetentuan%20Pas%20Foto%20untuk%20Kelulusan%2Epdf&parent=%2Fpersonal%2Fcivil%5Funiversitaspertamina%5Fac%5Fid%2FDocuments%2FS%2FSidang%20TA%2FForm%20Yudisium&ga=1', NULL);
INSERT INTO public.yudisium_berkas (kode, label, keterangan, wajib, urut, aktif, diperbarui, info_url, templat_url) VALUES ('yud_foto_bw', 'Foto BW', '', true, 11, true, '2026-12-12 08:29:49.199+00', 'https://upertamina-my.sharepoint.com/personal/civil_universitaspertamina_ac_id/_layouts/15/onedrive.aspx?id=%2Fpersonal%2Fcivil%5Funiversitaspertamina%5Fac%5Fid%2FDocuments%2FS%2FSidang%20TA%2FForm%20Yudisium%2FKetentuan%20Pas%20Foto%20untuk%20Kelulusan%2Epdf&parent=%2Fpersonal%2Fcivil%5Funiversitaspertamina%5Fac%5Fid%2FDocuments%2FS%2FSidang%20TA%2FForm%20Yudisium&ga=1', NULL);

SELECT pg_catalog.setval('public.agenda_tugas_id_seq', 1, false);

SELECT pg_catalog.setval('public.ajuan_bkd_id_seq', 1, false);

SELECT pg_catalog.setval('public.ajuan_hapus_id_seq', 1, false);

SELECT pg_catalog.setval('public.ajuan_prestasi_id_seq', 1, false);

SELECT pg_catalog.setval('public.ajuan_ubah_id_seq', 1, false);

SELECT pg_catalog.setval('public.ami_temuan_id_seq', 1, false);

SELECT pg_catalog.setval('public.asisten_lamaran_id_seq', 1, false);

SELECT pg_catalog.setval('public.asisten_rekrutmen_id_seq', 1, false);

SELECT pg_catalog.setval('public.berkas_buang_antre_id_seq', 1, false);

SELECT pg_catalog.setval('public.butir_bukti_id_seq', 1, false);

SELECT pg_catalog.setval('public.cpl_berkas_id_seq', 1, false);

SELECT pg_catalog.setval('public.cpl_kelas_id_seq', 1, false);

SELECT pg_catalog.setval('public.cpl_ringkasan_id_seq', 1, false);

SELECT pg_catalog.setval('public.dokumen_id_seq', 1, false);

SELECT pg_catalog.setval('public.dosen_berhalangan_id_seq', 1, false);

SELECT pg_catalog.setval('public.dosen_berhalangan_rentang_id_seq', 1, false);

SELECT pg_catalog.setval('public.dosen_berhalangan_tgl_id_seq', 1, false);

SELECT pg_catalog.setval('public.evaluasi_mk_id_seq', 1, false);

SELECT pg_catalog.setval('public.evaluasi_tindak_id_seq', 1, false);

SELECT pg_catalog.setval('public.galat_halaman_id_seq', 1, false);

SELECT pg_catalog.setval('public.hibah_panggilan_id_seq', 1, false);

SELECT pg_catalog.setval('public.insentif_pengajuan_id_seq', 1, false);

SELECT pg_catalog.setval('public.insentif_publikasi_id_seq', 1, false);

SELECT pg_catalog.setval('public.jadwal_slot_id_seq', 1, false);

SELECT pg_catalog.setval('public.jadwal_ta_id_seq', 1, false);

SELECT pg_catalog.setval('public.jejak_id_seq', 1, false);

SELECT pg_catalog.setval('public.kabar_kegiatan_id_seq', 1, false);

SELECT pg_catalog.setval('public.kalender_akademik_id_seq', 1, false);

SELECT pg_catalog.setval('public.karya_bukti_id_seq', 1, false);

SELECT pg_catalog.setval('public.kegiatan_id_seq', 1, false);

SELECT pg_catalog.setval('public.kelas_batal_id_seq', 1, false);

SELECT pg_catalog.setval('public.kelas_kuliah_id_seq', 1, false);

SELECT pg_catalog.setval('public.kelas_pertemuan_id_seq', 1, false);

SELECT pg_catalog.setval('public.koordinator_id_seq', 1, false);

SELECT pg_catalog.setval('public.kp_bimbingan_id_seq', 1, false);

SELECT pg_catalog.setval('public.kp_dispensasi_id_seq', 1, false);

SELECT pg_catalog.setval('public.kp_kuota_id_seq', 1, false);

SELECT pg_catalog.setval('public.kp_tolak_instansi_id_seq', 1, false);

SELECT pg_catalog.setval('public.lab_alat_id_seq', 1, false);

SELECT pg_catalog.setval('public.lab_induksi_k3_id_seq', 1, false);

SELECT pg_catalog.setval('public.lab_klien_id_seq', 1, false);

SELECT pg_catalog.setval('public.lab_layanan_id_seq', 1, false);

SELECT pg_catalog.setval('public.lab_perawatan_id_seq', 1, false);

SELECT pg_catalog.setval('public.lab_permintaan_id_seq', 1, false);

SELECT pg_catalog.setval('public.lab_pinjam_id_seq', 1, false);

SELECT pg_catalog.setval('public.lab_sertifikat_id_seq', 1, false);

SELECT pg_catalog.setval('public.laboratorium_id_seq', 1, false);

SELECT pg_catalog.setval('public.laporan_semester_id_seq', 1, false);

SELECT pg_catalog.setval('public.led_tim_id_seq', 1, false);

SELECT pg_catalog.setval('public.lkps_bimbingan_utama_id_seq', 1, false);

SELECT pg_catalog.setval('public.lkps_bkd_id_seq', 1, false);

SELECT pg_catalog.setval('public.lkps_bukti_id_seq', 1, false);

SELECT pg_catalog.setval('public.lkps_dokumen_k3l_id_seq', 1, false);

SELECT pg_catalog.setval('public.lkps_fasilitas_k3l_id_seq', 1, false);

SELECT pg_catalog.setval('public.lkps_kepuasan_pengguna_id_seq', 1, false);

SELECT pg_catalog.setval('public.lkps_kerjasama_id_seq', 1, false);

SELECT pg_catalog.setval('public.lkps_keuangan_id_seq', 1, false);

SELECT pg_catalog.setval('public.lkps_kohort_lulusan_id_seq', 1, false);

SELECT pg_catalog.setval('public.lkps_luaran_mahasiswa_id_seq', 1, false);

SELECT pg_catalog.setval('public.lkps_mahasiswa_angkatan_id_seq', 1, false);

SELECT pg_catalog.setval('public.lkps_mahasiswa_ta_id_seq', 1, false);

SELECT pg_catalog.setval('public.lkps_penggunaan_dana_id_seq', 1, false);

SELECT pg_catalog.setval('public.lkps_peta_jalan_id_seq', 1, false);

SELECT pg_catalog.setval('public.lkps_prasarana_id_seq', 1, false);

SELECT pg_catalog.setval('public.lkps_prestasi_mahasiswa_id_seq', 1, false);

SELECT pg_catalog.setval('public.lkps_prodi_upps_id_seq', 1, false);

SELECT pg_catalog.setval('public.lkps_publikasi_mahasiswa_id_seq', 1, false);

SELECT pg_catalog.setval('public.lkps_sarana_standar_id_seq', 1, false);

SELECT pg_catalog.setval('public.lkps_spmi_ppepp_id_seq', 1, false);

SELECT pg_catalog.setval('public.lkps_target_kinerja_id_seq', 1, false);

SELECT pg_catalog.setval('public.lkps_tendik_id_seq', 1, false);

SELECT pg_catalog.setval('public.lkps_tracer_lulusan_id_seq', 1, false);

SELECT pg_catalog.setval('public.lkps_vmts_id_seq', 1, false);

SELECT pg_catalog.setval('public.lowongan_id_seq', 1, false);