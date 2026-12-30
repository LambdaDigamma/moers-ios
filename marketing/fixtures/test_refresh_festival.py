"""Replay the checked-in responses without contacting production."""
import json
import tempfile
import unittest
from pathlib import Path
from unittest.mock import patch

import refresh_festival as recorder


class FestivalRecordingTests(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.addCleanup(self.temp.cleanup)
        self.root = Path(self.temp.name)
        self.source = recorder.ROOT / "festival" / "de-DE"
        self.selection = json.loads((self.source / "selection.json").read_text())
        self.events = json.loads((self.source / "events.json").read_text())
        self.year = recorder.festival_day(self.events["data"][0]).year

    def replay(self, command):
        url = command[-1]
        if url == recorder.API + "events":
            return json.dumps(self.events).encode()
        if url.startswith(recorder.API):
            return (self.source / (url[len(recorder.API):].split("?")[0] + ".json")).read_bytes()
        if url.endswith(".geojson"):
            return (self.source / "map" / Path(url).name).read_bytes()
        return (self.source / "hero.jpg").read_bytes()

    def record(self, year):
        with patch.object(recorder.subprocess, "check_output", self.replay):
            return recorder.record(self.root, "de-DE", year, self.selection["venue_id"], {})

    def test_selection_and_layers_can_be_recreated(self):
        selection, _, _ = self.record(self.year)
        self.assertEqual(selection, self.selection)
        self.assertEqual((self.root / "hero.jpg").read_bytes(), (self.source / "hero.jpg").read_bytes())
        for layer in json.loads((self.root / "map/layers.json").read_text())["data"]:
            self.assertTrue((self.root / "map" / (layer["key"] + ".geojson")).is_file())

    def test_rejects_last_years_programme(self):
        with self.assertRaisesRegex(ValueError, "multi-day programme"):
            self.record(self.year + 1)

    def test_missing_photo_stops_refresh(self):
        for event in self.events["data"]:
            event.pop("image", None)
        with self.assertRaisesRegex(ValueError, "No photo"):
            self.record(self.year)
