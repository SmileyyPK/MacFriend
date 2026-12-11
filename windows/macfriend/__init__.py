"""MacFriend na Windows: pikselowy smoczek Iskra spaceruje nad paskiem zadań i opowiada ciekawostki."""

try:  # plik dopisuje packaging/build.py na podstawie tagu wersji
    from ._build_version import VERSION as __version__
except ImportError:
    __version__ = "1.5.0"

REPO = "MacFriend"  # github.com/SmileyyPK/<REPO>: stąd sprawdzanie aktualizacji
APP_NAME = "MacFriend"  # nazwa plików w Releases
