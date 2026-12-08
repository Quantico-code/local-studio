import Foundation

/// Three authored directions. Each one is a complete brief: a pitch, an art
/// direction, a palette, material/texture decisions and the assets the run builds.
/// The values are deliberately concrete, because the review checks against them.
public enum ForgeCatalogue {
    public static var directions: [ForgeDirection] {
        [frostfall, forge, signal]
    }

    public static var defaultDirection: ForgeDirection { frostfall }

    public static func direction(id: String) -> ForgeDirection {
        directions.first { $0.id == id } ?? defaultDirection
    }

    // MARK: - Directions

    private static let frostfall = make(
        id: "frostfall",
        title: "Frostfall reliquary",
        pitch: "A shrine prop set for the cold-open of an exploration game: one hero reliquary holding an aurora shard, a lantern that still reads at 12 m, and a wide plinth for the second pass.",
        artDirection: "Weathered arctic stone, frost-etched brass catching the key, one saturated cyan-green glass note. Silhouettes must read at 64 px; nothing thinner than 6 cm.",
        spec: PaletteSpec(
            stone: ("Glacial stone", 0x7E8D96, "frost-veined granite · 2048² · tileable · 2.4× vertical"),
            trim: ("Frost-etched brass", 0xC9A26B, "hammered brass with rime · 1024² · tileable · 2×"),
            glass: ("Aurora glass", 0x7FE7D4, "micro-bubble glass · 512² · unique · 1×"),
            plinth: ("Split shale", 0x3B4046, "split shale face · 1024² · tileable · 1.5×"),
            accent: 0xE8F6F3
        ),
        names: ("Reliquary core", "Rime lantern", "Shard cradle", "Shale plinth"),
        trimDrift: 0x5D7F93
    )

    private static let forge = make(
        id: "ember",
        title: "Ember forge shrine",
        pitch: "A heat-scarred shrine set for a workshop level. The brass carries the warm key, the glass is the only saturated note, and the stone is sooted rather than clean.",
        artDirection: "Sooted stone and hammered brass under a single warm key; one amber glass note. Chips and dents over filigree; the silhouette must read at 48 px.",
        spec: PaletteSpec(
            stone: ("Sooted basalt", 0x8A7A6C, "soot-stained basalt · 2048² · tileable · 2.8× vertical"),
            trim: ("Hammered brass", 0xD9A05B, "hammered brass, warm patina · 1024² · tileable · 2×"),
            glass: ("Ember glass", 0xF2A65A, "inclusion glass, amber · 512² · unique · 1×"),
            plinth: ("Charred oak", 0x3A3230, "charred oak end grain · 1024² · tileable · 1.4×"),
            accent: 0xF6E3C8
        ),
        names: ("Cinder reliquary", "Forge lantern", "Ember shard", "Basalt plinth"),
        trimDrift: 0x7B6E7A
    )

    private static let signal = make(
        id: "signal",
        title: "Deep-signal array",
        pitch: "An abyssal relay set: cold steel, pale signal glass, salt bloom in the recesses. The props sit in fog for most of the level, so the band has to carry the read.",
        artDirection: "Fog-worn steel, pale signal glass, salt bloom in the recesses. Broad, legible silhouettes; emissive trim only at the band.",
        spec: PaletteSpec(
            stone: ("Fog-worn steel", 0x6F7C8C, "salt-bloomed steel · 2048² · tileable · 2.2× vertical"),
            trim: ("Signal brass", 0x9FB8C8, "machined brass, cold · 1024² · tileable · 2×"),
            glass: ("Signal glass", 0x8FD6FF, "signal glass, pale · 512² · unique · 1×"),
            plinth: ("Deep shale", 0x2E3640, "deep shale, wet · 1024² · tileable · 1.6×"),
            accent: 0xD9F2FF
        ),
        names: ("Signal reliquary", "Beacon lantern", "Deep shard", "Array plinth"),
        trimDrift: 0x7FA88E
    )

    // MARK: - Factory

    private struct PaletteSpec {
        let stone: (String, Int, String)
        let trim: (String, Int, String)
        let glass: (String, Int, String)
        let plinth: (String, Int, String)
        let accent: Int
    }

    private static func make(
        id: String,
        title: String,
        pitch: String,
        artDirection: String,
        spec: PaletteSpec,
        names: (String, String, String, String),
        trimDrift: Int
    ) -> ForgeDirection {
        let stone = ForgeColor(hex: spec.stone.1)
        let trim = ForgeColor(hex: spec.trim.1)
        let glass = ForgeColor(hex: spec.glass.1)
        let plinth = ForgeColor(hex: spec.plinth.1)
        let accent = ForgeColor(hex: spec.accent)
        let drift = ForgeColor(hex: trimDrift)

        let materials = [
            ForgeMaterial(
                id: "\(id)-stone",
                name: spec.stone.0,
                role: .body,
                color: stone,
                finish: .rough,
                texture: ForgeTexture(recipe: spec.stone.2, resolution: 2048, tileable: true, repeatCount: 2.4)
            ),
            ForgeMaterial(
                id: "\(id)-trim",
                name: spec.trim.0,
                role: .trim,
                color: trim,
                finish: .metal,
                texture: ForgeTexture(recipe: spec.trim.2, resolution: 1024, tileable: true, repeatCount: 2)
            ),
            ForgeMaterial(
                id: "\(id)-glass",
                name: spec.glass.0,
                role: .glass,
                color: glass,
                finish: .glass,
                texture: ForgeTexture(recipe: spec.glass.2, resolution: 512, tileable: false, repeatCount: 1)
            ),
            ForgeMaterial(
                id: "\(id)-plinth",
                name: spec.plinth.0,
                role: .plinth,
                color: plinth,
                finish: .rough,
                texture: ForgeTexture(recipe: spec.plinth.2, resolution: 1024, tileable: true, repeatCount: 1.5)
            )
        ]

        let reliquary = ForgeForm(
            profile: .reliquary,
            height: 0.86,
            baseWidth: 0.62,
            shoulder: 1.04,
            facets: 12,
            bevel: 0.12,
            trim: 0.58,
            plinth: 0.16,
            seed: 0x51A7
        )
        let lantern = ForgeForm(
            profile: .lantern,
            height: 0.94,
            baseWidth: 0.46,
            shoulder: 1.16,
            facets: 10,
            bevel: 0.08,
            trim: 0.24,
            plinth: 0.1,
            seed: 0x2BE9
        )
        let shard = ForgeForm(
            profile: .shard,
            height: 1.12,
            baseWidth: 0.38,
            shoulder: 1.3,
            facets: 8,
            bevel: 0.05,
            trim: 0.52,
            plinth: 0.1,
            seed: 0x7C31
        )
        let plinthForm = ForgeForm(
            profile: .plinth,
            height: 0.34,
            baseWidth: 0.86,
            shoulder: 1.05,
            facets: 6,
            bevel: 0.16,
            trim: 0.64,
            plinth: 0,
            seed: 0x19D3
        )

        let deviations = [
            ForgeFormDeviation(
                baseScale: 0.64,
                heightScale: 1.12,
                facetDelta: -4,
                trimMix: 0.55,
                trimTarget: drift,
                bevelScale: 1
            ),
            ForgeFormDeviation(
                baseScale: 0.93,
                heightScale: 0.97,
                facetDelta: -2,
                trimMix: 0.3,
                trimTarget: drift,
                bevelScale: 1
            ),
            ForgeFormDeviation(
                baseScale: 0.99,
                heightScale: 1,
                facetDelta: 0,
                trimMix: 0.1,
                trimTarget: drift,
                bevelScale: 1
            ),
            ForgeFormDeviation(
                baseScale: 0.86,
                heightScale: 1.16,
                facetDelta: 0,
                trimMix: 0.06,
                trimTarget: drift,
                bevelScale: 0.8
            )
        ]

        let seeds = [
            ForgeAssetSeed(
                id: "\(id)-core",
                name: names.0,
                role: "hero prop",
                round: 1,
                briefLine: "Hero prop. Reads at 12 m and at 64 px. Brass band sits two thirds up, no spikes thinner than 6 cm, watertight, centred pivot.",
                target: reliquary,
                deviation: deviations[0],
                budget: 12_000
            ),
            ForgeAssetSeed(
                id: "\(id)-lantern",
                name: names.1,
                role: "light prop",
                round: 1,
                briefLine: "Carried light. Glass waist must stay legible when the emissive is off; cap and finial fit inside a 0.5 m frame.",
                target: lantern,
                deviation: deviations[1],
                budget: 8_000
            ),
            ForgeAssetSeed(
                id: "\(id)-shard",
                name: names.2,
                role: "pickup",
                round: 2,
                briefLine: "Pickup. Inherit the first round's stone and brass, keep the point under 30°, and hold the silhouette at 24 px.",
                target: shard,
                deviation: deviations[2],
                budget: 6_000
            ),
            ForgeAssetSeed(
                id: "\(id)-plinth",
                name: names.3,
                role: "set piece",
                round: 2,
                briefLine: "Display block. Wide and low, chamfered top, recessed foot. Match the accepted reliquary's trim height so the set reads as one family.",
                target: plinthForm,
                deviation: deviations[3],
                budget: 4_000
            )
        ]

        return ForgeDirection(
            id: id,
            title: title,
            pitch: pitch,
            artDirection: artDirection,
            palette: [stone, trim, glass, plinth, accent],
            materials: materials,
            assets: seeds,
            roundCount: 2
        )
    }
}
