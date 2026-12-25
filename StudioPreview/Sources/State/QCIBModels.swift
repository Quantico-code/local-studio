import Foundation

/// The pilot suite's three assignments, as published in QCIB v0.1.1. Ids and
/// difficulties come from the benchmark's own task files; anything the suite
/// gains later falls back to its id.
enum QCIBSuite {
    struct Entry {
        let id, title, difficulty, focus: String
    }

    static let pilot: [Entry] = [
        Entry(id: "unfamiliar-feature", title: "CSV export in ledgerkit",
              difficulty: "Medium", focus: "Code correctness · long-horizon reliability"),
        Entry(id: "multi-stage-debugging", title: "Three defects in queueproc",
              difficulty: "Medium", focus: "Debugging · code correctness"),
        Entry(id: "long-context", title: "v0.4 contract in reportforge",
              difficulty: "Hard", focus: "Context · instruction adherence")
    ]

    static func entry(_ id: String) -> Entry {
        pilot.first { $0.id == id }
            ?? Entry(id: id, title: id, difficulty: "—", focus: "—")
    }
}

enum QCIBPhase: String {
    case idle, preparing, running, scoring, finished, failed

    var title: String {
        switch self {
        case .idle: return "Ready"
        case .preparing: return "Starting the model"
        case .running: return "Assignments running"
        case .scoring: return "Scoring"
        case .finished: return "Finished"
        case .failed: return "Stopped"
        }
    }

    var isActive: Bool {
        switch self {
        case .preparing, .running, .scoring: return true
        case .idle, .finished, .failed: return false
        }
    }
}

enum QCIBInstallState: Equatable {
    case checking
    case missing
    case installing(String)
    case ready(String)
    case failed(String)

    var isReady: Bool {
        if case .ready = self { return true }
        return false
    }

    var isInstalling: Bool {
        if case .installing = self { return true }
        return false
    }

    var label: String {
        switch self {
        case .checking: return "Checking for the qcib command…"
        case .missing: return "QCIB is not installed yet"
        case .installing(let step): return step
        case .ready(let path): return "QCIB found · \(path)"
        case .failed(let detail): return detail
        }
    }
}

struct QCIBAssignment: Identifiable, Equatable {
    let id: String
    let repetition: Int
    var status: String
    var score: Double?
    var error: String?

    var title: String { QCIBSuite.entry(id).title }
    var difficulty: String { QCIBSuite.entry(id).difficulty }

    var isFinished: Bool { status == "completed" || status == "failed" }
}

struct QCIBCategory: Identifiable, Equatable {
    let name: String
    let score: Double
    let weight: Double

    var id: String { name }
}

/// The canonical report QCIB's `results --json` prints. Every number here comes
/// from the run's own session state; nothing is inferred in the app.
struct QCIBReport: Equatable {
    var sessionID = ""
    var model = ""
    var harness = ""
    var harnessVersion = ""
    var track = "a"
    var suite = ""
    var context = "default"
    var repetitions = 1
    var overall: Double?
    var categories: [QCIBCategory] = []
    var assignments: [QCIBAssignment] = []
    var hiddenPassed = 0
    var hiddenTotal = 0
    var runtimeSeconds = 0.0
    var isMock = false
    var suiteLabel = ""
    var partial = false

    var completed: Int { assignments.filter { $0.status == "completed" }.count }

    static func parse(_ data: Data) -> QCIBReport? {
        guard let object = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any] else { return nil }
        var report = QCIBReport()
        report.sessionID = object["session_id"] as? String ?? ""
        report.model = object["model"] as? String ?? ""
        report.harness = object["harness"] as? String ?? ""
        report.harnessVersion = object["harness_version"] as? String ?? ""
        report.track = object["track"] as? String ?? "a"
        report.suite = object["task_suite_version"] as? String ?? ""
        report.context = object["context"] as? String ?? "default"
        report.repetitions = object["repetitions"] as? Int ?? 1
        report.overall = (object["overall"] as? NSNumber)?.doubleValue
        report.isMock = object["is_mock_session"] as? Bool ?? false
        report.suiteLabel = object["suite_label"] as? String ?? ""
        report.partial = (object["status"] as? String) != "complete"

        if let hidden = object["hidden_tests"] as? [String: Any] {
            report.hiddenPassed = (hidden["passed"] as? NSNumber)?.intValue ?? 0
            report.hiddenTotal = (hidden["total"] as? NSNumber)?.intValue ?? 0
        }
        if let efficiency = object["efficiency"] as? [String: Any] {
            report.runtimeSeconds = (efficiency["runtime_seconds"] as? NSNumber)?.doubleValue ?? 0
        }
        let categories = object["categories"] as? [[String: Any]] ?? []
        report.categories = categories.compactMap { row in
            guard let name = row["category"] as? String else { return nil }
            return QCIBCategory(
                name: name,
                score: (row["score"] as? NSNumber)?.doubleValue ?? 0,
                weight: (row["weight"] as? NSNumber)?.doubleValue ?? 0
            )
        }
        let assignments = object["assignments"] as? [[String: Any]] ?? []
        report.assignments = assignments.compactMap { row in
            guard let id = row["assignment_id"] as? String else { return nil }
            return QCIBAssignment(
                id: id,
                repetition: row["repetition"] as? Int ?? 1,
                status: row["status"] as? String ?? "waiting",
                score: (row["overall"] as? NSNumber)?.doubleValue,
                error: row["error"] as? String
            )
        }
        return report
    }

    /// Reads a session's state.json, which QCIB writes after every stage, so the
    /// page can show real assignment progress before the final report exists.
    static func progress(_ data: Data) -> (report: QCIBReport, assignments: [QCIBAssignment])? {
        guard let object = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any],
              let rows = object["assignments"] as? [[String: Any]] else { return nil }
        var report = QCIBReport()
        report.sessionID = object["session_id"] as? String ?? ""
        report.model = object["model"] as? String ?? ""
        report.harness = object["harness"] as? String ?? ""
        report.track = object["track"] as? String ?? "a"
        report.repetitions = object["repetitions"] as? Int ?? 1
        let assignments = rows.compactMap { row -> QCIBAssignment? in
            guard let id = row["assignment_id"] as? String else { return nil }
            let result = row["result"] as? [String: Any]
            return QCIBAssignment(
                id: id,
                repetition: row["repetition"] as? Int ?? 1,
                status: row["status"] as? String ?? "waiting",
                score: (result?["overall"] as? NSNumber)?.doubleValue,
                error: row["error"] as? String
            )
        }
        report.assignments = assignments
        return (report, assignments)
    }
}
