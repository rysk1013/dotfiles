"""Use only an isolated temporary home and repository."""
import os
import shutil
import subprocess
import tempfile
import unittest
from pathlib import Path

from migration import MAC, Migration


class RecoveryTest(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.home = Path(tmp.name).resolve()
        self.repo = self.home / "Workspace/dotfiles"
        self.repo.mkdir(parents=True)
        subprocess.run(["git", "init", "-q"], cwd=self.repo, check=True)
        subprocess.run(["git", "-c", "user.name=Fixture", "-c", "user.email=test@example.invalid",
                        "-c", "commit.gpgsign=false", "-c", "core.hooksPath=/dev/null",
                        "commit", "--allow-empty", "-qm", "fixture"], cwd=self.repo, check=True)
        self.job = Migration(self.home, self.repo, MAC)
        self.zsh = self.home / ".zshrc"
        self.zsh.write_text("initial")
        self.zsh.chmod(0o640)
        self.local = self.home / ".zsh.d/local.zsh"
        self.local.parent.mkdir()
        self.local.write_text("local")
        self.link = self.home / ".config/nvim"
        self.link.parent.mkdir()
        self.source = self.repo / "mac/nvim"
        self.source.mkdir(parents=True)
        (self.source / "init.lua").write_text("original")
        self.raw = os.path.relpath(self.source, self.link.parent)
        self.link.symlink_to(self.raw)
        self.folder = self.job.backup("all")

    def restore(self, app, dry=False, created=()):
        self.job.restore(self.folder.name, app, dry, created)

    def test_scoped_restore_and_full_verification(self):
        self.zsh.write_text("changed")
        self.local.write_text("changed")
        self.link.unlink()
        self.source.rename(self.repo / "moved")
        self.link.mkdir()
        (self.link / "init.lua").write_text("new")
        self.restore("nvim", True)
        self.assertFalse(self.source.exists())
        self.assertFalse(self.link.is_symlink())
        self.restore("nvim")
        self.assertEqual(os.readlink(self.link), self.raw)
        self.assertEqual((self.link / "init.lua").read_text(), "original")
        self.assertEqual(self.zsh.read_text(), "changed")
        self.restore("zsh")
        self.assertEqual(self.zsh.stat().st_mode & 0o777, 0o640)
        self.assertEqual(self.local.read_text(), "local")
        self.job.load(self.folder.name, "all", True)
        self.assertTrue(any(self.folder.glob("restore-*/.zshrc")))

    def test_restore_disabled_lazyvim(self):
        link = self.home / ".config/lazy-vim"
        source = self.repo / "mac/lazy-vim"
        source.mkdir()
        (source / "init.lua").write_text("original")
        (source / ".nvimlog").write_text("local log")
        link.symlink_to(source)
        self.folder = self.job.backup("lazy-vim")
        link.rename(self.folder / "previous-link")
        source.rename(self.folder / "previous-source")
        self.restore("lazy-vim", True)
        self.assertFalse(link.is_symlink())
        self.restore("lazy-vim")
        self.assertEqual(link.readlink(), source)
        self.assertEqual((link / ".nvimlog").read_text(), "local log")
        self.job.load(self.folder.name, "lazy-vim", True)

    def test_absent_needs_explicit_ownership(self):
        vim = self.home / ".vimrc"
        vim.write_text("new")
        with self.assertRaises(ValueError):
            self.restore("vim")
        self.assertTrue(vim.exists())
        self.restore("vim", created=[".vimrc"])
        self.assertFalse(vim.exists())
        self.assertEqual(next(self.folder.glob("restore-*/.vimrc")).read_text(), "new")

    def test_conflict_is_detected_before_first_move(self):
        self.zsh.write_text("changed")
        extra = self.local.with_name("later.zsh")
        extra.write_text("keep")
        with self.assertRaises(ValueError):
            self.restore("all")
        self.assertEqual(self.zsh.read_text(), "changed")
        self.assertEqual(extra.read_text(), "keep")

    def test_tampering_and_parent_link(self):
        (self.folder / "home/.zshrc").write_text("damaged")
        with self.assertRaises(ValueError):
            self.restore("zsh")
        with self.assertRaises(ValueError):
            self.job.load("../outside", "all", False)
        self.link.parent.rename(self.home / "old")
        self.link.parent.symlink_to(self.home / "old")
        with self.assertRaises(ValueError):
            self.restore("nvim")

    def test_extra_file_requires_individual_confirmation(self):
        self.link.unlink()
        self.link.mkdir()
        added = self.link / "platform.lua"
        added.write_text("new")
        other = self.link / "local.lua"
        other.write_text("keep")
        confirmed = [".config/nvim/platform.lua"]
        with self.assertRaises(ValueError):
            self.restore("nvim", created=confirmed)
        self.assertEqual(other.read_text(), "keep")
        other.unlink()
        with self.assertRaises(ValueError):
            self.restore("nvim")
        self.restore("nvim", created=confirmed)
        self.assertTrue(self.link.is_symlink())
        self.assertEqual(next(self.folder.glob("restore-*/.config/nvim/platform.lua")).read_text(), "new")

    def test_legacy_target_conflict(self):
        self.link.unlink()
        (self.source / "init.lua").write_text("independent change")
        with self.assertRaises(ValueError):
            self.restore("nvim")
        self.assertFalse(self.link.is_symlink())

    def test_local_change_detected_before_chezmoi(self):
        self.local.write_text("unexpected")
        with self.assertRaisesRegex(ValueError, "Local file changed"):
            self.job.verify_applied(self.folder.name, "zsh")

    @unittest.skipUnless(shutil.which("chezmoi"), "requires chezmoi")
    def test_starship_roundtrip(self):
        target = self.repo / MAC["starship"][".config/starship.toml"]
        target.parent.mkdir(parents=True)
        target.write_text("add_newline = true\n")
        path = self.home / ".config/starship.toml"
        path.symlink_to(target)
        snap = self.job.backup("starship")
        src = self.home / "source"
        (src / "dot_config").mkdir(parents=True)
        (src / "dot_config/starship.toml").write_bytes(target.read_bytes())
        config = self.home / "config.toml"
        config.touch()
        cm = ["chezmoi", "--destination", str(self.home), "--source", str(src),
              "--config", str(config), "--persistent-state", str(self.home / "state.db")]
        for attempt in range(2):
            self.assertEqual(path.readlink(), target)
            path.unlink()
            # Only our disposable test home may bypass the second apply prompt.
            flags = ["--force"] if attempt else []
            subprocess.run([*cm, "apply", *flags, str(path)], check=True)
            subprocess.run([*cm, "verify", str(path)], check=True)
            self.assertFalse(path.is_symlink())
            self.assertEqual(path.read_bytes(), target.read_bytes())
            if not attempt:
                self.job.restore(snap.name, "starship", True, [])
                self.job.restore(snap.name, "starship", False, [])

    def test_file_link_and_disabled_app(self):
        target = self.repo / MAC["starship"][".config/starship.toml"]
        target.parent.mkdir()
        target.write_text("palette = 'test'")
        path = self.home / ".config/starship.toml"
        path.symlink_to(target)
        snap = self.job.backup("starship")
        path.unlink()
        path.write_text("after migration")
        self.job.restore(snap.name, "starship", False, [])
        self.assertEqual(path.readlink(), target)
        self.link.unlink()
        self.restore("nvim")
        self.assertEqual(self.link.readlink(), Path(self.raw))


if __name__ == "__main__":
    unittest.main()
