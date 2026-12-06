import CoreGraphics
import Foundation

public final class TurkishSwipeDecoder {
    private static let sampleCount = 24

    // Maps each lowercase Turkish character (UTF-32 scalar) to its center in keyGridContainer coordinates
    private var keyCenters: [UnicodeScalar: CGPoint] = [:]
    private var asciiKeyList: [(foldedByte: UInt8, scalar: UnicodeScalar, center: CGPoint)] = []
    private var keyPitch: CGFloat = 32.0

    public init() {}

    public func updateKeyLayout(_ map: [String: CGPoint], pitch: CGFloat) {
        var centers: [UnicodeScalar: CGPoint] = [:]
        var list: [(UInt8, UnicodeScalar, CGPoint)] = []
        centers.reserveCapacity(36)
        list.reserveCapacity(36)

        for (rawKey, pt) in map {
            let low = ShadowKeyText.lower(rawKey)
            guard let sc = low.unicodeScalars.first else { continue }
            centers[sc] = pt
            if let fByte = TurkishPredictor.foldASCII(low).utf8.first {
                list.append((fByte, sc, pt))
            }
        }
        // Circumflex vowels fall back to their base Turkish Q key positions
        if let a = centers["a"] { centers["â"] = a }
        if let i = centers["i"] { centers["î"] = i }
        if let u = centers["u"] { centers["û"] = u }

        self.keyCenters = centers
        self.asciiKeyList = list
        self.keyPitch = max(20, pitch)
    }

    public func decode(
        rawPath: [CGPoint],
        predictor: TurkishPredictor,
        capitalize: Bool,
        allCaps: Bool
    ) -> [String] {
        guard rawPath.count >= 3, !keyCenters.isEmpty else { return [] }

        let cleanedPath = Self.filterMinimumStep(rawPath, minStep: 4.0)
        guard cleanedPath.count >= 2 else { return [] }

        let userTotalLen = Self.polylineLength(cleanedPath)
        guard userTotalLen >= keyPitch * 0.75 else { return [] }

        let userSampled = Self.resample(cleanedPath, count: Self.sampleCount)
        let startPt = cleanedPath.first!
        let endPt = cleanedPath.last!

        // Identify plausible start & end keys within radius ~1.45 * pitch
        let startRadius = keyPitch * 1.35
        let endRadius = keyPitch * 1.55

        let sortedStart = asciiKeyList
            .map { (item: $0, dist: hypot($0.center.x - startPt.x, $0.center.y - startPt.y)) }
            .sorted { $0.dist < $1.dist }
        let sortedEnd = asciiKeyList
            .map { (item: $0, dist: hypot($0.center.x - endPt.x, $0.center.y - endPt.y)) }
            .sorted { $0.dist < $1.dist }

        var startBytes: [UInt8] = []
        for s in sortedStart.prefix(3) where s.dist <= startRadius || startBytes.isEmpty {
            if !startBytes.contains(s.item.foldedByte) {
                startBytes.append(s.item.foldedByte)
            }
        }

        var endByteSet = Set<UInt8>()
        for e in sortedEnd.prefix(4) where e.dist <= endRadius || endByteSet.isEmpty {
            endByteSet.insert(e.item.foldedByte)
        }

        struct ScoredCandidate {
            let word: String
            let score: CGFloat
        }

        var best: [ScoredCandidate] = []
        best.reserveCapacity(8)
        let invPitch = 1.0 / keyPitch

        func considerWord(scalars: [UnicodeScalar], wordString: String?, utf8Ptr: UnsafePointer<UInt8>?, byteLen: Int, freqCost: CGFloat) {
            // Collapse consecutive identical keys ("teşekkür" -> k once, "hallediyorum" -> l once)
            var waypoints: [CGPoint] = []
            waypoints.reserveCapacity(scalars.count)
            var prevScalar: UnicodeScalar?
            for sc in scalars {
                if sc == prevScalar { continue }
                guard let pt = keyCenters[sc] else { return }
                waypoints.append(pt)
                prevScalar = sc
            }
            guard !waypoints.isEmpty else { return }

            // Quick endpoint distance rejection before resampling
            let startErr = hypot(waypoints.first!.x - startPt.x, waypoints.first!.y - startPt.y) * invPitch
            if startErr > 1.55 { return }
            let endErr = hypot(waypoints.last!.x - endPt.x, waypoints.last!.y - endPt.y) * invPitch
            if endErr > 1.75 { return }

            let idealLen = Self.polylineLength(waypoints)
            // Reject huge path-length mismatches early (e.g. 2-letter "ma" vs 7-letter "merhaba")
            let lenDiffRatio = abs(userTotalLen - idealLen) / max(keyPitch * 2.0, max(userTotalLen, idealLen))
            if lenDiffRatio > 0.58 { return }

            let templateSampled = Self.resample(waypoints, count: Self.sampleCount)

            // 1. Normalized 24-point SHARK² shape distance
            var shapeSum: CGFloat = 0
            for idx in 0..<Self.sampleCount {
                let dx = userSampled[idx].x - templateSampled[idx].x
                let dy = userSampled[idx].y - templateSampled[idx].y
                shapeSum += hypot(dx, dy)
            }
            let shapeScore = (shapeSum / CGFloat(Self.sampleCount)) * invPitch

            // Prune early if shape alone already loses to our 4th-best candidate
            if best.count >= 4, shapeScore > best[best.count - 1].score { return }

            // 2. Bidirectional coverage: candidate keys near user trace AND user trace excursions near candidate template
            var maxWaypointMiss: CGFloat = 0
            var sumWaypointMiss: CGFloat = 0
            for wp in waypoints {
                var minD = CGFloat.greatestFiniteMagnitude
                for up in userSampled {
                    let d = hypot(wp.x - up.x, wp.y - up.y)
                    if d < minD { minD = d }
                }
                let normD = minD * invPitch
                sumWaypointMiss += normD
                if normD > maxWaypointMiss { maxWaypointMiss = normD }
            }
            let meanWaypointMiss = sumWaypointMiss / CGFloat(waypoints.count)

            var maxUserExcursion: CGFloat = 0
            for up in userSampled {
                var minD = CGFloat.greatestFiniteMagnitude
                for tp in templateSampled {
                    let d = hypot(up.x - tp.x, up.y - tp.y)
                    if d < minD { minD = d }
                }
                let normEx = minD * invPitch
                if normEx > maxUserExcursion { maxUserExcursion = normEx }
            }

            let totalScore = shapeScore * 1.00
                + meanWaypointMiss * 0.50
                + maxWaypointMiss * 0.28
                + maxUserExcursion * 0.35
                + startErr * 0.25
                + endErr * 0.25
                + lenDiffRatio * 0.60
                + freqCost

            if best.count < 5 || totalScore < best[best.count - 1].score {
                let resolvedWord: String
                if let w = wordString {
                    resolvedWord = w
                } else if let ptr = utf8Ptr,
                          let decoded = String(bytes: UnsafeBufferPointer(start: ptr, count: byteLen), encoding: .utf8) {
                    resolvedWord = decoded
                } else {
                    return
                }

                if let existingIdx = best.firstIndex(where: { $0.word == resolvedWord }) {
                    if totalScore < best[existingIdx].score {
                        best[existingIdx] = ScoredCandidate(word: resolvedWord, score: totalScore)
                        best.sort { $0.score < $1.score }
                    }
                    return
                }

                best.append(ScoredCandidate(word: resolvedWord, score: totalScore))
                best.sort { $0.score < $1.score }
                if best.count > 5 { best.removeLast() }
            }
        }

        // 1. Score personal learned words first (strong user preference bonus)
        for (userWord, count) in predictor.personalUnigramsSnapshot where userWord.count >= 2 {
            guard let fFirst = TurkishPredictor.foldASCII(String(userWord.prefix(1))).utf8.first,
                  let fLast = TurkishPredictor.foldASCII(String(userWord.suffix(1))).utf8.first,
                  startBytes.contains(fFirst),
                  endByteSet.contains(fLast) else { continue }
            let scalars = Array(userWord.unicodeScalars)
            let bonus: CGFloat = max(0.0, 0.12 - CGFloat(min(count, 10)) * 0.012)
            considerWord(scalars: scalars, wordString: userWord, utf8Ptr: nil, byteLen: 0, freqCost: bonus)
        }

        // 2. Stream frequency-ranked 277,000-word corpus directly over UTF-8 bytes (zero String allocation for non-winners!)
        var scalarScratch: [UnicodeScalar] = []
        scalarScratch.reserveCapacity(24)

        predictor.internalCorpus.enumerateSwipeCandidates(
            startFoldedBytes: startBytes,
            endFoldedSet: endByteSet,
            maxRankPerStart: 4200
        ) { ptr, len, rankIdx in
            guard Self.decodeUTF8Scalars(ptr: ptr, len: len, into: &scalarScratch),
                  scalarScratch.count >= 2 else { return }
            // Smooth logarithmic frequency prior: rank 0 -> +0.04, rank 500 -> +0.26, rank 2500 -> +0.36
            let freqPenalty = CGFloat(log1p(Double(rankIdx))) * 0.045
            considerWord(scalars: scalarScratch, wordString: nil, utf8Ptr: ptr, byteLen: len, freqCost: freqPenalty)
        }

        return best.prefix(3).map { cand in
            Self.formatCase(cand.word, capitalize: capitalize, allCaps: allCaps)
        }
    }

    // MARK: - Fast Geometry & UTF-8 Scalar Helpers

    private static func filterMinimumStep(_ pts: [CGPoint], minStep: CGFloat) -> [CGPoint] {
        guard let first = pts.first else { return [] }
        var out = [first]
        out.reserveCapacity(pts.count)
        for i in 1..<pts.count {
            let p = pts[i]
            let prev = out.last!
            if hypot(p.x - prev.x, p.y - prev.y) >= minStep || i == pts.count - 1 {
                out.append(p)
            }
        }
        return out
    }

    private static func polylineLength(_ pts: [CGPoint]) -> CGFloat {
        guard pts.count >= 2 else { return 0 }
        var total: CGFloat = 0
        for i in 1..<pts.count {
            total += hypot(pts[i].x - pts[i - 1].x, pts[i].y - pts[i - 1].y)
        }
        return total
    }

    private static func resample(_ pts: [CGPoint], count: Int) -> [CGPoint] {
        guard let first = pts.first else { return [] }
        if pts.count == 1 { return Array(repeating: first, count: count) }
        let totalLen = polylineLength(pts)
        if totalLen < 0.001 { return Array(repeating: first, count: count) }

        let step = totalLen / CGFloat(count - 1)
        var out: [CGPoint] = [first]
        out.reserveCapacity(count)

        var accumulated: CGFloat = 0
        var segIdx = 0
        var segStart = pts[0]

        while out.count < count - 1 && segIdx < pts.count - 1 {
            let segEnd = pts[segIdx + 1]
            let segLen = hypot(segEnd.x - segStart.x, segEnd.y - segStart.y)
            if accumulated + segLen >= step && segLen > 0.0001 {
                let t = (step - accumulated) / segLen
                let nx = segStart.x + t * (segEnd.x - segStart.x)
                let ny = segStart.y + t * (segEnd.y - segStart.y)
                let interp = CGPoint(x: nx, y: ny)
                out.append(interp)
                segStart = interp
                accumulated = 0
            } else {
                accumulated += segLen
                segIdx += 1
                if segIdx < pts.count {
                    segStart = pts[segIdx]
                }
            }
        }

        while out.count < count {
            out.append(pts.last!)
        }
        return out
    }

    @inline(__always)
    private static func decodeUTF8Scalars(ptr: UnsafePointer<UInt8>, len: Int, into out: inout [UnicodeScalar]) -> Bool {
        out.removeAll(keepingCapacity: true)
        var i = 0
        while i < len {
            let b0 = ptr[i]
            if b0 < 0x80 {
                out.append(UnicodeScalar(b0))
                i += 1
            } else if (b0 & 0xE0) == 0xC0, i + 1 < len {
                let b1 = ptr[i + 1]
                let v = (UInt32(b0 & 0x1F) << 6) | UInt32(b1 & 0x3F)
                guard let sc = UnicodeScalar(v) else { return false }
                out.append(sc)
                i += 2
            } else {
                return false
            }
        }
        return true
    }

    private static func formatCase(_ word: String, capitalize: Bool, allCaps: Bool) -> String {
        guard !word.isEmpty else { return word }
        if allCaps { return ShadowKeyText.upper(word) }
        if capitalize {
            let first = String(word.prefix(1))
            let rest = String(word.dropFirst())
            return ShadowKeyText.upper(first) + rest
        }
        return word
    }
}
