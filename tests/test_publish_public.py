from importlib.machinery import SourceFileLoader
from importlib.util import module_from_spec, spec_from_loader
from pathlib import Path
import tempfile
import unittest

loader = SourceFileLoader("promotion", str(Path(__file__).resolve().parents[1] / "scripts/publish-public"))
spec = spec_from_loader(loader.name, loader)
promotion = module_from_spec(spec)
loader.exec_module(promotion)


class PromotionTests(unittest.TestCase):
    def setUp(self):
        self.receipt = dict(zip_sha256="a" * 64, source_commit="b" * 40, version="0.7.1",
                            build=16, from_version="0.7.0", from_build=15, evidence="Native smoke record")
        self.receipt.update(dict.fromkeys(promotion.TESTS, True))

    def validate(self, previous):
        promotion.valid_receipt(self.receipt, "a" * 64, "0.7.1", 16, previous, "b" * 40)

    def test_github_notes_start_with_the_versioned_mac_download(self):
        notes = "## 简体中文\n\n- 新增应用内更新。\n\n## English\n\n- In-app updates."
        body = promotion.github_release_notes("v0.7.1", notes)
        download = "https://github.com/rendeyuwei/Tipwink/releases/download/v0.7.1/Tipwink-macOS-arm64.zip"
        self.assertEqual(body.splitlines()[0], f"## [下载 Mac 版 · Download for Mac]({download})")
        self.assertIn("Apple silicon · macOS 26 or later", body)
        self.assertTrue(body.endswith(f"\n\n{notes}\n"))

    def test_github_notes_reuse_an_existing_download_header(self):
        body = promotion.github_release_notes("v0.7.1", "Release notes.\n")
        self.assertEqual(promotion.github_release_notes("v0.7.1", body), body)

    def test_bootstrap_and_normal_receipt(self):
        self.validate(None)
        self.validate(("0.7.0", 15))

    def test_wrong_baseline_is_rejected(self):
        with self.assertRaises(ValueError):
            self.validate(("0.6.4", 13))

    def test_receipt_must_match_exact_candidate(self):
        self.receipt["zip_sha256"] = "c" * 64
        with self.assertRaises(ValueError):
            self.validate(None)

    def test_missing_install_evidence_is_rejected(self):
        self.receipt.pop("install")
        with self.assertRaises(ValueError):
            self.validate(None)

    def test_feed_read_rejects_more_than_one_item(self):
        with tempfile.TemporaryDirectory() as tmp:
            path = Path(tmp) / "feed.xml"
            path.write_text("<rss><channel><item/><item/></channel></rss>")
            with self.assertRaises(ValueError):
                promotion.cast_version(path)
