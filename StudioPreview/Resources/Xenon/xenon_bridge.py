#!/usr/bin/env python3
"""Run one installed Xenon tier and report stage timings as JSON.

This is Local Studio's own bridge, not a copy of Xenon. The user downloads the
official recipe from the gated Hugging Face repository; this script imports it,
wraps its three stages, and prints one machine-readable result line.

Usage:
  python xenon_bridge.py --tier prime --repo-dir DIR --out-dir DIR \
      --glb FILE --prompt "a wooden crate"
"""
import argparse
import json
import os
import shutil
import sys
import time
import traceback
from pathlib import Path


def parse_args():
    parser = argparse.ArgumentParser()
    parser.add_argument("--tier", required=True, choices=["prime", "apex"])
    parser.add_argument("--repo-dir", required=True)
    parser.add_argument("--out-dir", required=True)
    parser.add_argument("--glb", required=True)
    parser.add_argument("--prompt", required=True)
    parser.add_argument("--seed", type=int, default=0)
    return parser.parse_args()


def wrap_stage(pipeline, name, timings):
    original = getattr(pipeline, name, None)
    if not callable(original):
        return

    def timed(*args, **kwargs):
        started = time.perf_counter()
        value = original(*args, **kwargs)
        timings[name] = max(0.0, time.perf_counter() - started)
        return value

    setattr(pipeline, name, timed)


def capture_tokens(timings):
    """Count Qwen output tokens and time its generate call when available."""
    result = {"tokens": None, "seconds": None}
    try:
        from transformers import Qwen3VLForConditionalGeneration
    except Exception:
        return result
    original = getattr(Qwen3VLForConditionalGeneration, "generate", None)
    if original is None:
        return result

    def generate(self, *args, **kwargs):
        started = time.perf_counter()
        output = original(self, *args, **kwargs)
        result["seconds"] = max(0.0, time.perf_counter() - started)
        try:
            input_ids = kwargs.get("input_ids")
            if input_ids is not None:
                result["tokens"] = int(output.shape[1] - input_ids.shape[1])
        except Exception:
            pass
        return output

    Qwen3VLForConditionalGeneration.generate = generate
    return result


def main():
    args = parse_args()
    repo_dir = Path(args.repo_dir).expanduser().resolve()
    out_dir = Path(args.out_dir).expanduser().resolve()
    out_dir.mkdir(parents=True, exist_ok=True)
    glb_path = Path(args.glb).expanduser().resolve()
    glb_path.parent.mkdir(parents=True, exist_ok=True)
    sys.path.insert(0, str(repo_dir))

    payload = {
        "ok": False,
        "tier": args.tier,
        "prompt": args.prompt,
        "tokens": None,
        "token_seconds": None,
        "image_seconds": None,
        "mesh_seconds": None,
        "total_seconds": None,
        "image_path": None,
        "glb_path": None,
        "image_bytes": 0,
        "glb_bytes": 0,
    }
    started = time.perf_counter()
    try:
        from xenon import XenonPipeline

        pipeline = XenonPipeline(args.tier)
        timings = {}
        for stage in ("expand_prompt", "make_image", "make_mesh"):
            wrap_stage(pipeline, stage, timings)
        token_stats = capture_tokens(timings)

        result = pipeline(args.prompt, out=str(glb_path), seed=args.seed)
        payload["prompt"] = result.get("prompt", args.prompt)
        payload["image_seconds"] = timings.get("make_image")
        payload["mesh_seconds"] = timings.get("make_mesh")
        payload["tokens"] = token_stats["tokens"]
        payload["token_seconds"] = token_stats["seconds"]
        if payload["tokens"] is None and result.get("tokens") is not None:
            payload["tokens"] = int(result["tokens"])
            payload["token_seconds"] = result.get("token_seconds")
        payload["total_seconds"] = max(0.0, time.perf_counter() - started)

        image = result.get("image")
        image_path = out_dir / "xenon.png"
        if hasattr(image, "save"):
            image.save(image_path)
        elif isinstance(image, (str, os.PathLike)) and Path(image).is_file():
            shutil.copyfile(str(image), str(image_path))
        if image_path.is_file():
            payload["image_path"] = str(image_path)
            payload["image_bytes"] = image_path.stat().st_size

        mesh = result.get("glb") or str(glb_path)
        mesh_path = Path(mesh).expanduser().resolve()
        if mesh_path.is_file():
            payload["glb_path"] = str(mesh_path)
            payload["glb_bytes"] = mesh_path.stat().st_size
        payload["ok"] = bool(payload["glb_path"])
        if not payload["ok"]:
            payload["error"] = "Xenon returned no GLB file."
    except Exception as error:
        payload["error"] = "{}: {}".format(type(error).__name__, error)
        traceback.print_exc(file=sys.stderr)

    print("XENON_RESULT " + json.dumps(payload), flush=True)
    return 0 if payload["ok"] else 1


if __name__ == "__main__":
    sys.exit(main())
