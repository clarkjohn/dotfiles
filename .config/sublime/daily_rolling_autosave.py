import fnmatch
import hashlib
import os
import re
import time
import uuid

import sublime
import sublime_plugin

# === CONFIGURATION ===
AUTOSAVE_ROOT = os.path.expanduser("~/ws/sublime/autosave")
AUTOSAVE_INTERVAL = 60          # seconds between snapshots per view
MAX_VERSIONS_PER_FILE = 10      # keep only the latest N versions
MAX_FILE_SIZE_BYTES = 5 * 1024 * 1024  # skip buffers larger than 5 MB

# Skip snapshots for common secret/credential files.
SENSITIVE_PATTERNS = (
    ".env",
    ".env.*",
    "*.pem",
    "*.key",
    "*.p12",
    "*.pfx",
    "id_rsa*",
    "id_ed25519*",
    "*secret*",
    "*credential*",
)

# === INTERNAL STATE ===
last_saved_time = {}
last_saved_hash = {}
dirty_views = set()
scheduled_views = set()


def _is_valid_view(view):
    return view is not None and getattr(view, "is_valid", lambda: True)()


def _is_sensitive(filename):
    if not filename:
        return False
    lower = os.path.basename(filename).lower()
    return any(fnmatch.fnmatch(lower, pat) for pat in SENSITIVE_PATTERNS)


def _should_skip_view(view):
    if not _is_valid_view(view):
        return True

    size = view.size()
    if size == 0 or size > MAX_FILE_SIZE_BYTES:
        return True

    settings = view.settings()
    if settings and settings.get("is_widget"):
        return True

    if view.is_scratch() or view.is_read_only():
        return True

    if _is_sensitive(view.file_name()):
        return True

    return False


def _snapshot_prefix(view, filename):
    if filename:
        base = os.path.basename(filename)
        path_hash = hashlib.sha256(os.path.abspath(filename).encode("utf-8")).hexdigest()[:8]
        return f"{base}-{path_hash}"

    settings = view.settings()
    uid = settings.get("daily_rolling_autosave_id") if settings else None
    if not uid:
        uid = uuid.uuid4().hex[:8]
        if settings:
            settings.set("daily_rolling_autosave_id", uid)
    return f"untitled-{uid}"


class DailyRollingAutoSave(sublime_plugin.EventListener):
    def on_modified_async(self, view):
        if _should_skip_view(view):
            return

        view_id = view.id()
        dirty_views.add(view_id)

        now = time.time()
        elapsed = now - last_saved_time.get(view_id, 0)
        if elapsed >= AUTOSAVE_INTERVAL:
            self._snapshot(view)
            return

        # Schedule a trailing snapshot so edits made inside the throttle window
        # are still captured after the interval elapses.
        if view_id not in scheduled_views:
            scheduled_views.add(view_id)
            delay_ms = max(50, int((AUTOSAVE_INTERVAL - elapsed) * 1000) + 50)
            sublime.set_timeout_async(lambda: self._run_scheduled(view, view_id), delay_ms)

    def on_deactivated_async(self, view):
        if _is_valid_view(view) and view.id() in dirty_views:
            self._snapshot(view)

    def on_pre_close(self, view):
        if _is_valid_view(view) and view.id() in dirty_views:
            self._snapshot(view)

    def on_close(self, view):
        view_id = view.id()
        last_saved_time.pop(view_id, None)
        last_saved_hash.pop(view_id, None)
        dirty_views.discard(view_id)
        scheduled_views.discard(view_id)

    def _run_scheduled(self, view, view_id):
        scheduled_views.discard(view_id)
        if _is_valid_view(view) and view_id in dirty_views:
            self._snapshot(view)

    def _snapshot(self, view):
        if _should_skip_view(view):
            return

        view_id = view.id()
        dirty_views.discard(view_id)

        content = view.substr(sublime.Region(0, view.size()))
        if not content.strip():
            return

        content_hash = hashlib.sha256(content.encode("utf-8")).hexdigest()
        if last_saved_hash.get(view_id) == content_hash:
            return

        prefix = _snapshot_prefix(view, view.file_name())

        # Build today's autosave directory
        today = time.strftime("%Y-%m-%d")
        today_dir = os.path.join(AUTOSAVE_ROOT, today)
        os.makedirs(today_dir, exist_ok=True)

        # Generate timestamped filename
        timestamp = time.strftime("%H%M%S")
        suffix = 0
        try:
            while True:
                numbered_suffix = f"-{suffix}" if suffix else ""
                safe_name = f"{prefix}-{timestamp}{numbered_suffix}.txt"
                save_path = os.path.join(today_dir, safe_name)
                try:
                    with open(save_path, "x", encoding="utf-8") as f:
                        f.write(content)
                    break
                except FileExistsError:
                    suffix += 1
        except Exception as e:
            print("DailyRollingAutoSave Error:", e)
            return

        # Update tracking state
        last_saved_time[view_id] = time.time()
        last_saved_hash[view_id] = content_hash

        # Cleanup older versions globally
        self.cleanup_old_versions(prefix, today_dir)

    def cleanup_old_versions(self, prefix, today_dir):
        """
        Keeps only the latest N autosave versions per file across all days
        and prunes empty past date directories.
        """
        pattern = re.compile(r"^" + re.escape(prefix) + r"-\d{6}(?:-\d+)?\.txt$")
        try:
            matches = []
            for root, _, files in os.walk(AUTOSAVE_ROOT):
                for f in files:
                    if pattern.match(f):
                        matches.append(os.path.join(root, f))

            if len(matches) > MAX_VERSIONS_PER_FILE:
                matches.sort(key=lambda path: os.path.getmtime(path))
                for old_file in matches[:-MAX_VERSIONS_PER_FILE]:
                    os.remove(old_file)

            # Prune empty past daily folders
            for entry in os.listdir(AUTOSAVE_ROOT):
                full_dir = os.path.join(AUTOSAVE_ROOT, entry)
                if full_dir != today_dir and os.path.isdir(full_dir):
                    try:
                        os.rmdir(full_dir)
                    except OSError:
                        pass

        except Exception as e:
            print("DailyRollingAutoSave Cleanup Error:", e)
