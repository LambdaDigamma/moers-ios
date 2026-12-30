"""Record public festival responses once. Capture and export never run this script."""
import argparse
import json
import re
import subprocess
import tempfile
from datetime import datetime, timedelta
from pathlib import Path
from zoneinfo import ZoneInfo

ROOT = Path(__file__).resolve().parent
API = "https://moers.app/api/v2/festival/"
SPEC = (ROOT.parent.parent / "api/openapi-festival.yml").read_text()
VERSION = re.search(r"^  version: '([^']+)'", SPEC, re.M)[1]
LOCALES = ("de-DE", "en-US")


def festival_day(event):
    instant = datetime.fromisoformat(event["start_date"].replace("Z", "+00:00"))
    return (instant.astimezone(ZoneInfo("Europe/Berlin")) - timedelta(hours=3)).date()


def record(folder, locale, year, venue_id, assets):
    def fetch(url):
        return subprocess.check_output([
            "curl", "--fail", "--silent", "--show-error", "--retry", "2",
            "--max-time", "60", "-H", f"Accept-Language: {locale}",
            "-H", f"Moers-Version: {VERSION}", url,
        ])

    def save(name, value):
        path = folder / name
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(json.dumps(value, ensure_ascii=False, indent=2) + "\n")

    def index(route):
        response = json.loads(fetch(API + route))
        save(route.split("?")[0] + ".json", response)
        return response["data"]

    events = index("events")
    venues = index("venues")
    venue_ids = {v["id"] for v in venues}
    if venue_id not in venue_ids or not any(e["venue_id"] == venue_id for e in events):
        raise ValueError(f"Select a venue with events from {sorted(venue_ids)}")
    scheduled = sorted((e for e in events if e["start_date"]), key=lambda e: e["start_date"])
    days = sorted({festival_day(e) for e in scheduled})
    if len(days) < 2 or any(day.year != year for day in days):
        raise ValueError(f"Expected a multi-day programme for {year}, got {days}")
    # AutomaticSnapshots opens the first row of the second festival day.
    hero = next(e for e in scheduled if festival_day(e) == days[1])
    if hero["venue_id"] not in venue_ids:
        raise ValueError("Missing hero venue")
    selection = dict(event_id=hero["id"], venue_id=venue_id, day_index=1)
    save("selection.json", selection)
    if not hero.get("image"):
        raise ValueError(f"No photo for the first event on day two: {hero['title']}")
    image = hero["image"]["url"]
    if image not in assets:
        assets[image] = fetch(image)
    if not assets[image].startswith(b"\xff\xd8"):
        raise ValueError("Expected a JPEG for the first event on day two")
    (folder / "hero.jpg").write_bytes(assets[image])
    for layer in index("map/layers"):
        key, url = layer["key"], layer["url"]
        if not re.fullmatch(r"[a-zA-Z0-9_-]+", key):
            raise ValueError(key)
        if url not in assets:
            assets[url] = fetch(url)
        geo = json.loads(assets[url])
        if geo.get("type") != "FeatureCollection":
            raise ValueError(url)
        (folder / "map" / f"{key}.geojson").write_bytes(assets[url])
    for route in ("app-config?platform=ios", "screens/news", "stream"):
        index(route)
    print(locale, len(events), len(venues), hero["title"], selection)
    return selection, {e["id"]: (e["start_date"], e["venue_id"]) for e in events}, venue_ids


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--year", required=True, type=int)
    parser.add_argument("--venue", required=True, type=int)
    args = parser.parse_args()
    with tempfile.TemporaryDirectory(dir=ROOT) as temp:
        assets = {}
        selections = [record(Path(temp) / tag, tag, args.year, args.venue, assets)
                      for tag in LOCALES]
        if selections[0] != selections[1]:
            raise ValueError("Programme or selection differs across languages")
        for tag in LOCALES:
            target = ROOT / "festival" / tag
            if target.exists():
                target.rename(Path(temp) / ("previous-" + tag))
            target.parent.mkdir(exist_ok=True)
            (Path(temp) / tag).rename(target)


if __name__ == "__main__":
    main()
