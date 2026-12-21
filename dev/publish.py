"""Packages the mod and puts it on the Factorio mod portal.

    python dev/publish.py              # build dist/<name>_<version>.zip and show what would be sent
    python dev/publish.py --publish    # then publish it (first release) or upload a new release
    python dev/publish.py --details    # only update the portal page: no zip, no new release

Uploading needs an API key from https://factorio.com/profile in the FACTORIO_API_KEY environment
variable, with the usages "ModPortal: Publish Mods" (first release), "ModPortal: Upload Mods"
(later releases) and "ModPortal: Edit Mods" (description, tags). The key is only sent in the
Authorization header and is never printed.

Everything comes from the last commit (HEAD), never from the working tree: commit the version
bump and changelog first. Other work in progress in the checkout stays out of the release, and the
script lists any uncommitted changes under solarpunk/ that it leaves out.

The portal description is README.md down to its "---" line (the portal shows the title itself),
which is why the README's image links are absolute.

Textures are compressed into the zip only; the repo keeps the sprites as factorio-art made them.
Each PNG ships as the smallest of: the original; re-saved at full compression with invisible
pixels cleared (needs Pillow); or pngquant's 256-colour palette at quality 90 or better (needs
pngquant, and is skipped for any image it can't keep at that quality). Vanilla ships palette
PNGs too. The upload uses curl when it is installed, since the portal can be slow to read it.
"""
import argparse
import io
import json
import os
import re
import shutil
import subprocess
import sys
import tempfile
import urllib.error
import urllib.request
import uuid
import zipfile
from pathlib import Path

REPO = Path(__file__).resolve().parents[1]
MOD = REPO / "solarpunk"
DIST = REPO / "dist"
PORTAL = "https://mods.factorio.com"
SOURCE_URL = "https://github.com/filipemeneses/factorio-solarpunk"
CATEGORY = "content"
LICENSE = "default_gnugplv3"
TAGS = ["environment", "power", "transportation"]


def git(*args, text=True):
    return subprocess.run(["git", *args], cwd=REPO, capture_output=True, text=text, check=True).stdout


def committed(path):
    """A file's bytes as committed in HEAD."""
    return git("show", f"HEAD:{path}", text=False)


def lossless_png(data):
    """The PNG re-saved at full compression with fully transparent pixels made black, or None."""
    try:
        from PIL import Image
    except ImportError:
        return None
    im = Image.open(io.BytesIO(data))
    mode = im.mode
    if mode in ("RGBA", "LA"):
        rgba = im.convert("RGBA")
        visible = rgba.getchannel("A").point(lambda a: 255 if a else 0)
        im = Image.composite(rgba, Image.new("RGBA", rgba.size, (0, 0, 0, 0)), visible).convert(mode)
    out = io.BytesIO()
    im.save(out, "PNG", optimize=True, compress_level=9)
    return out.getvalue()


def palette_png(data):
    """pngquant's 256-colour version at quality 90 or better, or None."""
    pngquant = shutil.which("pngquant")
    if not pngquant:
        return None
    with tempfile.TemporaryDirectory() as tmp:
        path = Path(tmp) / "in.png"
        path.write_bytes(data)
        out = Path(tmp) / "out.png"
        result = subprocess.run([pngquant, "--quality=90-100", "--speed=1", "--strip", "--force",
                                 "--output", str(out), str(path)], capture_output=True)
        return out.read_bytes() if result.returncode == 0 and out.exists() else None


def smallest_png(data):
    candidates = [data, lossless_png(data), palette_png(data)]
    return min((c for c in candidates if c), key=len)


def build_zip(info):
    top = f"{info['name']}_{info['version']}"
    DIST.mkdir(exist_ok=True)
    out = DIST / f"{top}.zip"
    files = sorted(filter(None, git("ls-tree", "-r", "--name-only", "HEAD", "--", MOD.name).split("\n")))
    before = after = 0
    with zipfile.ZipFile(out, "w", zipfile.ZIP_DEFLATED) as z:
        for path in files:
            name = f"{top}/{path[len(MOD.name) + 1:]}"
            data = committed(path)
            if path.lower().endswith(".png"):
                before += len(data)
                data = smallest_png(data)
                after += len(data)
            z.writestr(name, data)
    print(f"textures:    {before / 1e6:.1f} MB in the repo, {after / 1e6:.1f} MB in the zip")
    return out, len(files)


def portal_description():
    text = committed("README.md").decode("utf-8").replace("\r\n", "\n").split("\n---\n", 1)[0]
    text = re.sub(r"^# .*\n", "", text, count=1, flags=re.M)  # the portal shows its own title
    return re.sub(r"\n{3,}", "\n\n", text).strip() + "\n"


def multipart(fields, file=None):
    boundary = uuid.uuid4().hex
    parts = []
    for name, value in fields:
        parts.append(f'--{boundary}\r\nContent-Disposition: form-data; name="{name}"\r\n\r\n'.encode()
                     + str(value).encode() + b"\r\n")
    if file:
        parts.append(f'--{boundary}\r\nContent-Disposition: form-data; name="file"; filename="{file.name}"\r\n'
                     f"Content-Type: application/zip\r\n\r\n".encode() + file.read_bytes() + b"\r\n")
    parts.append(f"--{boundary}--\r\n".encode())
    return b"".join(parts), f"multipart/form-data; boundary={boundary}"


def request(url, fields=None, file=None, key=None, timeout=300):
    headers = {"User-Agent": "solarpunk-publish-script"}
    data = None
    if fields is not None or file is not None:
        data, headers["Content-Type"] = multipart(fields or [], file)
    if key:
        headers["Authorization"] = f"Bearer {key}"
    req = urllib.request.Request(url, data=data, headers=headers, method="POST" if data else "GET")
    try:
        with urllib.request.urlopen(req, timeout=timeout) as response:
            return response.status, json.loads(response.read() or b"{}")
    except urllib.error.HTTPError as error:
        body = error.read()
        try:
            return error.code, json.loads(body)
        except ValueError:
            return error.code, {"error": "HTTP", "message": body[:300].decode(errors="replace")}


def upload(url, fields, archive):
    """Sends the zip to the portal's one-time upload URL (no key needed there). curl if possible."""
    curl = shutil.which("curl")
    if not curl:
        return request(url, fields, archive, timeout=1800)
    with tempfile.TemporaryDirectory() as tmp:
        args = [curl, "-sS", "--max-time", "1800", "-A", "solarpunk-publish-script", "-w", "\n%{http_code}"]
        for name, value in fields:
            if name == "description":  # long markdown: read from a file
                text = Path(tmp) / "description.md"
                text.write_text(value, encoding="utf-8")
                args += ["-F", f"description=<{text}"]
            else:
                args += ["--form-string", f"{name}={value}"]
        args += ["-F", f"file=@{archive};type=application/zip", url]
        result = subprocess.run(args, capture_output=True, text=True)
    body, _, code = result.stdout.rpartition("\n")
    try:
        return int(code or 0), json.loads(body or "{}")
    except ValueError:
        return int(code or 0) if code.isdigit() else 0, {"error": "curl", "message": (result.stderr or body)[:300]}


def api_key():
    key = os.environ.get("FACTORIO_API_KEY")
    if not key:
        sys.exit("Set FACTORIO_API_KEY to an API key from https://factorio.com/profile first.")
    return key


def update_details(info, key):
    details = [("mod", info["name"]), ("title", info["title"]), ("summary", info["description"]),
               ("description", portal_description()), ("source_url", SOURCE_URL)] + [("tags", t) for t in TAGS]
    status, reply = request(f"{PORTAL}/api/v2/mods/edit_details", details, key=key)
    if reply.get("success"):
        print("details updated: title, summary, description, tags, source")
        return True
    print(f"details not updated ({status}): {reply}. The key may lack 'ModPortal: Edit Mods'.")
    return False


def main():
    parser = argparse.ArgumentParser(description=__doc__.split("\n\n")[0])
    parser.add_argument("--publish", action="store_true", help="upload to the mod portal")
    parser.add_argument("--details", action="store_true", help="only update the portal page")
    args = parser.parse_args()

    info = json.loads(committed(f"{MOD.name}/info.json"))
    name, version = info["name"], info["version"]
    if args.details:
        if not update_details(info, api_key()):
            sys.exit(1)
        return
    left_out = git("status", "--porcelain", "--untracked-files=all", "--", MOD.name).splitlines()
    if left_out:
        print(f"Left out of the zip, not committed ({len(left_out)}):")
        for line in left_out:
            print("   ", line)
    archive, count = build_zip(info)
    description = portal_description()
    status, existing = request(f"{PORTAL}/api/mods/{name}")
    is_new = status == 404
    releases = [r["version"] for r in existing.get("releases", [])] if not is_new else []

    print(f"zip:         {archive.relative_to(REPO)} ({count} files, {archive.stat().st_size / 1e6:.1f} MB)")
    print(f"mod:         {name} {version} by {info['author']} ({'new on the portal' if is_new else 'already on the portal'})")
    print(f"title:       {info['title']}")
    print(f"summary:     {info['description']}")
    print(f"description: {len(description)} characters from README.md")
    print(f"category:    {CATEGORY}, license {LICENSE}, tags {', '.join(TAGS)}")
    print(f"source:      {SOURCE_URL}")
    if version in releases:
        sys.exit(f"{version} is already on the portal: raise the version in info.json and changelog.txt first.")
    if not args.publish:
        print("Dry run: nothing uploaded. Add --publish to upload.")
        return

    key = api_key()

    if is_new:
        status, reply = request(f"{PORTAL}/api/v2/mods/init_publish", [("mod", name)], key=key)
        if "upload_url" not in reply:
            sys.exit(f"init_publish failed ({status}): {reply}")
        fields = [("description", description), ("category", CATEGORY), ("license", LICENSE), ("source_url", SOURCE_URL)]
        status, reply = upload(reply["upload_url"], fields, archive)
    else:
        status, reply = request(f"{PORTAL}/api/v2/mods/releases/init_upload", [("mod", name)], key=key)
        if "upload_url" not in reply:
            sys.exit(f"init_upload failed ({status}): {reply}")
        status, reply = upload(reply["upload_url"], [], archive)
    if not reply.get("success"):
        sys.exit(f"upload failed ({status}): {reply}")
    print(f"uploaded: {PORTAL}/mod/{name}")

    update_details(info, key)


if __name__ == "__main__":
    main()
