"""Snapshot and restore the dotfiles migration targets. Python 3.10+."""
import argparse
import hashlib
import json
import os
import platform
import shutil
import stat
import subprocess
import sys
from datetime import datetime, timezone
from pathlib import Path, PureWindowsPath

SUPPORT = "Library/Application Support/"
# Home-relative path -> allowed legacy link destination relative to the repository.
MAC = {
    name: {f".config/{name}": f"mac/{name}"}
    for name in ("bottom", "leaf", "nvim", "lazy-vim", "wezterm", "yazi", "zsh-abbr", "tmux")
}
MAC.update({
    "starship": {".config/starship.toml": "mac/starship/starship.toml"},
    "zsh": {".zshrc": "mac/zsh/.zshrc", ".zsh.d": "mac/zsh/.zsh.d"},
    "herdr": {".config/herdr/config.toml": "mac/herdr/config.toml"},
    "sheldon": {".config/sheldon": "mac/sheldon"},
    "zed": {".config/zed/settings.json": "mac/zed/settings.json"},
    "bash": {".bashrc": "mac/bash/.bashrc"},
    "vim": {".vimrc": "mac/vim/.vimrc"},
    "ghostty": {SUPPORT + "com.mitchellh.ghostty/config.ghostty": "mac/ghostty/config"},
    "vscode": {SUPPORT + "Code/User/settings.json": "mac/vscode/settings/settings.json"},
    "vscode-insiders": {SUPPORT + "Code - Insiders/User/settings.json":
                        "mac/vscode-insiders/settings/settings.json"},
})
WINDOWS = {
    "starship": "windows/starship/starship.toml",
    "wezterm": "windows/wezterm",
    "powershell": "windows/powerShell/Microsoft.PowerShell_profile.ps1",
    # The broken links inside the checkout are not legacy configuration targets.
    "nvim": None,
    "yazi": None,
}


def require(condition, message):
    if not condition:
        raise ValueError(str(message))


def exists(path):
    try:
        path.lstat()
        return True
    except FileNotFoundError:
        return False


def plain(path):
    info = path.lstat()
    require(not stat.S_ISLNK(info.st_mode) and
            not getattr(info, "st_file_attributes", 0) & stat.FILE_ATTRIBUTE_REPARSE_POINT,
            f"Unexpected link or reparse point: {path}")
    return info


def child(root, name):
    rel = Path(name)
    require(rel.parts and not rel.anchor and ".." not in rel.parts and ":" not in name,
            f"Unsafe relative path: {name}")
    path = root / rel
    for parent in reversed(path.parents):
        if parent == root or root in parent.parents:
            if exists(parent):
                require(stat.S_ISDIR(plain(parent).st_mode), parent)
    return path


def inventory(path):
    """Never follow links inside a directory or a saved payload."""
    records = {}

    def visit(item):
        info = plain(item)
        record = {"mode": stat.S_IMODE(info.st_mode)}
        records[item.relative_to(path).as_posix()] = record
        if stat.S_ISDIR(info.st_mode):
            record["type"] = "directory"
            for entry in item.iterdir():
                visit(entry)
        else:
            require(stat.S_ISREG(info.st_mode), f"Unsupported file: {item}")
            digest = hashlib.sha256()
            with item.open("rb") as stream:
                for block in iter(lambda: stream.read(1024 * 1024), b""):
                    digest.update(block)
            record.update(type="file", sha256=digest.hexdigest())

    visit(path)
    return records


def copy(source, target):
    require(not exists(target), f"Already exists: {target}")
    target.parent.mkdir(parents=True, exist_ok=True)
    if source.is_dir():
        shutil.copytree(source, target, symlinks=True)
    else:
        shutil.copy2(source, target, follow_symlinks=False)


def unique_keys(pairs):
    result = {}
    for key, value in pairs:
        require(key not in result, f"Duplicate JSON key: {key}")
        result[key] = value
    return result


def read_json(path):
    require(stat.S_ISREG(plain(path).st_mode), path)
    return json.loads(path.read_text(encoding="utf-8-sig"), object_pairs_hook=unique_keys)


def windows_link_path(raw):
    # os.readlink may return the Windows substitution path. Keep the raw link
    # for restoration, and strip only the extended prefix of local drive paths.
    if raw.startswith("\\\\?\\"):
        raw = raw[4:]
        path = PureWindowsPath(raw)
        require(path.is_absolute() and len(path.drive) == 2 and ".." not in path.parts,
                "Unsupported extended link path")
    return raw


def private_folder(path):
    path.mkdir(mode=0o700)
    if os.name == "nt":
        sid = subprocess.check_output(
            ["powershell.exe", "-NoProfile", "-Command",
             "[Security.Principal.WindowsIdentity]::GetCurrent().User.Value"], text=True).strip()
        subprocess.run(["icacls.exe", str(path), "/inheritance:r", "/grant:r",
                        f"*{sid}:(OI)(CI)F"], check=True, stdout=subprocess.DEVNULL)


def stamp():
    return datetime.now(timezone.utc).strftime("%Y%m%dT%H%M%S%fZ")


class Migration:
    def __init__(self, home, repo, targets, *, windows=os.name == "nt"):
        self.home, self.repo, self.targets = home, repo, targets
        self.windows = windows
        self.root = child(home, ".dotfiles-backups/chezmoi-migration")
        self.identity = dict(version=1, host=platform.node(), os=sys.platform,
                             home=str(home), repo=str(repo))
        paths = []
        for group in targets.values():
            for name in group:
                path = child(home, name)
                for other in [self.root, repo, *paths]:
                    require(path != other and other not in path.parents and path not in other.parents,
                            f"Overlapping targets: {path}, {other}")
                paths.append(path)

    def select(self, app):
        require(app == "all" or app in self.targets, f"Missing target definition: {app}")
        groups = self.targets.values() if app == "all" else [self.targets[app]]
        return {key: value for group in groups for key, value in group.items()}

    def link_target(self, path, raw, legacy):
        require(legacy, f"No approved legacy link for {path}")
        expected = child(self.repo, legacy)
        if self.windows:
            raw = windows_link_path(raw)
        require(Path(os.path.abspath(path.parent / raw)) == expected,
                f"Unexpected link destination: {path}")
        return expected

    def backup(self, app):
        selected = self.select(app)
        commit = subprocess.check_output(
            ["git", "-C", str(self.repo), "rev-parse", "HEAD"], text=True).strip()
        self.root.mkdir(parents=True, exist_ok=True, mode=0o700)
        plain(self.root)
        folder = self.root / f"{stamp()}-{app}"
        private_folder(folder)
        if self.windows:
            mapping = {key: next(iter(group)) for key, group in self.targets.items()
                       if app == "all" or key == app}
            (folder / "targets.json").write_text(
                json.dumps(mapping, indent=2, ensure_ascii=False), encoding="utf-8")
        (folder / "logs").mkdir()
        entries = {}
        data = dict(self.identity, createdAt=datetime.now(timezone.utc).isoformat(),
                    gitCommit=commit, app=app, entries=entries, complete=False)
        pending = folder / "incomplete.json"
        pending.write_text(json.dumps(data), encoding="utf-8")
        for name, legacy in selected.items():
            path = child(self.home, name)
            entry = entries[name] = {"type": "absent"}
            if not exists(path):
                continue
            source = path
            if path.is_symlink():
                entry.update(type="symlink", link=os.readlink(path))
                source = self.link_target(path, entry["link"], legacy)
            if self.windows:
                is_file = legacy in (WINDOWS["starship"], WINDOWS["powershell"])
                mode = plain(source).st_mode
                require(stat.S_ISREG(mode) if is_file else stat.S_ISDIR(mode),
                        f"Unexpected Windows target type: {path}")
            records = inventory(source)
            if source == path:
                entry["type"] = records["."]["type"]
            prefix = "home" if source == path else "link-targets"
            entry.update(backup=f"{prefix}/{name}", records=records)
            dest = folder / entry["backup"]
            copy(source, dest)
            require(inventory(dest) == records, f"Copy mismatch: {name}")
        self.check(folder, entries, selected, live=True)
        data["complete"] = True
        pending.write_text(json.dumps(data, indent=2, ensure_ascii=False), encoding="utf-8")
        (folder / "logs/backup.log").write_text(f"{stamp()} verified {app}\n")
        pending.rename(folder / "manifest.json")
        print(folder.name)
        return folder

    def check(self, folder, entries, selected, live=False):
        for name, legacy in selected.items():
            entry = entries[name]
            path = child(self.home, name)
            kind = entry["type"]
            if kind == "absent":
                require(not live or not exists(path), f"Expected absent: {path}")
                continue
            prefix = "link-targets" if kind == "symlink" else "home"
            require(entry["backup"] == f"{prefix}/{name}", name)
            saved = child(folder, entry["backup"])
            records = inventory(saved)
            require(records == entry["records"], f"Damaged backup: {name}")
            if kind == "symlink":
                target = self.link_target(path, entry["link"], legacy)
                if live:
                    require(path.is_symlink() and os.readlink(path) == entry["link"], path)
                path = target
            else:
                require(kind == records["."]["type"], name)
            if live:
                require(inventory(path) == records, f"Live mismatch: {path}")

    def load(self, generation, app, live):
        require(Path(generation).name == generation and generation not in ("", ".", ".."),
                "Invalid generation")
        folder = child(self.root, generation)
        plain(folder)
        data = read_json(folder / "manifest.json")
        require(data["complete"] is True and all(data[k] == v for k, v in self.identity.items()),
                "Incomplete or foreign backup")
        entries = data["entries"]
        require(set(entries) == set(self.select(data["app"])), "Target list changed")
        selected = self.select(app)
        require(selected.keys() <= entries.keys(), "Requested app missing from generation")
        self.check(folder, entries, selected, live)
        return folder, entries, selected

    def verify_applied(self, generation, app):
        """Compare managed targets with chezmoi and local-only files with the snapshot."""
        folder, entries, selected = self.load(generation, app, False)
        commit = read_json(folder / "manifest.json")["gitCommit"]
        require(len(commit) in (40, 64) and all(c in "0123456789abcdef" for c in commit),
                "Invalid backup revision")
        tracked = subprocess.check_output(
            ["git", "-C", str(self.repo), "ls-tree", "-rz", "--name-only", commit]
        ).decode().split("\0")
        paths = []
        for name, legacy in selected.items():
            path = child(self.home, name)
            paths.append(str(path))
            if entries[name]["type"] == "absent":
                continue
            records = entries[name]["records"]
            for rel, record in records.items():
                if rel == "." or record["type"] != "file" or (legacy and f"{legacy}/{rel}" in tracked):
                    continue
                local = child(path, rel)
                require(inventory(local)["."] == record, f"Local file changed: {local}")
        subprocess.run(["chezmoi", "verify", *paths], check=True)

    def restore(self, generation, app, dry_run, created):
        folder, entries, selected = self.load(generation, app, False)
        confirmed = set(created)
        actions = []
        conflicts = []
        staging = folder / ("restore-" + stamp())
        for name, legacy in selected.items():
            path = child(self.home, name)
            entry = entries[name]
            kind = entry["type"]
            source = None
            target = None
            if kind == "absent":
                if not exists(path):
                    continue
                if name not in confirmed:
                    conflicts.append(f"Originally absent. Confirm migration ownership: {name}")
                    continue
                confirmed.remove(name)
            else:
                source = child(folder, entry["backup"])
                if kind == "symlink":
                    target = self.link_target(path, entry["link"], legacy)
                    if exists(target) and inventory(target) != entry["records"]:
                        conflicts.append(f"Legacy target changed: {target}")
                        continue
                    if exists(target):
                        target = None
            if path.is_symlink():
                if kind != "symlink" or os.readlink(path) != entry["link"]:
                    conflicts.append(f"Unexpected current link: {path}")
                    continue
                if target is None:
                    continue
                # Only the link's backing data is missing.
                actions.append((name, path, source, target, True))
                continue
            if exists(path):
                current = inventory(path)
                if kind in ("directory", "file") and current == entry["records"]:
                    continue
                if kind == "absent" and current["."]["type"] == "directory":
                    # Never retire an entire previously absent tree on a guessed basis.
                    if set(current) - {".", "tmux.conf"} or name != ".config/tmux":
                        conflicts.append(f"Review new directory manually: {path}")
                        continue
                if kind != "absent":
                    extra = current.keys() - entry["records"].keys()
                    for rel in sorted(extra):
                        added = f"{name}/{rel}"
                        if current[rel]["type"] == "file" and added in confirmed:
                            confirmed.remove(added)
                            extra.remove(rel)
                    if extra:
                        conflicts.append(f"Review {len(extra)} additional entries in {path}")
                        continue
            actions.append((name, path, source, target, False))

        if confirmed:
            conflicts.append(f"Unmatched created paths: {sorted(confirmed)}")
        for name, path, source, target, link_only in actions:
            if target:
                print("Recover legacy target:", target)
            if not link_only:
                if exists(path):
                    print("Move aside:", path, "->", staging / name)
                print("Restore:", path, entries[name]["type"])
        require(not conflicts, "\n".join(conflicts))
        if dry_run or not actions:
            print("Dry run" if dry_run else "Already restored")
            return
        log = child(folder, "logs/restore.log")
        if exists(log):
            require(stat.S_ISREG(plain(log).st_mode), log)
        private_folder(staging)
        print("Recovery directory:", staging)
        for name, path, source, target, link_only in actions:
            entry = entries[name]
            if target:
                copy(source, target)
                require(inventory(target) == entry["records"], target)
            if not link_only:
                if exists(path):
                    dest = staging / name
                    dest.parent.mkdir(parents=True, exist_ok=True)
                    path.rename(dest)
                if entry["type"] == "symlink":
                    path.parent.mkdir(parents=True, exist_ok=True)
                    path.symlink_to(entry["link"], target_is_directory=source.is_dir())
                elif source:
                    copy(source, path)
            self.check(folder, entries, {name: selected[name]}, live=True)
            with log.open("a", encoding="utf-8") as output:
                output.write(f"{staging.name} verified {name}\n")


def windows_targets(filename):
    require(filename, "Pass --targets with verified home-relative Windows paths")
    mapping = read_json(Path(filename))
    require(isinstance(mapping, dict) and mapping, "Expected a non-empty Windows target map")
    require(mapping.keys() <= WINDOWS.keys(), "Allowed targets: " + ", ".join(WINDOWS))
    result = {}
    for app, value in mapping.items():
        require(isinstance(value, str), f"Expected a path for {app}")
        rel = PureWindowsPath(value)
        require(rel.parts and not rel.anchor and ".." not in rel.parts and
                not any(c in value for c in ':*?"<>|\0') and
                not any(part.endswith((" ", ".")) for part in rel.parts),
                f"Unsafe home-relative path: {app}")
        legacy = WINDOWS[app]
        expected = PureWindowsPath(legacy).name if legacy else app
        require(rel.name.lower() == expected.lower() or
                (app == "yazi" and rel.parent.name.lower() == "yazi" and rel.name.lower() == "config"),
                f"Check configuration path: {app}")
        result[app] = {rel.as_posix(): legacy}
    return result


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    actions = parser.add_subparsers(dest="action", required=True)
    for action in ("backup", "restore", "verify"):
        sub = actions.add_parser(action)
        sub.add_argument("--app", required=action != "backup", default="all",
                         choices=["all", *(WINDOWS if os.name == "nt" else MAC)])
        sub.add_argument("--repo", type=Path, default=Path(__file__).resolve().parents[2],
                         help="Original repository if running from a recovery copy")
        sub.add_argument("--targets", help="Windows target map")
        if action != "backup":
            sub.add_argument("--generation", required=True)
        if action == "restore":
            sub.add_argument("--dry-run", action="store_true")
            sub.add_argument("--created", action="append", default=[],
                             help="Explicitly confirm a migration-created relative path")
        if action == "verify":
            mode = sub.add_mutually_exclusive_group()
            mode.add_argument("--live", action="store_true", help="Also compare original paths")
            mode.add_argument("--applied", action="store_true",
                              help="Check one migrated app and its local-only files")
    args = parser.parse_args()
    targets = windows_targets(args.targets) if os.name == "nt" else MAC
    repo = args.repo.resolve(strict=True)
    job = Migration(Path.home().resolve(), repo, targets)
    if args.action == "backup":
        # Keep backup data private without altering chezmoi verify's expected modes.
        os.umask(0o077)
        job.backup(args.app)
    elif args.action == "verify":
        if args.applied:
            require(args.app != "all", "Specify a migrated app")
            job.verify_applied(args.generation, args.app)
        else:
            job.load(args.generation, args.app, args.live)
        print("Verified:", args.generation, args.app)
    else:
        job.restore(args.generation, args.app, args.dry_run, args.created)


if __name__ == "__main__":
    try:
        main()
    except (OSError, ValueError, KeyError, TypeError, subprocess.CalledProcessError) as exc:
        sys.exit(f"Migration stopped: {exc}")
