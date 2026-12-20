"""Exercise the deployment rules with a disposable source, config and destination."""
import json
import os
import shutil
import subprocess
import tempfile
import unittest
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
CHEZMOI = shutil.which("chezmoi")


class Deployment(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.base = Path(tmp.name).resolve()
        self.source = self.base / "dotfiles"
        self.dest = self.base / "dest"
        self.config = self.base / "chezmoi.toml"
        self.bin = self.base / "bin"
        self.os_name = "darwin"
        for path in (self.source / "home", self.dest, self.bin):
            path.mkdir(parents=True)
        subprocess.run(["git", "init", "-q", str(self.source)], check=True)
        for name in (".chezmoiroot", "home/.chezmoi.toml.tmpl", "home/.chezmoiignore"):
            shutil.copyfile(ROOT / name, self.source / name)
        self.config.touch()
        # Isolate system-wide .app probes from applications actually installed on the host.
        rules = self.source / "home/.chezmoiignore"
        rules.write_text(rules.read_text().replace('"/Applications"', '"./mock-apps"'))
        (self.source / "outside").touch()

    def cm(self, *args, init=False):
        cmd = [CHEZMOI, "--destination", self.dest, "--config", self.config,
               "--cache", self.base / "cache", "--persistent-state", self.base / "state",
               "--override-data", json.dumps({"chezmoi": {
                   "os": self.os_name, "homeDir": str(self.dest)}})]
        if init:
            # init reads the native OS before --override-data takes effect.
            template = "home/.chezmoi.toml.tmpl"
            contents = (ROOT / template).read_text()
            (self.source / template).write_text(
                contents.replace(".chezmoi.os", json.dumps(self.os_name)))
            cmd.extend(["--source", self.source, "init", "--config-path", self.config, "--force"])
        result = subprocess.run([*cmd, *args], cwd=self.base, text=True, capture_output=True,
                                stdin=subprocess.DEVNULL, env=dict(os.environ, PATH=str(self.bin)))
        self.assertEqual(result.returncode, 0, result.stderr)
        return result.stdout

    def fixture(self, name, content="managed\n"):
        path = self.source / "home" / name
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(content)

    def install(self, *names):
        for name in names:
            (self.bin / name).symlink_to("/usr/bin/true")

    def files(self):
        return set(self.cm("managed", "--include=files").splitlines())

    def test_initialization_and_flags(self):
        self.install("bash", "vim", "nvim")
        for name in ("dot_bashrc", "dot_vimrc", "dot_config/lazy-vim/init.lua", "unknown"):
            self.fixture(name)
        self.cm("--promptDefaults", init=True)
        self.assertEqual(self.files(), set())
        for question, expected in [("Bash", ".bashrc"), ("Vim", ".vimrc"),
                                   ("LazyVim", ".config/lazy-vim/init.lua")]:
            self.cm("--prompt", "--promptBool", f"Enable {question} configuration=true",
                    "--promptDefaults", init=True)
            self.cm(init=True)
            self.assertEqual(self.files(), {expected})
        self.cm("apply")
        self.cm("--prompt", "--promptDefaults", init=True)
        self.cm("apply")
        self.assertEqual(self.files(), set())
        self.assertTrue((self.dest / ".config/lazy-vim/init.lua").is_file())

    def test_optional_bash_and_vim(self):
        for name in ("dot_bashrc", "dot_vimrc"):
            self.fixture(name, (ROOT / "home" / name).read_text())
        self.cm("--promptDefaults", init=True)
        self.cm("apply")
        for question, name, target in (("Bash", "dot_bashrc", ".bashrc"),
                                       ("Vim", "dot_vimrc", ".vimrc")):
            path = self.dest / target
            self.assertFalse(path.exists())
            self.cm("--prompt", "--promptDefaults", "--promptBool",
                    f"Enable {question} configuration=true", init=True)
            self.assertEqual(self.files(), set())
            self.install(question.lower())
            self.assertEqual(self.files(), {target})
            self.cm("apply")
            self.cm("verify")
            self.assertEqual(path.read_bytes(), (ROOT / "home" / name).read_bytes())
            self.assertEqual(Path(self.cm("source-path", path).strip()), self.source / "home" / name)
            self.cm("--prompt", "--promptDefaults", init=True)
            path.write_text("local\n")
            self.cm("apply")
            self.assertEqual(self.files(), set())
            self.assertEqual(path.read_text(), "local\n")

    def test_install_and_remove(self):
        self.cm("--promptDefaults", init=True)
        self.fixture("dot_config/tmux/tmux.conf")
        self.cm("apply")
        target = self.dest / ".config/tmux/tmux.conf"
        self.assertFalse(target.parent.exists())
        self.install("tmux")
        self.cm("apply")
        self.assertEqual(target.read_text(), "managed\n")
        self.cm("verify")
        (self.bin / "tmux").unlink()
        target.write_text("local")
        self.cm("apply")
        self.assertEqual(target.read_text(), "local")

    def test_nvim_lockfile(self):
        self.cm("--promptDefaults", init=True)
        name = "dot_config/nvim/lazy-lock.json"
        self.fixture(name, (ROOT / "home" / name).read_text())
        self.fixture("dot_config/lazy-vim/init.lua")
        self.assertEqual(self.files(), set())
        self.install("nvim")
        self.assertEqual(self.files(), {".config/nvim/lazy-lock.json"})
        self.cm("apply")
        lock = self.dest / ".config/nvim/lazy-lock.json"
        local = lock.with_name("local.lua")
        local.write_text("-- local\n")
        updated = json.loads(lock.read_text())
        updated["test-plugin"] = {"branch": "main", "commit": "a" * 40}
        lock.write_text(json.dumps(updated) + "\n")
        self.assertIn("test-plugin", self.cm("--no-pager", "diff", lock))
        self.cm("re-add", lock)
        self.assertEqual((self.source / "home" / name).read_text(), lock.read_text())
        self.assertEqual(self.files(), {".config/nvim/lazy-lock.json"})
        self.cm("apply")
        self.cm("verify")
        self.assertEqual(local.read_text(), "-- local\n")

    def test_lazyvim_profile(self):
        self.cm("--prompt", "--promptDefaults", "--promptBool",
                "Enable LazyVim configuration=true", init=True)
        name = "dot_config/lazy-vim/lazy-lock.json"
        self.fixture(name, (ROOT / "home" / name).read_text())
        self.fixture("dot_config/nvim/lazy-lock.json", "{}\n")
        self.assertEqual(self.files(), set())
        self.install("nvim")
        self.cm("apply")
        lock = self.dest / ".config/lazy-vim/lazy-lock.json"
        normal = self.dest / ".config/nvim/lazy-lock.json"
        updated = json.loads(lock.read_text())
        updated["LazyVim"]["commit"] = "a" * 40
        lock.write_text(json.dumps(updated) + "\n")
        self.cm("re-add", lock)
        self.assertEqual((self.source / "home" / name).read_text(), lock.read_text())
        self.assertEqual(normal.read_text(), "{}\n")
        self.cm("verify")
        self.cm("--prompt", "--promptDefaults", init=True)
        self.assertEqual(self.files(), {".config/nvim/lazy-lock.json"})
        self.cm("apply")
        self.assertTrue(lock.is_file())

    def test_starship_layouts(self):
        self.install("starship")
        for name in ("dot_config/starship.toml.tmpl", ".chezmoitemplates/starship/common.toml"):
            self.fixture(name, (ROOT / "home" / name).read_text())
        for system in ("darwin", "windows"):
            self.os_name = system
            self.cm("--promptDefaults", init=True)
            rendered = self.cm("cat", self.dest / ".config/starship.toml")
            self.assertIn("[palettes.tokyonight]", rendered)
            self.assertEqual("right_format =" in rendered, system == "darwin")
            self.assertEqual("$fill" in rendered, system == "windows")

    def test_windows_and_unsupported_os(self):
        self.install("starship", "wezterm", "zsh")
        self.fixture("dot_config/starship.toml")
        self.fixture("dot_config/wezterm/wezterm.lua")
        self.fixture("dot_zshrc")
        self.os_name = "windows"
        self.cm(init=True)
        self.assertEqual(self.files(), {".config/starship.toml", ".config/wezterm/wezterm.lua"})
        self.os_name = "linux"
        self.cm(init=True)
        self.assertEqual(self.files(), set())

    def test_ghostty(self):
        self.cm("--promptDefaults", init=True)
        source = "private_Library/private_Application Support/com.mitchellh.ghostty/config.ghostty"
        content = (ROOT / "home" / source).read_text()
        self.fixture(source, content)
        name = "Library/Application Support/com.mitchellh.ghostty/config.ghostty"
        target = self.dest / name
        self.cm("apply")
        self.assertFalse(target.parent.exists())

        legacy = target.with_name("config")
        legacy.parent.mkdir(parents=True)
        legacy.write_text("local")
        self.install("code")
        self.cm("apply")
        self.assertFalse(target.exists())
        for parent in (self.dest / "Library", target.parent.parent):
            self.assertEqual(parent.stat().st_mode & 0o777, 0o700)

        bundle = self.dest / "Applications/Ghostty.app"
        bundle.mkdir(parents=True)
        self.assertEqual(self.files(), {name})
        self.cm("apply")
        self.assertEqual(target.read_text(), content)
        bundle.rmdir()
        target.write_text("local override")
        self.cm("apply")
        self.assertEqual(target.read_text(), "local override")
        self.assertEqual(legacy.read_text(), "local")
        self.install("ghostty")
        self.assertEqual(self.files(), {name})
        self.os_name = "windows"
        self.cm(init=True)
        self.assertEqual(self.files(), set())

    def test_zed(self):
        self.cm("--promptDefaults", init=True)
        source = "dot_config/zed/private_settings.json"
        content = (ROOT / "home" / source).read_text()
        self.fixture(source, content)
        target = self.dest / ".config/zed/settings.json"
        target.parent.mkdir(parents=True)
        keymap = target.with_name("keymap.json")
        keymap.write_text("local")
        self.cm("apply")
        self.assertFalse(target.exists())
        bundle = self.dest / "Applications/Zed.app"
        bundle.mkdir(parents=True)
        self.cm("apply")
        self.assertEqual(target.read_text(), content)
        self.assertEqual(target.stat().st_mode & 0o777, 0o600)
        self.assertEqual(keymap.read_text(), "local")
        bundle.rmdir()
        self.assertEqual(self.files(), set())
        self.install("zed")
        self.assertEqual(self.files(), {".config/zed/settings.json"})
        self.os_name = "windows"
        self.cm(init=True)
        self.assertEqual(self.files(), set())

    def test_editors(self):
        self.cm("--promptDefaults", init=True)
        apps = self.dest / "Applications"
        apps.mkdir()
        expected = set()
        source = "private_Library/private_Application Support/private_Code/User/settings.json"
        content = (ROOT / "home" / source).read_text()
        self.fixture(source, content)
        insiders = "private_Library/private_Application Support/private_Code - Insiders/User/settings.json.tmpl"
        self.fixture(insiders, (ROOT / "home" / insiders).read_text())
        for suffix, enable in [("", True), (" - Insiders", True), ("", False),
                               (" - Insiders", False)]:
            bundle = apps / f"Visual Studio Code{suffix}.app"
            settings = f"Library/Application Support/Code{suffix}/User/settings.json"
            if enable:
                bundle.mkdir()
                expected.add(settings)
            else:
                bundle.rmdir()
                expected.remove(settings)
            self.assertEqual(self.files(), expected)
        self.install("code")
        self.cm("apply")
        code = self.dest / "Library/Application Support/Code"
        self.assertEqual(code.stat().st_mode & 0o777, 0o700)
        self.assertEqual((code / "User/settings.json").read_text(), content)
        self.assertFalse((code.parent / "Code - Insiders").exists())
        (self.bin / "code").unlink()
        self.install("code-insiders")
        self.assertEqual(self.files(), {"Library/Application Support/Code - Insiders/User/settings.json"})
        self.cm("apply")
        preview = code.parent / "Code - Insiders"
        self.assertEqual(preview.stat().st_mode & 0o777, 0o700)
        rendered = (preview / "User/settings.json").read_text()
        for key in ("terminal.external.windowsExec", "terminal.integrated.shell.windows",
                    "terminal.integrated.defaultProfile.windows", "php.validate.executablePath",
                    "phpcbf.bat"):
            self.assertNotIn(key, rendered)
        self.assertIn('"phpcbf.onsave"', rendered)
        self.assertEqual((code / "User/settings.json").read_text(), content)
        self.os_name = "windows"
        self.cm(init=True)
        self.assertEqual(self.files(), set())

    @unittest.skipUnless(shutil.which("zsh"), "requires zsh")
    def test_zsh_without_optional_tools(self):
        self.cm("--promptDefaults", init=True)
        self.install("zsh")
        home = ROOT / "home"
        for path in [home / "dot_zshrc", *sorted((home / "dot_zsh.d").glob("*.zsh"))]:
            self.fixture(str(path.relative_to(home)), path.read_text())
        local = self.dest / ".zsh.d/local.zsh"
        local.parent.mkdir()
        local.write_text("export LOCAL_SETTING=preserved\n")
        self.cm("apply")
        self.assertNotIn(".zsh.d/local.zsh", self.files())
        result = subprocess.run(
            [shutil.which("zsh"), "-ifc", """
                source ~/.zshrc
                [[ $LOCAL_SETTING == preserved && $VISUAL == nvim ]] || exit 1
                [[ $aliases[zshrc] == 'chezmoi edit ~/.zshrc' ]] || exit 1
                (( $+functions[compdef] ))
            """], cwd=self.dest, text=True, capture_output=True, stdin=subprocess.DEVNULL,
            env={"HOME": str(self.dest), "PATH": "/usr/bin:/bin", "TERM_PROGRAM": "kiro",
                 "TERM": "xterm-256color"})
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(result.stderr, "")

    def test_sheldon_plugin(self):
        self.cm("--promptDefaults", init=True)
        self.install("zsh", "sheldon")
        self.fixture("dot_config/zsh-abbr/user-abbreviations")
        self.assertEqual(self.files(), set())
        name = "dot_config/sheldon/plugins.toml"
        self.fixture(name, "[plugins]\n")
        self.assertEqual(self.files(), {".config/sheldon/plugins.toml"})
        self.fixture(name, "[plugins.zsh-abbr]\n")
        self.assertIn(".config/zsh-abbr/user-abbreviations", self.files())


if __name__ == "__main__":
    unittest.main()
