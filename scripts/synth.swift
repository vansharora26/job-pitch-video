// Beat-synced background track + sound effects, fully generated (no copyright issues).
// usage: synth out.wav totalSec outroSec dropSec mood(major|minor) cues.json
import Foundation

let sr = 44100.0
let total = Double(CommandLine.arguments.count > 2 ? CommandLine.arguments[2] : "37")!
let N = Int(total * sr)
var L = [Double](repeating: 0, count: N), R = [Double](repeating: 0, count: N)
let bpm = 120.0, beat = 60 / bpm, bar = beat * 4
let DROP = Double(CommandLine.arguments.count > 4 ? CommandLine.arguments[4] : "4")!, OUTRO = Double(CommandLine.arguments.count > 3 ? CommandLine.arguments[3] : "32")!
func mtof(_ m: Double) -> Double { 440 * pow(2, (m - 69) / 12) }
var seed: UInt64 = 0x9E3779B97F4A7C15
func noise() -> Double { seed ^= seed << 13; seed ^= seed >> 7; seed ^= seed << 17; return Double(seed % 2_000_000) / 1_000_000 - 1 }
func coef(_ f: Double) -> Double { 1 - exp(-2 * .pi * min(f, sr * 0.45) / sr) }

// chords per bar (midi): Am F C G
let MOOD = CommandLine.arguments.count > 5 ? CommandLine.arguments[5] : "major"
let chords: [[Double]] = MOOD == "minor" ? [[57, 60, 64], [53, 57, 60], [48, 52, 55], [55, 59, 62]] : [[48, 52, 55], [55, 59, 62], [57, 60, 64], [53, 57, 60]]
let roots: [Double] = MOOD == "minor" ? [33, 29, 36, 31] : [36, 31, 33, 29]
func chordAt(_ t: Double) -> Int { Int(floor(t / bar)) % 4 }

// sidechain envelope from kicks (0..1 gain)
func duck(_ t: Double) -> Double {
    guard t >= DROP && t < OUTRO else { return 1 }
    let ph = (t - DROP).truncatingRemainder(dividingBy: beat)
    return 1 - 0.55 * exp(-ph / 0.09)
}
func add(_ i: Int, _ l: Double, _ r: Double) { if i >= 0 && i < N { L[i] += l; R[i] += r } }

// ---- Pad: detuned saws, lowpass, swells ----
do {
    var phases = [Double](repeating: 0, count: 18)
    var lp1 = [0.0, 0.0], lp2 = [0.0, 0.0]
    for i in 0..<N {
        let t = Double(i) / sr
        let ch = chords[chordAt(t)]
        var s = [0.0, 0.0]
        var k = 0
        for n in ch {
            for d in [-0.11, 0.0, 0.12] {
                for side in 0..<2 {
                    let f = mtof(n + 12 + d + (side == 0 ? -0.03 : 0.03))
                    phases[k] += f / sr; if phases[k] >= 1 { phases[k] -= 1 }
                    s[side] += 2 * phases[k] - 1
                    k += 1
                }
            }
        }
        // cutoff opens over the intro, stays warm
        let cut = t < DROP ? 300 + 1500 * pow(t / DROP, 2) : (t < OUTRO ? 1700 : 1700 - 900 * min(1, (t - OUTRO) / 5))
        let a = coef(cut)
        var env = min(1, t / 1.5)
        if t > total - 3 { env *= max(0, (total - t) / 3) }
        let g = 0.022 * env * (0.6 + 0.4 * duck(t))
        for side in 0..<2 {
            lp1[side] += a * (s[side] - lp1[side]); lp2[side] += a * (lp1[side] - lp2[side])
        }
        L[i] += lp2[0] * g; R[i] += lp2[1] * g
    }
}

// ---- Arp pluck: 16ths through chord tones ----
do {
    let step = beat / 4
    let pattern = [0, 1, 2, 3, 2, 1, 0, 2, 1, 2, 3, 4, 3, 2, 1, 2]
    var n = 0
    while Double(n) * step < total - 1 {
        let t0 = Double(n) * step
        let ch = chords[chordAt(t0)]
        let tones = ch + [ch[0] + 12, ch[1] + 12]
        let note = tones[pattern[n % 16]] + 12
        let f = mtof(note)
        let dur = 0.22, len = Int(dur * sr), st = Int(t0 * sr)
        let vel = (n % 4 == 0 ? 1.0 : 0.75)
        // brightness: filtered in intro, open after drop, darker in outro
        let bright = t0 < DROP ? 0.25 + 0.5 * t0 / DROP : (t0 < OUTRO ? 1.0 : 0.45)
        var ph = 0.0, ph2 = 0.0, y1 = 0.0, y2 = 0.0
        let pan = 0.5 + 0.35 * sin(Double(n) * 0.7)
        for j in 0..<len {
            let tt = Double(j) / sr
            ph += f / sr; if ph >= 1 { ph -= 1 }
            ph2 += f * 1.005 / sr; if ph2 >= 1 { ph2 -= 1 }
            let raw = (2 * ph - 1) * 0.6 + (ph2 < 0.5 ? 1 : -1) * 0.4
            let cut = (400 + 5000 * bright * exp(-tt / 0.05))
            let a = coef(cut)
            y1 += a * (raw - y1); y2 += a * (y1 - y2)
            let env = (1 - exp(-tt / 0.002)) * exp(-tt / 0.09)
            var fade = 1.0
            if t0 > total - 4 { fade = max(0, (total - t0 - 1) / 3) }
            let v = y2 * env * 0.085 * vel * fade * duck(t0 + tt)
            add(st + j, v * (1 - pan) * 1.4, v * pan * 1.4)
            // simple dotted-eighth echo
            let e = st + j + Int(beat * 0.75 * sr)
            add(e, v * pan * 0.45, v * (1 - pan) * 0.45)
        }
        n += 1
    }
}

// ---- Bass: root on 8ths, after the drop ----
do {
    let step = beat / 2
    var n = 0
    while DROP + Double(n) * step < OUTRO {
        let t0 = DROP + Double(n) * step
        let f = mtof(roots[chordAt(t0)] + 12)
        let len = Int(step * 0.92 * sr), st = Int(t0 * sr)
        var ph = 0.0, y = 0.0
        for j in 0..<len {
            let tt = Double(j) / sr
            ph += f / sr; if ph >= 1 { ph -= 1 }
            let raw = sin(2 * .pi * ph) * 0.8 + (2 * ph - 1) * 0.35
            y += coef(380) * (raw - y)
            let env = (1 - exp(-tt / 0.004)) * (j > len - 400 ? Double(len - j) / 400 : 1)
            let v = y * env * 0.20 * duck(t0 + tt)
            add(st + j, v, v)
        }
        n += 1
    }
}

// ---- Drums ----
func kick(_ t0: Double, _ amp: Double, _ decay: Double = 0.32) {
    let st = Int(t0 * sr), len = Int(0.6 * sr)
    var ph = 0.0
    for j in 0..<len {
        let tt = Double(j) / sr
        let f = 45 + 110 * exp(-tt / 0.035)
        ph += f / sr
        let v = sin(2 * .pi * ph) * exp(-tt / decay) * amp + (tt < 0.004 ? noise() * 0.25 * amp : 0)
        add(st + j, v, v)
    }
}
func clap(_ t0: Double, _ amp: Double) {
    let st = Int(t0 * sr), len = Int(0.25 * sr)
    var bp = 0.0, lp = 0.0
    for j in 0..<len {
        let tt = Double(j) / sr
        let n = noise()
        lp += coef(2400) * (n - lp); bp = lp - bp * 0.0
        let hp = n - lp
        let burst = tt < 0.03 ? (0.6 + 0.4 * cos(tt / 0.01 * 2 * .pi)) : 1
        let env = exp(-tt / 0.07) * burst
        let v = (hp * 0.6 + lp * 0.4) * env * amp
        add(st + j, v * 0.9, v)
    }
}
func hat(_ t0: Double, _ amp: Double, _ pan: Double) {
    let st = Int(t0 * sr), len = Int(0.08 * sr)
    var lp = 0.0
    for j in 0..<len {
        let tt = Double(j) / sr
        let n = noise(); lp += coef(7000) * (n - lp)
        let v = (n - lp) * exp(-tt / 0.022) * amp
        add(st + j, v * (1 - pan), v * pan)
    }
}
func swell(_ tEnd: Double, _ len: Double, _ amp: Double) { // noise riser ending at tEnd
    let st = Int((tEnd - len) * sr), n = Int(len * sr)
    var lp = 0.0
    for j in 0..<n {
        let x = Double(j) / Double(n)
        lp += coef(400 + 7000 * x * x) * (noise() - lp)
        let v = lp * pow(x, 2.2) * amp
        add(st + j, v, v * 0.95)
    }
}
func crash(_ t0: Double, _ amp: Double) {
    let st = Int(t0 * sr), n = Int(2.2 * sr)
    var lp = 0.0
    for j in 0..<n {
        let tt = Double(j) / sr
        let x = noise(); lp += coef(3500) * (x - lp)
        let v = (x - lp) * exp(-tt / 0.6) * amp
        add(st + j, v * (0.8 + 0.2 * sin(tt * 9)), v * (0.8 + 0.2 * cos(tt * 9)))
    }
}
func boom(_ t0: Double) { // outro impact
    kick(t0, 0.95, 0.9)
    let st = Int(t0 * sr), n = Int(3.5 * sr)
    var ph = 0.0
    for j in 0..<n {
        let tt = Double(j) / sr
        ph += 38 / sr
        let v = sin(2 * .pi * ph) * exp(-tt / 1.2) * 0.35
        add(st + j, v, v)
    }
}

var t = DROP
var b = 0
while t < OUTRO - 0.001 {
    let inBar = b % 4
    kick(t, 0.85)
    if inBar == 1 || inBar == 3 { clap(t, 0.32) }
    hat(t + beat / 2, 0.16, 0.62)
    if b % 2 == 1 { hat(t + beat * 0.75, 0.07, 0.38) }
    t += beat; b += 1
}
// light ticks in the intro (beats 2–4 of bar 2)
for k in 4..<8 { hat(Double(k) * beat, 0.05 + 0.02 * Double(k - 4), 0.5) }
swell(DROP, 1.8, 0.22)
crash(DROP, 0.17)
// a small lift into each new chapter (every 2 bars)
var c = DROP + 2 * bar
while c < OUTRO - 0.1 { swell(c, 0.7, 0.08); c += 2 * bar }
swell(OUTRO, 2.0, 0.24)
boom(OUTRO)
crash(OUTRO, 0.2)


// ---- SFX: taps, notification dings, delivered chime ----
func tone(_ t0: Double, _ f: Double, _ amp: Double, _ dec: Double, _ pan: Double = 0.5) {
    let st = Int(t0 * sr), n = Int(dec * 5 * sr)
    for j in 0..<n { let tt = Double(j) / sr
        let v = (sin(2 * .pi * f * tt) + 0.3 * sin(2 * .pi * f * 2 * tt)) * exp(-tt / dec) * (1 - exp(-tt / 0.002)) * amp
        add(st + j, v * (1 - pan) * 2, v * pan * 2) }
}
func tap(_ t0: Double) { tone(t0, 1800, 0.10, 0.012); tone(t0, 900, 0.08, 0.02) }
func ding(_ t0: Double) { tone(t0, mtof(88), 0.07, 0.18, 0.4); tone(t0 + 0.09, mtof(95), 0.07, 0.28, 0.6) }
func chime(_ t0: Double) { for (i, m) in [84.0, 88.0, 91.0, 96.0].enumerated() { tone(t0 + Double(i) * 0.07, mtof(m), 0.06, 0.3, 0.3 + 0.13 * Double(i)) } }
func coin(_ t0: Double) { tone(t0, mtof(95), 0.08, 0.05, 0.55); tone(t0 + 0.07, mtof(100), 0.08, 0.22, 0.6) }
func ping(_ t0: Double, _ p: Double = 0.5) { tone(t0, mtof(86), 0.04, 0.05, p); tone(t0 + 0.05, mtof(93), 0.03, 0.1, p) }
func alarm(_ t0: Double) { for k in 0..<3 { tone(t0 + Double(k) * 0.22, 330, 0.05, 0.08); tone(t0 + Double(k) * 0.22, 349, 0.04, 0.08) } }
func stamp(_ t0: Double) { kick(t0, 0.7, 0.25); tone(t0, 180, 0.05, 0.05) }
func typing(_ t0: Double, _ dur: Double) { var x = t0; while x < t0 + dur { tone(x, 2600, 0.03, 0.008); x += 0.065 } }
func rise(_ t0: Double, _ n: Int, _ gap: Double) { for k in 0..<n { tone(t0 + Double(k) * gap, mtof(72 + Double(k)), 0.035, 0.06) } }
// ---- cues from JSON: [{"t":1.2,"sfx":"kick"}, {"t":4,"sfx":"typing","dur":1.5}, ...]
if CommandLine.arguments.count > 6, let d = FileManager.default.contents(atPath: CommandLine.arguments[6]),
   let arr = try? JSONSerialization.jsonObject(with: d) as? [[String: Any]] {
    for c in arr {
        let t0 = (c["t"] as? Double) ?? Double((c["t"] as? Int) ?? 0)
        let amp = (c["amp"] as? Double) ?? 1
        switch (c["sfx"] as? String) ?? "" {
        case "kick": kick(t0, 0.7 * amp, 0.35)
        case "boom": boom(t0)
        case "crash": crash(t0, 0.12 * amp)
        case "swell": swell(t0, (c["dur"] as? Double) ?? 0.8, 0.1 * amp)
        case "tap": tap(t0)
        case "ding": ding(t0)
        case "chime": chime(t0)
        case "ping": ping(t0)
        case "coin": coin(t0)
        case "alarm": alarm(t0)
        case "stamp": stamp(t0)
        case "typing": typing(t0, (c["dur"] as? Double) ?? 1)
        case "rise": rise(t0, (c["n"] as? Int) ?? 8, (c["gap"] as? Double) ?? 0.2)
        case "hit": swell(t0, 0.8, 0.12 * amp); kick(t0, 0.8 * amp, 0.5); crash(t0, 0.1 * amp)
        default: print("unknown sfx", c)
        }
    }
}
// ---- master: soft clip, normalize, fades ----
var peak = 0.0
for i in 0..<N {
    let t = Double(i) / sr
    var g = 1.0
    if t < 0.05 { g = t / 0.05 }
    if t > total - 1.2 { g *= max(0, (total - t) / 1.2) }
    L[i] = tanh(L[i] * 1.25) * g; R[i] = tanh(R[i] * 1.25) * g
    peak = max(peak, abs(L[i]), abs(R[i]))
}
let norm = 0.89 / peak
var data = Data()
func w32(_ v: UInt32) { var x = v.littleEndian; data.append(Data(bytes: &x, count: 4)) }
func w16(_ v: UInt16) { var x = v.littleEndian; data.append(Data(bytes: &x, count: 2)) }
data.append("RIFF".data(using: .ascii)!); w32(UInt32(36 + N * 4)); data.append("WAVEfmt ".data(using: .ascii)!)
w32(16); w16(1); w16(2); w32(44100); w32(44100 * 4); w16(4); w16(16)
data.append("data".data(using: .ascii)!); w32(UInt32(N * 4))
for i in 0..<N {
    w16(UInt16(bitPattern: Int16(max(-1, min(1, L[i] * norm)) * 32767)))
    w16(UInt16(bitPattern: Int16(max(-1, min(1, R[i] * norm)) * 32767)))
}
try! data.write(to: URL(fileURLWithPath: CommandLine.arguments[1]))
print("wrote", total, "s, peak", peak)
