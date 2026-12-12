"""Shared Figma REST helper: URL parsing, token loading, HTTP, downloads.

Imported by figma-get / figma-render / figma-assets / figma-styles — not
executed directly. Parsing, auth and rate-limit handling live here so a fix
lands once for all four wrappers.
"""

import json
import os
import re
import sys
import time
import urllib.error
import urllib.parse
import urllib.request
from pathlib import Path

API_BASE = "https://api.figma.com"
USER_AGENT = "dotfiles-figma-skill/1.0"
REQUEST_TIMEOUT = 60
MAX_RETRIES = 3
# Figma sends Retry-After in seconds; cap the auto-wait so one call can't hang
# past a caller's timeout budget. Beyond the cap, surface it and let the caller decide.
MAX_RATE_LIMIT_WAIT = 60

SETUP_HINT = (
    "Create a personal access token at figma.com -> Settings -> Security "
    "(scope: File content, read-only) and export it as FIGMA_TOKEN in ~/.zshrc.local."
)

_URL_RE = re.compile(r"figma\.com/(?:design|file|proto|board)/([A-Za-z0-9]+)")
_KEY_RE = re.compile(r"^[A-Za-z0-9]{15,40}$")
_TOKEN_RE = re.compile(r"figd_[A-Za-z0-9_-]+")


def eprint(*args, **kwargs):
    print(*args, file=sys.stderr, **kwargs)


def redact(text):
    return _TOKEN_RE.sub("figd_***_REDACTED", text) if text else text


def usage_error(usage):
    eprint(f"Usage: {usage}")
    sys.exit(2)


def parse_url(url):
    """Figma URL (or bare file key) -> (file_key, node_id or None).

    node-id `1-2` and `1%3A2` both become the API form `1:2`.
    """
    m = _URL_RE.search(url)
    if m:
        key = m.group(1)
    elif _KEY_RE.match(url):
        return url, None
    else:
        eprint(f"Not a recognised Figma URL or file key: {url}")
        sys.exit(2)
    query = urllib.parse.parse_qs(urllib.parse.urlparse(url).query)
    node = (query.get("node-id") or [None])[0]
    if node:
        node = urllib.parse.unquote(node).replace("-", ":")
    return key, node


def load_token():
    token = os.environ.get("FIGMA_TOKEN")
    if not token:
        eprint(f"FIGMA_TOKEN is not set. {SETUP_HINT}")
        sys.exit(2)
    return token


class FigmaAPIError(Exception):
    def __init__(self, status, message):
        super().__init__(message)
        self.status = status
        self.message = message


def _friendly(status, reason):
    if status == 403:
        return f"403: token rejected or lacks access to this file. {SETUP_HINT}"
    if status == 404:
        return "404: file key or node id not found (check the URL and that the token's account can open the file)."
    return f"{status}: {reason}"


def api_get(path, params=None, soft=False):
    """GET against the Figma API; returns parsed JSON.

    429 waits for Retry-After (capped). Other HTTP errors exit 1 with a friendly
    message, or raise FigmaAPIError when soft=True so the caller can treat a
    specific status (e.g. 403 on Enterprise-only variables) as non-fatal.
    """
    token = load_token()
    url = API_BASE + path
    if params:
        url += "?" + urllib.parse.urlencode(params, safe=",:")
    headers = {"X-Figma-Token": token, "Accept": "application/json", "User-Agent": USER_AGENT}
    attempt = 0
    while True:
        req = urllib.request.Request(url, headers=headers)
        try:
            with urllib.request.urlopen(req, timeout=REQUEST_TIMEOUT) as resp:
                return json.loads(resp.read() or b"{}")
        except urllib.error.HTTPError as e:
            if e.code == 429:
                try:
                    wait = float(e.headers.get("Retry-After", 2 ** attempt))
                except ValueError:
                    wait = 2 ** attempt
                if wait > MAX_RATE_LIMIT_WAIT:
                    eprint(f"Rate limited (429) — retry after {wait:.0f}s (cap {MAX_RATE_LIMIT_WAIT}s).")
                    sys.exit(1)
                if attempt < MAX_RETRIES:
                    eprint(f"Rate limited (429) — waiting {wait:.0f}s ({attempt + 1}/{MAX_RETRIES}) …")
                    time.sleep(max(wait, 1))
                    attempt += 1
                    continue
                eprint("Still rate limited after retries — retry later.")
                sys.exit(1)
            msg = redact(_friendly(e.code, e.reason))
            if soft:
                raise FigmaAPIError(e.code, msg)
            eprint(msg)
            sys.exit(1)
        except urllib.error.URLError as e:
            eprint(f"Network error: {redact(str(e.reason))}")
            sys.exit(1)


def download(url, dest):
    """Download a (pre-signed, unauthenticated) URL to dest; returns the Path."""
    dest = Path(dest)
    dest.parent.mkdir(parents=True, exist_ok=True)
    req = urllib.request.Request(url, headers={"User-Agent": USER_AGENT})
    try:
        with urllib.request.urlopen(req, timeout=REQUEST_TIMEOUT) as resp:
            dest.write_bytes(resp.read())
    except (urllib.error.URLError, OSError) as e:
        eprint(f"Download failed for {dest.name}: {redact(str(e))}")
        sys.exit(1)
    return dest


def tmpdir(key, node):
    """Stable scratch dir /tmp/figma-<key>-<node>/ (node ':' -> '_')."""
    d = Path("/tmp") / f"figma-{key}-{(node or 'file').replace(':', '_')}"
    d.mkdir(parents=True, exist_ok=True)
    return d


def safe_name(name):
    s = re.sub(r"[^A-Za-z0-9._-]+", "-", name).strip("-.")
    return s[:80] or "unnamed"


def parse_flags(argv, spec, usage):
    """Tiny argv parser. spec maps flag -> type (str/int/float/bool).

    Returns (positionals, opts). Unknown flag or missing value -> usage, exit 2.
    """
    pos, opts, i = [], {}, 0
    while i < len(argv):
        a = argv[i]
        if a in spec:
            if spec[a] is bool:
                opts[a] = True
                i += 1
                continue
            if i + 1 >= len(argv):
                usage_error(usage)
            try:
                opts[a] = spec[a](argv[i + 1])
            except ValueError:
                usage_error(usage)
            i += 2
        elif a.startswith("--"):
            usage_error(usage)
        else:
            pos.append(a)
            i += 1
    return pos, opts


# --- Asset detection (shared by figma-get's Assets section and figma-assets) ---

VECTOR_TYPES = {"VECTOR", "BOOLEAN_OPERATION", "STAR", "LINE", "REGULAR_POLYGON"}
CONTAINER_TYPES = {"FRAME", "GROUP", "COMPONENT", "INSTANCE"}
ICON_MAX_PX = 96  # container at most this size holding only vectors reads as an icon


def has_image_fill(node):
    return any(f.get("type") == "IMAGE" and f.get("visible", True) for f in node.get("fills") or [])


def _only_vectors(node):
    kids = node.get("children") or []
    if not kids:
        return node.get("type") in VECTOR_TYPES
    return all(_only_vectors(k) for k in kids)


def asset_kind(node):
    """'image' | 'vector' | None for a single node (no recursion into children
    except the icon-container test)."""
    if node.get("visible") is False:
        return None
    if has_image_fill(node):
        return "image"
    if node.get("type") in VECTOR_TYPES:
        return "vector"
    if node.get("exportSettings"):
        return "vector"
    if node.get("type") in CONTAINER_TYPES and node.get("children"):
        box = node.get("absoluteBoundingBox") or {}
        if (box.get("width", 1e9) <= ICON_MAX_PX and box.get("height", 1e9) <= ICON_MAX_PX
                and _only_vectors(node)):
            return "vector"
    return None


def collect_assets(root):
    """Walk the tree; return [(node, kind)]. Doesn't descend into a found asset."""
    out = []

    def walk(n):
        kind = asset_kind(n)
        if kind and n is not root:
            out.append((n, kind))
            return
        for c in n.get("children") or []:
            walk(c)

    walk(root)
    return out


def size_str(node):
    b = node.get("absoluteBoundingBox") or {}
    if "width" not in b:
        return "?"
    return f"{b['width']:g}x{b['height']:g}"
