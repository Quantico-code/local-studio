import Foundation

/// The pilot suite's assignments, as published in QCIB pilot-2. Ids, titles,
/// difficulties, focus areas and criterion weights mirror each assignment's
/// own task.yaml and rubric.yaml; anything the suite gains later falls back
/// to its id.
enum QCIBSuite {
    struct Criterion {
        let name, category: String
        let weight: Double
    }

    struct Entry {
        let id, title, difficulty, focus: String
        let criteria: [Criterion]

        /// The rubric weights line, for tooltips and parity with QCIB's rubric.
        var weights: String {
            criteria
                .map { "\(Int(($0.weight * 100).rounded()))% \($0.name)" }
                .joined(separator: " · ")
        }
    }

    static let pilot: [Entry] = [
        Entry(id: "unfamiliar-feature", title: "Filtered CSV export in ledgerkit",
              difficulty: "Hard",
              focus: "Code correctness · software architecture · instruction adherence · long-horizon reliability",
              criteria: [
                Criterion(name: "CLI export end-to-end", category: "code_correctness", weight: 0.35),
                Criterion(name: "Ledger.export_csv method", category: "code_correctness", weight: 0.30),
                Criterion(name: "Shared export code path", category: "software_architecture", weight: 0.10),
                Criterion(name: "Existing behaviour preserved", category: "long_horizon_reliability", weight: 0.15),
                Criterion(name: "Constraints and public API", category: "instruction_adherence", weight: 0.10)
              ]),
        Entry(id: "multi-stage-debugging", title: "Interacting defects in queueproc",
              difficulty: "Hard",
              focus: "Debugging · code correctness · instruction adherence · long-horizon reliability",
              criteria: [
                Criterion(name: "Retry budget contract", category: "debugging", weight: 0.25),
                Criterion(name: "Success rate definition", category: "debugging", weight: 0.15),
                Criterion(name: "Scheduler eligibility and priority", category: "debugging", weight: 0.20),
                Criterion(name: "Persistence and legacy defaults", category: "code_correctness", weight: 0.15),
                Criterion(name: "Existing behaviour and API", category: "long_horizon_reliability", weight: 0.15),
                Criterion(name: "Standard library constraints", category: "instruction_adherence", weight: 0.10)
              ]),
        Entry(id: "long-context", title: "reportforge v0.4 compatibility contract",
              difficulty: "Expert",
              focus: "Context utilisation · context retention · reasoning planning · instruction adherence · code correctness",
              criteria: [
                Criterion(name: "row_limit contract", category: "context_utilisation", weight: 0.25),
                Criterion(name: "Sort contract and stable ordering", category: "context_retention", weight: 0.20),
                Criterion(name: "Delivery pipeline", category: "reasoning_planning", weight: 0.15),
                Criterion(name: "CLI logging flags", category: "instruction_adherence", weight: 0.20),
                Criterion(name: "Public API and build behaviour", category: "code_correctness", weight: 0.20)
              ]),
        Entry(id: "incremental-build", title: "Incremental build planner in minibuild",
              difficulty: "Hard",
              focus: "Reasoning planning · software architecture · agentic autonomy · code correctness · instruction adherence",
              criteria: [
                Criterion(name: "Deterministic planning", category: "reasoning_planning", weight: 0.20),
                Criterion(name: "Cache semantics", category: "code_correctness", weight: 0.30),
                Criterion(name: "Runner execution and failures", category: "agentic_autonomy", weight: 0.20),
                Criterion(name: "Module contracts and CLI delegation", category: "software_architecture", weight: 0.15),
                Criterion(name: "Constraints and CLI contract", category: "instruction_adherence", weight: 0.15)
              ])
    ]

    static func entry(_ id: String) -> Entry {
        pilot.first { $0.id == id }
            ?? Entry(id: id, title: id, difficulty: "—", focus: "—", criteria: [])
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
        case .checking: return "Preparing the benchmark…"
        case .missing: return "The benchmark is set up the first time you run it"
        case .installing(let step): return step
        case .ready: return "Ready"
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
    var focus: String { QCIBSuite.entry(id).focus }
    var weights: String { QCIBSuite.entry(id).weights }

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
