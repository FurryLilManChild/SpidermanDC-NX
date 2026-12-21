#!/usr/bin/env python3
"""Fetches mesa-switch's NVK (Vulkan for the Switch) into .deps/nvk-sdk, without Docker.

The Dreamcast ports draw through Vulkan on NVK. devkitPro does not ship NVK; it comes in
ghcr.io/danfromtico/switch-dev-legacy-vulkan (MIT), which earlier ports built inside. This
downloads only the image layers that hold what the build links (pinned by digest, each checked
against its SHA-256) and unpacks only those files:

  lib/libvulkan.a, include/vulkan/, include/vk_video/  (mesa-switch NVK, image layer 90586b29)
  lib/libexpat.a, lib/libzstd.a and their headers      (devkitPro's switch packages, layer da5be466)
  the licenses that come with them

The result is a prefix for the build's NVK_SDK (dream-recomp render/CMakeLists.txt).
C:\\devkitPro is not touched. The owner OK'd this download on 2026-12-19.

  python -I tools/fetch_nvk.py [--out .deps/nvk-sdk]

About 420 MB is downloaded, once. The layers are kept in out/nvk-layers so a rerun downloads
nothing.
"""
import argparse
import hashlib
import json
import os
import sys
import tarfile
import urllib.request

REPO = "danfromtico/switch-dev-legacy-vulkan"
# The linux/amd64 image as of 2026-10-15 (index entry of :latest on 2026-12-19). Pinned, so the
# build does not change under a port when the image is republished.
MANIFEST = "sha256:e89344d6df399ce7fbcfd984e4dcc3de5b49b10ba3f24e5966d1d1d163a0c566"
PREFIX = "opt/devkitpro/portlibs/switch/"
LAYERS = {
    # NVK: COPY /tmp/nvk-stage/opt/devkitpro/portlibs/switch/ (mesa-switch 0ff52079).
    "sha256:90586b29cdabef7d5d554c708822262386bcb0b6d664aeb8f7937654408a5ce1": (
        "lib/libvulkan.a",
        "include/vulkan/",
        "include/vk_video/",
        "share/licenses/mesa-switch/",
        "share/mesa-switch/nvk-renamed-symbols.txt",
    ),
    # devkitPro's switch-dev and switch-portlibs packages (dkp-pacman).
    "sha256:da5be4661c9ac4e389f9e5f939e58bff7d32bc60569fa7c14e849d5246881691": (
        "lib/libexpat.a",
        "lib/libzstd.a",
        "include/expat.h",
        "include/expat_config.h",
        "include/expat_external.h",
        "include/zstd.h",
        "include/zstd_errors.h",
        "include/zdict.h",
        "licenses/switch-libzstd/",
    ),
}


def token() -> str:
    url = f"https://ghcr.io/token?scope=repository:{REPO}:pull"
    with urllib.request.urlopen(url, timeout=60) as r:
        return json.load(r)["token"]


def get(url: str, tok: str, accept: str = "") -> urllib.request.Request:
    req = urllib.request.Request(url, headers={"Authorization": f"Bearer {tok}"})
    if accept:
        req.add_header("Accept", accept)
    return req


def fetch_blob(digest: str, dest: str, tok: str) -> None:
    algo, want = digest.split(":")
    if os.path.isfile(dest):
        with open(dest, "rb") as f:
            if hashlib.sha256(f.read()).hexdigest() == want:
                print(f"  have {digest[:19]}")
                return
    print(f"  downloading {digest[:19]} ...", flush=True)
    h = hashlib.sha256()
    tmp = dest + ".part"
    with urllib.request.urlopen(get(f"https://ghcr.io/v2/{REPO}/blobs/{digest}", tok), timeout=600) as r, open(tmp, "wb") as f:
        while True:
            chunk = r.read(1 << 20)
            if not chunk:
                break
            h.update(chunk)
            f.write(chunk)
    if h.hexdigest() != want:
        os.remove(tmp)
        raise SystemExit(f"error: {digest} downloaded with the wrong SHA-256 ({h.hexdigest()})")
    os.replace(tmp, dest)


def main() -> int:
    root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    p = argparse.ArgumentParser()
    p.add_argument("--out", default=os.path.join(root, ".deps", "nvk-sdk"))
    a = p.parse_args()
    cache = os.path.join(root, "out", "nvk-layers")
    os.makedirs(cache, exist_ok=True)

    tok = token()
    # The pinned manifest must still list the layers (a check that the pin is what this expects).
    accept = "application/vnd.oci.image.manifest.v1+json, application/vnd.docker.distribution.manifest.v2+json"
    with urllib.request.urlopen(get(f"https://ghcr.io/v2/{REPO}/manifests/{MANIFEST}", tok, accept), timeout=60) as r:
        manifest = json.load(r)
    listed = {l["digest"] for l in manifest["layers"]}
    for d in LAYERS:
        if d not in listed:
            raise SystemExit(f"error: the pinned manifest no longer lists {d}")

    out = os.path.abspath(a.out)
    os.makedirs(out, exist_ok=True)
    count = 0
    for digest, wanted in LAYERS.items():
        path = os.path.join(cache, digest.split(":")[1] + ".tar.gz")
        fetch_blob(digest, path, tok)
        with tarfile.open(path, "r:gz") as t:
            for m in t:
                if not m.isfile() or not m.name.startswith(PREFIX):
                    continue
                rel = m.name[len(PREFIX):]
                if not any(rel == w or (w.endswith("/") and rel.startswith(w)) for w in wanted):
                    continue
                dest = os.path.normpath(os.path.join(out, rel))
                if not dest.startswith(out + os.sep):
                    raise SystemExit(f"error: unsafe path in layer: {m.name}")
                os.makedirs(os.path.dirname(dest), exist_ok=True)
                with t.extractfile(m) as src, open(dest, "wb") as f:
                    f.write(src.read())
                count += 1
    for need in ("lib/libvulkan.a", "lib/libexpat.a", "lib/libzstd.a", "include/vulkan/vulkan.h"):
        if not os.path.isfile(os.path.join(out, need)):
            raise SystemExit(f"error: {need} missing after unpacking")
    with open(os.path.join(out, "SOURCE.txt"), "w", encoding="utf-8") as f:
        f.write(f"ghcr.io/{REPO}@{MANIFEST}\nlayers: {', '.join(LAYERS)}\nfetched by tools/fetch_nvk.py\n")
    print(f"{count} files in {out}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
