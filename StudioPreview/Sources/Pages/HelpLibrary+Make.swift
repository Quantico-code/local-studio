import SwiftUI

/// The Model Shop and the visual workspaces.
extension HelpLibrary {
    static let makeTopics: [HelpTopic] = [
        HelpTopic(
            id: "models",
            group: .library,
            title: "Model Shop",
            subtitle: "Get Rune, any Hugging Face model, then Use it in Chat.",
            icon: "bag.fill",
            page: .models,
            image: "models",
            imageCaption: "Model Shop · Rune hero cards, engines, shelves and your library",
            summary: "The Model Shop is the storefront in front of Hugging Face. Rune 2 and Rune 1 sit at the top, curated shelves cover the Quanti AI family and the major open models, and the search field reaches every public repository. Each product offers the engine choices it really supports: MLX snapshot, Ollama tag, or GGUF quants for llama.cpp.",
            steps: [
                HelpStep(title: "Press Get", detail: "Get reads the repository's file list and starts the default download. One transfer runs at a time, with a real progress bar and Cancel in the Transfers list above the shelves."),
                HelpStep(title: "Choose files and engine", detail: "Get with Choose files, or Details on a card, opens the product page. Pick an MLX snapshot, an Ollama tag, or a GGUF quant (split shards are grouped; Q4_K_M is marked Recommended). The footer shows the real size and free disk space."),
                HelpStep(title: "Search all of Hugging Face", detail: "Type a name, organisation or “gguf” in the search field. Add HF token stores a read token in the login Keychain for gated repositories; Xenon-1 tiers need access approval first."),
                HelpStep(title: "Use a model", detail: "In your library, press Use. Ollama tags are selected at once. GGUF files start llama-server on port 8089, or are added to Ollama when llama.cpp is not installed. MLX snapshots start mlx_lm.server on port 8081 on Apple Silicon."),
                HelpStep(title: "Know the limits", detail: "Rune 2's snapshot is about 112 GB and Rune 1 about 64 GB, so the shop refuses a download that will not fit. MLX needs Apple Silicon; this Intel Mac can still download, and uses GGUF with llama.cpp or Ollama.")
            ],
            tip: "Weights come straight from huggingface.co. Downloads live in ~/Library/Application Support/Quanti AI/Models; Ollama tags stay in Ollama's own store. Remove deletes only what the shop installed."
        ),
        HelpTopic(
            id: "image",
            group: .make,
            title: "Image",
            subtitle: "Prompt, sample and review stills.",
            icon: "photo",
            page: .image,
            image: "image",
            summary: "Image is a sample studio over four bundled illustrations. The controls and metadata are real; the rendered result is explicitly labelled as a sample simulation, not a diffusion run.",
            steps: [
                HelpStep(title: "Describe the still", detail: "Write a prompt, add exclusions, and choose a style preset."),
                HelpStep(title: "Set the shape", detail: "Pick an aspect and size, then Generate. The sample engine produces a result and records the seed."),
                HelpStep(title: "Review", detail: "The selected still appears with its prompt, seed and size. The eye button opens the Preview panel."),
                HelpStep(title: "Try again", detail: "Change the seed or prompt and generate another. Keep the still you want before moving on.")
            ],
            tip: "The page banner says sample engine. Quanti AI shells no diffusion weights, so the app does not pretend to have a GPU pipeline."
        ),
        HelpTopic(
            id: "video",
            group: .make,
            title: "Video",
            subtitle: "Storyboard a shot and play its timing.",
            icon: "film",
            page: .video,
            image: "video",
            summary: "Video stages a shot as a storyboard. You can play the timing back, inspect the frame list, and generate a new sample board. Generation is simulated over the same bundled stills as Image.",
            steps: [
                HelpStep(title: "Choose a project", detail: "The Projects list at the bottom selects a board; the current cut and its length are shown above."),
                HelpStep(title: "Play the board", detail: "Play or pause the hero still, then scrub the time bar or step through the frame list."),
                HelpStep(title: "Make a new shot", detail: "Describe the shot, set length and frame rate, then Generate board. The sample result is named and labelled."),
                HelpStep(title: "Keep the frame list", detail: "Frames are staged for review; pick a frame to see its time and note.")
            ],
            tip: "Generation is simulated and the stills are the same bundled illustrations as Image. Nothing is rendered by a video engine."
        ),
        HelpTopic(
            id: "three-d",
            group: .make,
            title: "3D",
            subtitle: "Orbit the blockout, export the mesh, meet the Xenon gate.",
            icon: "cube.transparent",
            page: .threeD,
            image: "three-d",
            imageCaption: "3D · ridge blockout and Xenon gate",
            summary: "The 3D workspace is a local blockout you can orbit and export. Xenon-1 is the optional external text-to-3D pipeline; on this Mac the page explains the requirement rather than inventing a result.",
            steps: [
                HelpStep(title: "Orbit the scene", detail: "Drag to rotate and scroll to zoom the sample blockout. The canvas is a real local mesh, not an image."),
                HelpStep(title: "Export an OBJ", detail: "Use Export OBJ to write the visible blockout to a file, then open it in your own DCC."),
                HelpStep(title: "Xenon", detail: "The Xenon section needs its own installer, a user-supplied bridge and enough unified memory. The page states which piece is missing."),
                HelpStep(title: "Blender", detail: "The shell has no Blender socket. The button explains that the link is not implemented instead of pretending to send a job.")
            ],
            tip: "Open 3D with the button below; the sidebar row works too. The controls above match the live canvas."
        ),
    ]
}
