"""Tiny stand-in for the gated Xenon module, used only by the bridge test.

It has the same three-stage surface the real recipe exposes, but writes a 1×1
PNG and a minimal GLB header instead of loading any model.
"""
import base64
import os
import tempfile
import time
from pathlib import Path

PNG = base64.b64decode(
    "iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+/p9sAAAAASUVORK5CYII="
)


def _pause(seconds):
    if not os.environ.get("XENON_FAST"):
        time.sleep(seconds)


class XenonPipeline:
    def __init__(self, tier="prime"):
        self.tier = tier

    def expand_prompt(self, prompt):
        _pause(0.02)
        return prompt + ", single object, plain white background"

    def make_image(self, prompt, seed=0):
        _pause(0.03)
        path = Path(tempfile.gettempdir()) / ("xenon-fixture-%s.png" % os.getpid())
        path.write_bytes(PNG)
        return path

    def make_mesh(self, image, out):
        _pause(0.04)
        path = Path(out)
        path.write_bytes(b"glTF" + b"\x02\x00\x00\x00" + b"\x00" * 20)
        return str(path)

    def __call__(self, prompt, out="xenon.glb", seed=0):
        expanded = self.expand_prompt(prompt)
        image = self.make_image(expanded, seed)
        mesh = self.make_mesh(image, out)
        return {
            "prompt": expanded,
            "image": image,
            "glb": mesh,
            "tokens": 42,
            "token_seconds": 0.2,
        }
