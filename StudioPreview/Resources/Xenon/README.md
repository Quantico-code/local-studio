# Xenon-1 in Local Studio

`Xenon-1 Prime` and `Xenon-1 Apex` are recipes published by
[quantilimited](https://huggingface.co/quantilimited), not weight repositories.
Each tier chains:

1. a Qwen3-VL model to expand the prompt,
2. a Qwen-Image model to draw a single object,
3. `microsoft/TRELLIS.2-4B` to turn that image into a GLB.

The Hugging Face repositories are gated and non-commercial. Review
`XENON-1-MODEL-LICENSE.md` before requesting access. Local Studio does not
bundle or redistribute the Xenon code or any weights.

## Supported hosts

The official pipeline supports Apple Silicon Macs (24 GB or more of unified
memory) through the community `trellis-mac` port, or Linux with a CUDA GPU
(24 GB or more) through Microsoft's TRELLIS.2. Intel Macs are not supported.

## Install

Use **Models → Xenon-1** and press **Install** on a supported Mac, or run:

```bash
mkdir -p "$HOME/Library/Application Support/Local Studio/Xenon/prime"
cd "$HOME/Library/Application Support/Local Studio/Xenon/prime"
python3 -m venv .bootstrap
.bootstrap/bin/pip install huggingface_hub
.bootstrap/bin/hf download quantilimited/Xenon-1-Prime --local-dir .
bash setup_mac.sh
```

Repeat with `apex` and `quantilimited/Xenon-1-Apex` for the other tier. The
setup script creates the Python environment and the `trellis-mac` checkout.
Weights download on the first run and need substantial free disk space.

## What the app measures

The bridge wraps `expand_prompt`, `make_image` and `make_mesh`, and counts Qwen's
generated tokens when the installed Transformers exposes
`Qwen3VLForConditionalGeneration`. It reports:

- prompt expansion wall time and generated-token speed (when available),
- image-generation time,
- mesh-generation time and total run time,
- the generated PNG and GLB paths and their byte sizes.

The app does not invent a token speed if the installed pipeline does not expose
the token count. The local Image page is a separate 2.2 s sample simulation and
is labelled as such.
