"""Urutan penulis karya (patch 279, pemilik 2026-12-12): bangun.urutkan_penulis."""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import bangun  # noqa: E402


def _d(nama, peran="anggota"):
    return {"nama": nama, "slug": nama.lower().replace(" ", "-"), "peran": peran, "korespondensi": False}


DTPS = [_d("Budi Contoh"), _d("Indra Contoh", "penulis_pertama"), _d("Ani Contoh")]
ID = {"Budi Contoh": "id-b", "Indra Contoh": "id-i", "Ani Contoh": "id-a"}


def _nama(xs):
    return [x["nama"] for x in xs]


def test_without_order_first_author_then_alphabetical_then_outside():
    hasil = bangun.urutkan_penulis(DTPS, ["Zaki Luar"], [], ID)
    assert _nama(hasil) == ["Indra Contoh", "Ani Contoh", "Budi Contoh", "Zaki Luar"]
    assert hasil[-1]["luar"] is True and hasil[-1]["slug"] == ""


def test_order_interleaves_lecturers_and_outside_authors():
    hasil = bangun.urutkan_penulis(DTPS, ["Zaki Luar"], ["id-b", "Zaki Luar", "id-i", "id-a"], ID)
    assert _nama(hasil) == ["Budi Contoh", "Zaki Luar", "Indra Contoh", "Ani Contoh"]


def test_unlisted_authors_follow_in_old_rule_order():
    # Rekan yang mengklaim belakangan belum ada di urutan.
    hasil = bangun.urutkan_penulis(DTPS, ["Zaki Luar"], ["Zaki Luar", "id-b"], ID)
    assert _nama(hasil) == ["Zaki Luar", "Budi Contoh", "Indra Contoh", "Ani Contoh"]


def test_stale_and_duplicate_entries_are_ignored():
    hasil = bangun.urutkan_penulis(DTPS, [], ["id-lama", "id-a", " ", "id-i", "id-a"], ID)
    assert _nama(hasil) == ["Ani Contoh", "Indra Contoh", "Budi Contoh"]


def test_output_has_no_dosen_id():
    hasil = bangun.urutkan_penulis(DTPS, [], ["id-a"], ID)
    assert all("dosen_id" not in x and "id-a" not in x.values() for x in hasil)
