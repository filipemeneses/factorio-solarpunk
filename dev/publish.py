"""Packages the mod and puts it on the Factorio mod portal.

    python dev/publish.py              # build dist/<name>_<version>.zip and show what would be sent
    python dev/publish.py --publish    # then publish it (first release) or upload a new release
    python dev/publish.py --details    # only update the portal page: no zip, no new release
    python dev/publish.py --gallery    # only the slideshow: upload art/preview/gallery, in name order

Uploading needs an API key from https://factorio.com/profile in the FACTORIO_API_KEY environment
variable, with the usages "ModPortal: Publish Mods" (first release), "ModPortal: Upload Mods"
(later releases) and "ModPortal: Edit Mods" (description, tags, slideshow). The key is only sent in the
Authorization header and is never printed.

Everything comes from the last commit (HEAD), never from the working tree: commit the version
bump and changelog first. Other work in progress in the checkout stays out of the release, and the
script lists any uncommitted changes under solarpunk/ that it leaves out.

The portal description is README.md down to its "---" line (the portal shows the title itself),
which is why the README's links are absolute there. Pictures keep only the first sentence of
their description. dev/page.py makes the page's pictures and checks it and the pages it links to.

The slideshow becomes exactly the PNGs of art/preview/gallery: images already on the page are not
sent again, and others are taken off it. The slides are built by examples/solarpunk-gallery in the
factorio-art repo.

Textures are compressed into the zip only; the repo keeps the sprites as factorio-art made them.
dev/pack_png.py does it and says how. This only makes the download smaller: the game unpacks every PNG and compresses
it again on the graphics card (YCoCg-DXT, 1.5 bytes a pixel, Friday Facts 281), so only fewer
pixels save video memory. art/save_space.py reports both.

The upload uses curl when it is installed. Its speed varies between one minute and over half an hour for the same file, and two
slow ones ended in an error 500 after about 30 minutes, which looks like a time limit of the portal. So an upload too slow to
finish well before that is stopped and started again, and so is one that ends in a server error or a lost connection. Before each new
try the script asks the portal whether the release arrived after all. Every try is printed with its time and speed.
"""
import argparse
import hashlib
import json
import os
import re
import shutil
import subprocess
import sys
import tempfile
import threading
import time
import urllib.error
import urllib.request
import uuid
import zipfile
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

import pack_png

REPO = Path(__file__).resolve().parents[1]
MOD = REPO / "solarpunk"
DIST = REPO / "dist"
PORTAL = "https://mods.factorio.com"
SOURCE_URL = "https://github.com/filipemeneses/factorio-solarpunk"
HOMEPAGE = "https://www.youtube.com/watch?v=W3Dbpmezv7g"  # the trailer
CATEGORY = "content"
# The code is GPL and the art is CC BY-NC (solarpunk/COPYRIGHT.md), so the portal needs a custom license.
# Edit it at https://mods.factorio.com/licenses; this is "custom_" and the ID from its edit URL.
LICENSE = "custom_6b29f7f91f3870e4a5ee57ba"
TAGS = ["environment", "power", "manufacturing", "fluids", "transportation"]
GALLERY = "art/preview/gallery"
UPLOAD_LIMIT = 2 * 3600  # seconds, for one try
UPLOAD_GOAL = 20 * 60    # seconds: a try slower than this for the whole zip is given up
UPLOAD_WATCH = 60        # seconds over which its speed is measured
UPLOAD_TRIES = 6         # the last one may be as slow as it likes: the time limit is only a guess
UPLOAD_PAUSE = 30        # seconds after the first server error, then twice as long each time


def git(*args, text=True):
    return subprocess.run(["git", *args], cwd=REPO, capture_output=True, text=text, check=True).stdout


def committed(path):
    """A file's bytes as committed in HEAD."""
    return git("show", f"HEAD:{path}", text=False)


def build_zip(info):
    top = f"{info['name']}_{info['version']}"
    DIST.mkdir(exist_ok=True)
    out = DIST / f"{top}.zip"
    files = sorted(filter(None, git("ls-tree", "-r", "--name-only", "HEAD", "--", MOD.name).split("\n")))
    before = after = 0

    def pack(path):
        data = committed(path)
        if not path.lower().endswith(".png"): return path, len(data), data
        packed = pack_png.smallest_png(data)
        if pack_png.np and not pack_png.looks_like(packed, data): sys.exit(f"{path} came out of the packing broken. Nothing was sent.")
        return path, len(data), packed

    if pack_png.MISSING: print(f"textures:    larger than need be, without {', '.join(pack_png.MISSING)}")
    with zipfile.ZipFile(out, "w", zipfile.ZIP_DEFLATED) as z, ThreadPoolExecutor(pack_png.JOBS) as pool:
        for path, size, data in pool.map(pack, files):
            if path.lower().endswith(".png"):
                before += size
                after += len(data)
            z.writestr(f"{top}/{path[len(MOD.name) + 1:]}", data)
    print(f"textures:    {before / 1e6:.1f} MB in the repo, {after / 1e6:.1f} MB in the zip")
    return out, len(files)


def portal_description():
    return page_text(committed("README.md").decode("utf-8"))


def page_text(readme):
    """What the portal gets of README.md."""
    text = readme.replace("\r\n", "\n").split("\n---\n", 1)[0]
    text = re.sub(r"^# .*\n", "", text, count=1, flags=re.M)  # the portal shows its own title
    text = re.sub(r"\)\n(?=\[!\[)", ") ", text)  # the portal breaks at each line end: keep a chapter's tiles side by side
    # The portal shows pictures without their descriptions (seen on the live page 2026-12-22 and 2026-12-27: 54 pictures, no alt text), yet
    # counts them against its 35,000 characters. So each keeps its first sentence, the item's name. GitHub shows the whole one.
    text = re.sub(r"!\[([^\].]*)[^\]]*\]\(", r"![\1](", text)
    # The portal plays films and GitHub does not, and the opening scene is half as large as MP4 (dev/page.py makes both). The tiles stay
    # WebP: the portal gives every film a line of its own, so three can't stand side by side (seen on the live page 2026-12-29).
    text = text.replace("/art/preview/solarpunk-world.webp)", "/art/preview/solarpunk-world.mp4)")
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


def send(url, fields, archive, patient):
    """Sends the zip once to the portal's one-time upload URL (no key needed there), with curl if possible.
    Returns the status (0 if there was none), the reply, and whether it was given up for being slow."""
    curl = shutil.which("curl")
    if not curl:
        return *request(url, fields, archive, timeout=UPLOAD_LIMIT), False
    size = archive.stat().st_size
    with tempfile.TemporaryDirectory() as tmp:
        body, headers = Path(tmp) / "reply", Path(tmp) / "headers"
        # -# prints how much is sent, in percent, for watch() below.
        args = [curl, "-#", "-S", "--max-time", str(UPLOAD_LIMIT), "-A", "solarpunk-publish-script",
                "-o", str(body), "-D", str(headers), "-w", "%{http_code} %{size_upload} %{time_total}"]
        for name, value in fields:
            if name == "description":  # long markdown: read from a file
                text = Path(tmp) / "description.md"
                text.write_text(value, encoding="utf-8")
                args += ["-F", f"description=<{text}"]
            else:
                args += ["--form-string", f"{name}={value}"]
        args += ["-F", f"file=@{archive};type=application/zip", url]
        start = time.monotonic()
        process = subprocess.Popen(args, stdout=subprocess.PIPE, stderr=subprocess.PIPE)
        sent, errors = [0.0], []  # percent, and curl's own words

        def watch():
            line = b""
            while byte := process.stderr.read(1):
                if byte == b"%":  # at once: curl ends the line only when it has more to say, so never after 100%
                    if percent := re.search(rb"(\d+(?:\.\d+)?)$", line):
                        sent[0] = float(percent[1])
                    line = b""
                elif byte in b"\r\n":
                    if b"curl:" in line:
                        errors.append(line[line.index(b"curl:"):].decode(errors="replace"))
                    line = b""
                else:
                    line += byte

        watcher = threading.Thread(target=watch, daemon=True)
        watcher.start()
        slow, history = False, [(start, 0.0)]
        while process.poll() is None:
            time.sleep(0.5)
            now = time.monotonic()
            history.append((now, sent[0]))
            while now - history[1][0] >= UPLOAD_WATCH:
                history.pop(0)
            since, before = history[0]
            # Once all is sent the portal may take its time: giving up then could publish the release twice.
            if not patient and sent[0] < 99.5 and now - since >= UPLOAD_WATCH \
                    and (sent[0] - before) / (now - since) < 100 / UPLOAD_GOAL:
                slow = True
                process.kill()
                process.wait()
        watcher.join()
        seconds = time.monotonic() - start
        code = 0
        done = size * sent[0] / 100
        if not slow:
            words = process.stdout.read().decode().split()
            if len(words) == 3:
                code, done = int(words[0]), int(words[1])
        print(f"             {code or ('too slow, stopped' if slow else 'no answer')} after {seconds / 60:.1f} min: "
              f"{done / 1e6:.1f} MB sent, {done / 1e3 / seconds:.0f} KB/s", flush=True)
        if slow:
            return 0, {}, True
        text = body.read_text(encoding="utf-8", errors="replace") if body.exists() else ""
        try:
            return code, json.loads(text), False
        except ValueError:
            if headers.exists():  # what little a broken reply says about who sent it
                for line in headers.read_text(errors="replace").splitlines():
                    if line and not line.lower().startswith("set-cookie"):
                        print("             <", line)
            return code, {"error": "curl", "message": " ".join(errors) or text[:300]}, False


def upload(start, fields, archive, mod, version, key):
    """Sends the zip, and again if that was too slow or failed on the portal's side. start: the API call that gives an upload URL."""
    pause = UPLOAD_PAUSE
    for number in range(1, UPLOAD_TRIES + 1):
        last = number == UPLOAD_TRIES
        status, reply = request(f"{PORTAL}/api/v2/mods/{start}", [("mod", mod)], key=key)
        if "upload_url" not in reply:
            sys.exit(f"{start} failed ({status}): {reply}")
        print(f"upload:      try {number} of {UPLOAD_TRIES}{', at any speed' if last else ''}", flush=True)
        status, reply, slow = send(reply["upload_url"], fields, archive, patient=last)
        if reply.get("success"):
            return
        if not slow:
            print(f"             {reply}", flush=True)
            if 400 <= status < 500:
                break  # the portal refuses the zip itself: sending it again changes nothing
            if not last:
                time.sleep(pause)
                pause *= 2
        # The query keeps the portal's cache, 15 minutes old, out of it.
        _, live = request(f"{PORTAL}/api/mods/{mod}?t={time.time()}")
        if version in [release["version"] for release in live.get("releases", [])]:
            print(f"             but {version} is on the portal: it arrived after all")
            return
    sys.exit(f"upload failed ({status}): {reply}")


def api_key():
    key = os.environ.get("FACTORIO_API_KEY")
    if not key:
        sys.exit("Set FACTORIO_API_KEY to an API key from https://factorio.com/profile first.")
    return key


def update_details(info, key):
    details = [("mod", info["name"]), ("title", info["title"]), ("summary", info["description"]),
               ("description", portal_description()), ("license", LICENSE), ("source_url", SOURCE_URL),
               ("homepage", HOMEPAGE)] + [("tags", t) for t in TAGS]
    status, reply = request(f"{PORTAL}/api/v2/mods/edit_details", details, key=key)
    if reply.get("success"):
        print("details updated: title, summary, description, license, tags, source, homepage")
        return True
    print(f"details not updated ({status}): {reply}. The key may lack 'ModPortal: Edit Mods'.")
    return False


def add_image(mod, path, key):
    """Uploads one image to the mod and returns its id. It shows only once update_gallery lists it."""
    reply = {}
    for attempt in range(3):
        time.sleep(attempt * 10)
        status, reply = request(f"{PORTAL}/api/v2/mods/images/add", [("mod", mod)], key=key)
        if "upload_url" not in reply:
            if status in (400, 401, 403, 404):
                break  # trying again won't help
            continue
        # The one-time URL needs no key.
        result = subprocess.run(["curl", "-sS", "--max-time", "1800", "-A", "solarpunk-publish-script",
                                 "-F", f"image=@{path.as_posix()};type=image/png", reply["upload_url"]],
                                capture_output=True, text=True)
        try:
            reply = json.loads(result.stdout or "{}")
        except ValueError:
            reply = {"error": "HTTP", "message": result.stdout[:300]}
        if "id" in reply:
            print(f"uploaded:    {path.name}", flush=True)
            return reply["id"]
        reply = reply or {"error": "curl", "message": result.stderr[:300]}
    raise RuntimeError(f"{path.name}: {reply.get('error')}: {reply.get('message')}")


def update_gallery(mod, key):
    """Makes the mod's slideshow the committed PNGs of GALLERY, in name order."""
    names = sorted(n for n in git("ls-tree", "--name-only", "HEAD", f"{GALLERY}/").split("\n") if n.endswith(".png"))
    if not names:
        sys.exit(f"No PNG is committed in {GALLERY}.")
    # The portal caches this reply for 15 minutes; a new query string gets the current one.
    status, page = request(f"{PORTAL}/api/mods/{mod}/full?t={int(time.time())}")
    if status != 200:
        sys.exit(f"could not read the mod's page ({status}): {page}")
    shown = [image["id"] for image in page.get("images") or []]
    slides = {name: committed(name) for name in names}
    ids = {name: sha for name, data in slides.items() if (sha := hashlib.sha1(data).hexdigest()) in shown}
    missing = [name for name in names if name not in ids]
    print(f"slideshow:   {len(names)} slides, {len(missing)} to upload "
          f"({sum(len(slides[n]) for n in missing) / 1e6:.1f} MB)", flush=True)
    with tempfile.TemporaryDirectory() as tmp, ThreadPoolExecutor(4) as pool:
        paths = {}
        for name in missing:
            paths[name] = Path(tmp) / Path(name).name
            paths[name].write_bytes(slides[name])
        jobs = {name: pool.submit(add_image, mod, path, key) for name, path in paths.items()}
        failed = [str(job.exception()) for job in jobs.values() if job.exception()]
        if failed:
            sys.exit("slideshow not changed. Failed: " + "; ".join(failed))
        ids.update({name: job.result() for name, job in jobs.items()})
    order = [ids[name] for name in names]
    status, reply = request(f"{PORTAL}/api/v2/mods/images/edit", [("mod", mod), ("images", ",".join(order))], key=key)
    if not reply.get("success"):
        sys.exit(f"slideshow not updated ({status}): {reply}")
    print(f"slideshow updated: {len(order)} slides, {len(set(shown) - set(order))} old images taken off. {PORTAL}/mod/{mod}")


def main():
    parser = argparse.ArgumentParser(description=__doc__.split("\n\n")[0])
    parser.add_argument("--publish", action="store_true", help="upload to the mod portal")
    parser.add_argument("--details", action="store_true", help="only update the portal page")
    parser.add_argument("--gallery", action="store_true", help="only update the portal page's slideshow")
    args = parser.parse_args()

    info = json.loads(committed(f"{MOD.name}/info.json"))
    name, version = info["name"], info["version"]
    if (args.publish or args.details) and not LICENSE:
        sys.exit("Set LICENSE in dev/publish.py first: the note above it says how.")
    if args.gallery:
        update_gallery(name, api_key())
        return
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
    print(f"category:    {CATEGORY}, license {LICENSE or 'NOT SET'}, tags {', '.join(TAGS)}")
    print(f"source:      {SOURCE_URL}, homepage {HOMEPAGE}")
    if version in releases:
        sys.exit(f"{version} is already on the portal: raise the version in info.json and changelog.txt first.")
    if not args.publish:
        print("Dry run: nothing uploaded. Add --publish to upload.")
        return

    key = api_key()

    if is_new:
        fields = [("description", description), ("category", CATEGORY), ("license", LICENSE), ("source_url", SOURCE_URL)]
        upload("init_publish", fields, archive, name, version, key)
    else:
        upload("releases/init_upload", [], archive, name, version, key)
    print(f"uploaded: {PORTAL}/mod/{name}")

    update_details(info, key)


if __name__ == "__main__":
    main()
