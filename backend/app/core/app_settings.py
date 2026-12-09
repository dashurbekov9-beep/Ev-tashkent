import json
from pathlib import Path

SETTINGS_FILE = Path(__file__).resolve().parents[2] / "app_settings.json"
DEFAULT_SETTINGS = {"show_extra_station_details": False}


def get_app_settings() -> dict:
    if SETTINGS_FILE.exists():
        try:
            data = json.loads(SETTINGS_FILE.read_text(encoding="utf-8"))
            return {
                "show_extra_station_details": bool(
                    data.get("show_extra_station_details", False)
                )
            }
        except Exception:
            pass
    return dict(DEFAULT_SETTINGS)


def update_app_settings(show_extra_station_details: bool) -> dict:
    data = {"show_extra_station_details": bool(show_extra_station_details)}
    SETTINGS_FILE.write_text(json.dumps(data, indent=2), encoding="utf-8")
    return data
