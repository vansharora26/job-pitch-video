// mux2 video audio offsetSec fadeSec out
import AVFoundation
let a = CommandLine.arguments
let v = AVURLAsset(url: URL(fileURLWithPath: a[1])), au = AVURLAsset(url: URL(fileURLWithPath: a[2]))
let off = Double(a[3])!, fade = Double(a[4])!, out = URL(fileURLWithPath: a[5]); try? FileManager.default.removeItem(at: out)
let c = AVMutableComposition(); let dur = v.duration
let vt = c.addMutableTrack(withMediaType: .video, preferredTrackID: kCMPersistentTrackID_Invalid)!
try! vt.insertTimeRange(CMTimeRange(start: .zero, duration: dur), of: v.tracks(withMediaType: .video)[0], at: .zero)
let at = c.addMutableTrack(withMediaType: .audio, preferredTrackID: kCMPersistentTrackID_Invalid)!
let aTrack = au.tracks(withMediaType: .audio)[0]
let aDur = CMTimeSubtract(aTrack.timeRange.duration, CMTime(seconds: off, preferredTimescale: 44100))
try! at.insertTimeRange(CMTimeRange(start: CMTime(seconds: off, preferredTimescale: 44100), duration: CMTimeMinimum(dur, aDur)), of: aTrack, at: .zero)
let p = AVMutableAudioMixInputParameters(track: at)
p.setVolumeRamp(fromStartVolume: 0, toEndVolume: 1, timeRange: CMTimeRange(start: .zero, duration: CMTime(seconds: 0.08, preferredTimescale: 600)))
p.setVolumeRamp(fromStartVolume: 1, toEndVolume: 0, timeRange: CMTimeRange(start: dur - CMTime(seconds: fade, preferredTimescale: 600), duration: CMTime(seconds: fade, preferredTimescale: 600)))
let mix = AVMutableAudioMix(); mix.inputParameters = [p]
let ex = AVAssetExportSession(asset: c, presetName: AVAssetExportPresetHighestQuality)!
ex.outputURL = out; ex.outputFileType = .mp4; ex.audioMix = mix; ex.shouldOptimizeForNetworkUse = true
let s = DispatchSemaphore(value: 0); ex.exportAsynchronously { s.signal() }; s.wait()
print(ex.status == .completed ? "ok" : "fail")
