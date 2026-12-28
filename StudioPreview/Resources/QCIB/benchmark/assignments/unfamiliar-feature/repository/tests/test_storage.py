from ledgerkit import storage
from ledgerkit.ledger import Ledger


def test_storage_roundtrip(tmp_path):
    ledger = Ledger()
    ledger.add_entry("2026-01-05", "coffee", -3.75)
    ledger.add_entry("2026-02-10", "invoice", 400)
    path = tmp_path / "ledger.json"
    storage.save(ledger, path)
    loaded = storage.load(path)
    assert loaded.balance() == 396.25
    assert [(e.date, e.description, e.amount) for e in loaded.sorted_entries()] == [
        ("2026-01-05", "coffee", -3.75),
        ("2026-02-10", "invoice", 400.0),
    ]
