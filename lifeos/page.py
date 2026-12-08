"""The LifeOS page for these dotfiles: CHEATSHEET.md and every tool in tools.nix, read from the files as committed."""

import json
import os
import re
import sys
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path

HERE = Path(__file__).parent
ENTRY = re.compile(r"^\s*\{\s*name = \"([^\"]+)\";(.*)\}\s*$", re.M)
FIELD = re.compile(r"(\w+) = (\"[^\"]*\"|true|false);")


def tools(text: str) -> list[dict]:
    out = []
    for name, rest in ENTRY.findall(text):
        fields = {k: json.loads(v) for k, v in FIELD.findall(rest)}
        out.append({"name": name, **fields, "via": via(fields)})
    return sorted(out, key=lambda t: t["name"])


def via(t: dict) -> dict:
    """Which installer owns the tool on each platform. Mirrors tool-selection.nix."""
    platform, fast = t["platform"], t["updatePolicy"] == "fast"
    native = next((label for key, label in NATIVE.items() if key in t), "no installer wired")
    mac = ubuntu = None
    if platform in ("all", "macos"):
        if (platform == "macos" or fast) and t.get("hasHomebrew", True):
            mac = "Homebrew cask" if t.get("isCask") else "Homebrew"
        else:
            mac = native if fast else "Nix"
    if platform in ("all", "ubuntu"):
        ubuntu = native if fast else "Nix"
    return {"macos": mac, "ubuntu": ubuntu}


NATIVE = {
    "nativeInstallUrl": "its own installer",
    "nativeInstallNpmPackage": "npm",
    "nativeInstallUvTool": "uv tool",
}


class Handler(BaseHTTPRequestHandler):
    def do_GET(self):
        if self.path == "/healthz":
            return self.send(b"ok", "text/plain")
        if self.path == "/api/tools":
            return self.send(json.dumps(tools((HERE.parent / "tools.nix").read_text())).encode(), "application/json")
        if self.path == "/api/cheatsheet":
            return self.send((HERE.parent / "CHEATSHEET.md").read_bytes(), "text/markdown; charset=utf-8")
        if self.path == "/":
            return self.send((HERE / "page.html").read_bytes(), "text/html; charset=utf-8")
        self.send_error(404)

    def send(self, body: bytes, kind: str):
        self.send_response(200)
        self.send_header("Content-Type", kind)
        self.send_header("Content-Length", str(len(body)))
        self.send_header("Cache-Control", "no-cache")
        self.end_headers()
        self.wfile.write(body)

    def log_message(self, *args):
        pass


if __name__ == "__main__":
    if sys.argv[1:] == ["test"]:
        text = (HERE.parent / "tools.nix").read_text()
        found = tools(text)
        # every entry in the file is read: a new field shape must not silently drop a tool
        assert len(found) == len(re.findall(r"^\s*\{ name = ", text, re.M)) > 0, len(found)
        assert all(t.get("scope") and t.get("platform") and t.get("updatePolicy") for t in found)
        by = {t["name"]: t for t in found}
        assert by["claude-code"]["via"] == {"macos": "Homebrew cask", "ubuntu": "its own installer"}, by["claude-code"]
        assert by["no-mistakes"]["via"]["macos"] == "its own installer"
        sys.exit(print("ok", len(found)))
    ThreadingHTTPServer(("0.0.0.0", int(os.environ["PORT"])), Handler).serve_forever()
