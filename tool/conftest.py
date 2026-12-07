import pytest


@pytest.fixture(autouse=True)
def _skip_running_app_check(monkeypatch):
    # Tests never touch the real vault; the guard stays on for real runs.
    monkeypatch.setenv("VAULT_DEDUPE_SKIP_APP_CHECK", "1")
