"""Packages the mod and puts it on the Factorio mod portal.

    python dev/publish.py              # build dist/<name>_<version>.zip and show what would be sent
    python dev/publish.py --publish    # then publish it (first release) or upload a new release

Uploading needs an API key from https://factorio.com/profile in the FACTORIO_API_KEY environment
variable, with the usages "ModPortal: Publish Mods" (first release), "ModPortal: Upload Mods"
(later releases) and "ModPortal: Edit Mods" (description, tags). The key is only sent in the
Authorization header and is never printed.

The portal description is README.md from after its title down to the "---" line, which is why the
README's image links are absolute.
"""
import argparse
import json
import os
import sys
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


def build_zip(info):
    top = f"{info['name']}_{info['version']}"
    DIST.mkdir(exist_ok=True)
    out = DIST / f"{top}.zip"
    files = sorted(p for p in MOD.rglob("*") if p.is_file())
    with zipfile.ZipFile(out, "w", zipfile.ZIP_DEFLATED) as z:
        for p in files:
            z.write(p, f"{top}/{p.relative_to(MOD).as_posix()}")
    return out, len(files)


def portal_description():
    text = (REPO / "README.md").read_text(encoding="utf-8")
    body = text.split("\n", 1)[1]  # drop the "# Solarpunk" title: the portal shows its own
    return body.split("\n---\n", 1)[0].strip() + "\n"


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


def request(url, fields=None, file=None, key=None):
    headers = {"User-Agent": "solarpunk-publish-script"}
    data = None
    if fields is not None or file is not None:
        data, headers["Content-Type"] = multipart(fields or [], file)
    if key:
        headers["Authorization"] = f"Bearer {key}"
    req = urllib.request.Request(url, data=data, headers=headers, method="POST" if data else "GET")
    try:
        with urllib.request.urlopen(req, timeout=300) as response:
            return response.status, json.loads(response.read() or b"{}")
    except urllib.error.HTTPError as error:
        body = error.read()
        try:
            return error.code, json.loads(body)
        except ValueError:
            return error.code, {"error": "HTTP", "message": body[:300].decode(errors="replace")}


def main():
    parser = argparse.ArgumentParser(description=__doc__.split("\n\n")[0])
    parser.add_argument("--publish", action="store_true", help="upload to the mod portal")
    args = parser.parse_args()

    info = json.loads((MOD / "info.json").read_text(encoding="utf-8"))
    name, version = info["name"], info["version"]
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

    key = os.environ.get("FACTORIO_API_KEY")
    if not key:
        sys.exit("Set FACTORIO_API_KEY to an API key from https://factorio.com/profile first.")

    if is_new:
        status, reply = request(f"{PORTAL}/api/v2/mods/init_publish", [("mod", name)], key=key)
        if "upload_url" not in reply:
            sys.exit(f"init_publish failed ({status}): {reply}")
        fields = [("description", description), ("category", CATEGORY), ("license", LICENSE), ("source_url", SOURCE_URL)]
        status, reply = request(reply["upload_url"], fields, archive)
    else:
        status, reply = request(f"{PORTAL}/api/v2/mods/releases/init_upload", [("mod", name)], key=key)
        if "upload_url" not in reply:
            sys.exit(f"init_upload failed ({status}): {reply}")
        status, reply = request(reply["upload_url"], [], archive)
    if not reply.get("success"):
        sys.exit(f"upload failed ({status}): {reply}")
    print(f"uploaded: {PORTAL}/mod/{name}")

    details = [("mod", name), ("title", info["title"]), ("summary", info["description"]),
               ("description", description), ("source_url", SOURCE_URL)] + [("tags", t) for t in TAGS]
    status, reply = request(f"{PORTAL}/api/v2/mods/edit_details", details, key=key)
    if reply.get("success"):
        print("details updated: title, summary, description, tags, source")
    else:
        print(f"details not updated ({status}): {reply}. The key may lack 'ModPortal: Edit Mods'.")


if __name__ == "__main__":
    main()
