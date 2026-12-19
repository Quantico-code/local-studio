import SwiftUI

enum HelpGroup: String, CaseIterable, Identifiable {
    case start = "Start here"
    case studio = "Studio"
    case make = "Make"
    case library = "Library"
    case system = "System"

    var id: String { rawValue }
}

struct HelpStep {
    let title: String
    let detail: String
}

struct HelpTopic: Identifiable {
    let id: String
    let group: HelpGroup
    let title: String
    let subtitle: String
    let icon: String
    let page: WorkspacePage?
    let image: String?
    let imageCaption: String?
    let secondaryImage: String?
    let secondaryCaption: String?
    let summary: String
    let steps: [HelpStep]
    let tip: String

    init(
        id: String,
        group: HelpGroup,
        title: String,
        subtitle: String,
        icon: String,
        page: WorkspacePage? = nil,
        image: String? = nil,
        imageCaption: String? = nil,
        secondaryImage: String? = nil,
        secondaryCaption: String? = nil,
        summary: String,
        steps: [HelpStep],
        tip: String
    ) {
        self.id = id
        self.group = group
        self.title = title
        self.subtitle = subtitle
        self.icon = icon
        self.page = page
        self.image = image
        self.imageCaption = imageCaption
        self.secondaryImage = secondaryImage
        self.secondaryCaption = secondaryCaption
        self.summary = summary
        self.steps = steps
        self.tip = tip
    }
}
enum HelpLibrary {
    /// Every topic, in walkthrough order: the quick start, the studio, making
    /// things, the library and the system pages.
    static let topics: [HelpTopic] =
        startTopics + makeTopics + libraryTopics + systemTopics
}
