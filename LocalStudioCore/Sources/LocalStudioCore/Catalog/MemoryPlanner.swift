import Foundation

/// Pure fit arithmetic for a model variant on one Mac. The planner never starts or
/// loads anything; it turns measured/vendor numbers into a conservative answer and
/// explains every term. A measured value is preferred over an estimate, and an
/// unknown value stays unknown rather than becoming a guess.
public enum MemoryPlanner {
    public static let defaultReserveBytes: UInt64 = 4 * 1_024 * 1_024 * 1_024

    public struct Request: Sendable, Equatable {
        public var variant: ModelVariant
        public var hardware: HardwareSnapshot
        public var contextTokens: Int
        public var concurrentSequences: Int
        public var reserveBytes: UInt64
        /// A user's total-memory cap (the 56 GB budget case), not a GPU-limit
        /// override. Nil uses the Mac's RAM minus reserve.
        public var memoryBudgetBytes: UInt64?

        public init(
            variant: ModelVariant,
            hardware: HardwareSnapshot,
            contextTokens: Int,
            concurrentSequences: Int = 1,
            reserveBytes: UInt64 = MemoryPlanner.defaultReserveBytes,
            memoryBudgetBytes: UInt64? = nil
        ) {
            self.variant = variant
            self.hardware = hardware
            self.contextTokens = contextTokens
            self.concurrentSequences = max(1, concurrentSequences)
            self.reserveBytes = reserveBytes
            self.memoryBudgetBytes = memoryBudgetBytes
        }
    }

    public enum Status: String, Sendable {
        case runsGreat
        case tight
        case runsFromSSD
        case needsRaisedLimit
        case wontFit
        case engineUnavailable

        public var title: String {
            switch self {
            case .runsGreat: return "Runs great"
            case .tight: return "Tight"
            case .runsFromSSD: return "Runs from SSD"
            case .needsRaisedLimit: return "Needs raised GPU limit"
            case .wontFit: return "Won't fit"
            case .engineUnavailable: return "Engine unavailable"
            }
        }
    }

    public struct Result: Sendable, Equatable {
        public var status: Status
        public var residentBytes: UInt64
        public var contextBytes: UInt64
        public var ssdBytes: UInt64
        public var capacityBytes: UInt64
        public var currentGPULimitBytes: UInt64
        public var headroomBytes: Int64
        public var usesSSD: Bool
        public var needsRaisedLimit: Bool
        public var explanations: [String]
        public var measuredContext: Int?

        public var headroomDisplay: String {
            if headroomBytes >= 0 {
                return "\(ByteFormatting.string(bytes: UInt64(headroomBytes))) headroom"
            }
            return "\(ByteFormatting.string(bytes: UInt64(-headroomBytes))) over"
        }

        public var residentDisplay: String { ByteFormatting.string(bytes: residentBytes) }
        public var contextDisplay: String { ByteFormatting.string(bytes: contextBytes) }
        public var ssdDisplay: String? {
            usesSSD ? ByteFormatting.string(bytes: ssdBytes) : nil
        }
    }

    public static func plan(_ request: Request) -> Result {
        let variant = request.variant
        let context = max(0, request.contextTokens)
        let contextWindow = variant.contextWindow ?? 0

        let baseResident = variant.residentBytes ?? variant.bytes
        let measuredContext = variant.measuredAtContext
        let extraContextTokens: Int
        if let measuredContext, context > measuredContext {
            extraContextTokens = context - measuredContext
        } else {
            extraContextTokens = 0
        }

        let perToken = variant.kvBytesPerToken ?? 0
        let contextBytes = multiply(perToken, UInt64(extraContextTokens))
        let perSequence = add(baseResident, contextBytes)
        let resident = multiply(perSequence, UInt64(request.concurrentSequences))
        let ssd = variant.ssdBytes ?? 0

        let total = request.hardware.totalMemoryBytes
        let reserve = min(request.reserveBytes, total / 2)
        let ramCapacity = total > reserve ? total - reserve : 0
        let capacity = min(request.memoryBudgetBytes ?? ramCapacity, ramCapacity)
        let currentLimit = effectiveGPULimit(for: request.hardware, total: total, reserve: reserve)

        var explanations: [String] = []
        explanations.append(
            "\(ByteFormatting.string(bytes: baseResident)) resident at "
                + "\(measuredContext.map { formatTokens($0) } ?? "the recorded context")"
        )
        if contextBytes > 0 {
            explanations.append(
                "\(ByteFormatting.string(bytes: contextBytes)) extra for "
                    + "\(formatTokens(extraContextTokens)) tokens at "
                    + "\(ByteFormatting.string(bytes: perToken))/token"
            )
        }
        if request.concurrentSequences > 1 {
            explanations.append("\(request.concurrentSequences) concurrent sequences")
        }
        if ssd > 0 {
            explanations.append("\(ByteFormatting.string(bytes: ssd)) stays on SSD and is not counted as resident")
        }
        if contextWindow > 0, context > contextWindow {
            explanations.append("Context exceeds the variant's \(formatTokens(contextWindow)) window")
        }

        if variant.engines.isEmpty {
            explanations.append("No engine is recorded for this variant")
            return result(
                status: .engineUnavailable,
                resident: resident,
                context: contextBytes,
                ssd: ssd,
                capacity: capacity,
                limit: currentLimit,
                measuredContext: measuredContext,
                explanations: explanations
            )
        }

        if resident > capacity {
            explanations.append(
                "Needs \(ByteFormatting.string(bytes: resident)) resident; "
                    + "\(ByteFormatting.string(bytes: capacity)) is available after reserve"
            )
            return result(
                status: .wontFit,
                resident: resident,
                context: contextBytes,
                ssd: ssd,
                capacity: capacity,
                limit: currentLimit,
                measuredContext: measuredContext,
                explanations: explanations
            )
        }

        let headroom = Int64(capacity) - Int64(resident)
        let needsRaised = resident > currentLimit
        if needsRaised {
            explanations.append(
                "The current GPU limit is \(ByteFormatting.string(bytes: currentLimit)); "
                    + "raise it before loading"
            )
        }

        let status: Status
        if needsRaised {
            status = .needsRaisedLimit
        } else if ssd > 0 {
            status = .runsFromSSD
        } else if isTight(headroom: headroom, capacity: capacity) {
            status = .tight
        } else {
            status = .runsGreat
        }

        return result(
            status: status,
            resident: resident,
            context: contextBytes,
            ssd: ssd,
            capacity: capacity,
            limit: currentLimit,
            measuredContext: measuredContext,
            explanations: explanations
        )
    }

    /// The current usable GPU ceiling. It is the explicit wired limit when one is
    /// set, otherwise Metal's recommended working set, otherwise 75% of RAM. This is
    /// deliberately labelled as a current limit: a fit can be possible only after the
    /// user raises it (M5).
    public static func effectiveGPULimit(
        for hardware: HardwareSnapshot,
        total: UInt64,
        reserve: UInt64
    ) -> UInt64 {
        if let wired = hardware.gpuWiredLimitBytes, wired > 0 {
            return min(wired, total)
        }
        if let recommended = hardware.metalRecommendedWorkingSetBytes, recommended > 0 {
            return min(recommended, total)
        }
        return total > reserve ? (total - reserve) * 3 / 4 : total / 2
    }

    private static func result(
        status: Status,
        resident: UInt64,
        context: UInt64,
        ssd: UInt64,
        capacity: UInt64,
        limit: UInt64,
        measuredContext: Int?,
        explanations: [String]
    ) -> Result {
        Result(
            status: status,
            residentBytes: resident,
            contextBytes: context,
            ssdBytes: ssd,
            capacityBytes: capacity,
            currentGPULimitBytes: limit,
            headroomBytes: Int64(capacity) - Int64(resident),
            usesSSD: ssd > 0,
            needsRaisedLimit: resident > limit,
            explanations: explanations,
            measuredContext: measuredContext
        )
    }

    private static func isTight(headroom: Int64, capacity: UInt64) -> Bool {
        guard capacity > 0, headroom >= 0 else { return true }
        return Double(headroom) / Double(capacity) < 0.12
    }

    private static func add(_ lhs: UInt64, _ rhs: UInt64) -> UInt64 {
        let (value, overflow) = lhs.addingReportingOverflow(rhs)
        return overflow ? UInt64.max : value
    }

    private static func multiply(_ lhs: UInt64, _ rhs: UInt64) -> UInt64 {
        let (value, overflow) = lhs.multipliedReportingOverflow(by: rhs)
        return overflow ? UInt64.max : value
    }

    private static func formatTokens(_ count: Int) -> String {
        if count >= 1_000_000 {
            return String(format: "%.1fM", Double(count) / 1_000_000)
        }
        if count >= 1_000 {
            return "\(count / 1_000)K"
        }
        return "\(count)"
    }
}
