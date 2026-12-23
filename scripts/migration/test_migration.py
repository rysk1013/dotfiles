"""Use only an isolated temporary home and repository."""
import json
import os
import shutil
import subprocess
import tempfile
import unittest
from pathlib import Path

from migration import MAC, Migration, windows_link_path, windows_targets


class WindowsRecoveryTest(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.home = Path(tmp.name).resolve()
        self.repo = self.home / "workspace/dotfiles"
        self.repo.mkdir(parents=True)
        subprocess.run(["git", "init", "-q"], cwd=self.repo, check=True)
        subprocess.run(["git", "-c", "user.name=Fixture", "-c", "user.email=test@example.invalid",
                        "-c", "commit.gpgsign=false", "-c", "core.hooksPath=.git/no-hooks",
                        "commit", "--allow-empty", "-qm", "fixture"], cwd=self.repo, check=True)
        self.mapping = self.home / "migration-targets.json"

    def job(self, **mapping):
        self.mapping.write_text(json.dumps(mapping), encoding="utf-8-sig")
        return Migration(self.home, self.repo, windows_targets(self.mapping), windows=True)

    def test_subset_and_saved_mapping(self):
        name = "Documents/PowerShell/Microsoft.PowerShell_profile.ps1"
        profile = self.home / name
        profile.parent.mkdir(parents=True)
        profile.write_text("local")
        job = self.job(powershell=name.replace("/", "\\"))
        with self.assertRaisesRegex(ValueError, "Missing target"):
            job.backup("wezterm")
        self.assertFalse(job.root.exists())
        folder = job.backup("all")
        profile.write_text("updated")
        expanded = self.job(powershell=name, nvim="AppData/Local/nvim", yazi="AppData/Roaming/yazi/config")
        with self.assertRaisesRegex(ValueError, "Target list changed"):
            expanded.restore(folder.name, "all", False, [])
        saved = Migration(self.home, self.repo, windows_targets(folder / "targets.json"), windows=True)
        saved.restore(folder.name, "all", True, [])
        self.assertEqual(profile.read_text(), "updated")
        saved.restore(folder.name, "powershell", False, [])
        self.assertEqual(profile.read_text(), "local")

    def test_reject_invalid_maps(self):
        for mapping in ({}, {"autohotkey": "script.ahk"}, {"unknown": "unknown"},
                        {"nvim": None}, {"wezterm": "C:\\wezterm"}, {"nvim": "../nvim"},
                        {"starship": "x/not-starship.toml"}, {"yazi": "unrelated/config"},
                        {"nvim": "workspace/dotfiles/nvim"}, {"nvim": "nvim", "yazi": "nvim/yazi"}):
            with self.subTest(mapping=mapping), self.assertRaises(ValueError):
                self.job(**mapping)
        self.mapping.write_text('{"nvim":"nvim","nvim":"other/nvim"}')
        with self.assertRaisesRegex(ValueError, "Duplicate"):
            windows_targets(self.mapping)

    def test_link_path_prefix(self):
        self.assertEqual(windows_link_path(r"\\?\C:\repo\windows\wezterm"), r"C:\repo\windows\wezterm")
        self.assertEqual(windows_link_path(r"..\wezterm"), r"..\wezterm")
        with self.assertRaises(ValueError):
            windows_link_path(r"\\?\UNC\host\share\wezterm")

    def test_single_target_snapshot_and_wrong_type(self):
        job = self.job(starship=".config/starship.toml", wezterm=".config/wezterm")
        folder = job.backup("starship")
        self.assertEqual(list(windows_targets(folder / "targets.json")), ["starship"])
        wrong = self.home / ".config/wezterm"
        wrong.parent.mkdir()
        wrong.write_text("not a directory")
        with self.assertRaisesRegex(ValueError, "Unexpected Windows target type"):
            job.backup("wezterm")
        wrong.unlink()
        wrong.symlink_to(self.repo, target_is_directory=True)
        with self.assertRaisesRegex(ValueError, "Unexpected link destination"):
            job.backup("wezterm")

    def test_file_and_directory_links(self):
        job = self.job(starship=".config/starship.toml", wezterm=".config/wezterm")
        root = self.home / ".config"
        root.mkdir()
        starship = self.repo / "windows/starship/starship.toml"
        starship.parent.mkdir(parents=True)
        starship.write_text("original")
        wezterm = self.repo / "windows/wezterm"
        wezterm.mkdir()
        (wezterm / "wezterm.lua").write_text("original")
        for source in (starship, wezterm):
            (root / source.name).symlink_to(source, target_is_directory=source.is_dir())
        folder = job.backup("all")
        (root / starship.name).unlink()
        (root / wezterm.name).unlink()
        (root / wezterm.name).mkdir()
        added = root / "wezterm/platform.lua"
        added.write_text("new")
        with self.assertRaises(ValueError):
            job.restore(folder.name, "all", True, [])
        job.restore(folder.name, "all", False, [".config/wezterm/platform.lua"])
        job.load(folder.name, "all", True)
        self.assertTrue((root / starship.name).samefile(starship))
        self.assertTrue((root / wezterm.name).samefile(wezterm))

    def test_local_directories_and_unapproved_link(self):
        job = self.job(nvim="Local/nvim", yazi="Roaming/yazi/config")
        for name in job.select("all"):
            (self.home / name).mkdir(parents=True)
        config = self.home / "Local/nvim/init.lua"
        config.write_text("saved")
        folder = job.backup("all")
        config.write_text("changed")
        job.restore(folder.name, "nvim", False, [])
        self.assertEqual(config.read_text(), "saved")
        link = self.home / "Roaming/yazi/config"
        link.rmdir()
        link.symlink_to(self.repo, target_is_directory=True)
        with self.assertRaisesRegex(ValueError, "No approved"):
            job.backup("yazi")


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
