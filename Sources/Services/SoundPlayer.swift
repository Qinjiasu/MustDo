import AVFoundation
import Foundation

/// 应用内的两种提示音：盖章「咚」与连环提醒「叮叮叮」。
///
/// 声音文件由 Mini-App 的合成公式生成（`stamp.wav` / `alert.wav`），随 App 打包。
@MainActor
final class SoundPlayer {
    static let shared = SoundPlayer()

    enum Clip: String {
        case stamp
        case alert
    }

    private var players: [String: AVAudioPlayer] = [:]
    private var sessionConfigured = false

    private func configureSessionIfNeeded() {
        guard !sessionConfigured else { return }
        sessionConfigured = true
        do {
            try AVAudioSession.sharedInstance().setCategory(.ambient, mode: .default, options: [.mixWithOthers])
            try AVAudioSession.sharedInstance().setActive(true)
        } catch {
            // 模拟器或音频会话不可用时静默失败，不影响打卡。
        }
    }

    func play(_ clip: Clip) {
        configureSessionIfNeeded()
        let key = clip.rawValue
        if let existing = players[key] {
            existing.currentTime = 0
            existing.play()
            return
        }
        guard let url = Bundle.main.url(forResource: clip.rawValue, withExtension: "wav") else { return }
        do {
            let player = try AVAudioPlayer(contentsOf: url)
            player.prepareToPlay()
            players[key] = player
            player.play()
        } catch {
            // 忽略播放失败。
        }
    }
}
