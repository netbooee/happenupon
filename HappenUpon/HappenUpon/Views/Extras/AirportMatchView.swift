import Combine
import SwiftUI

// MARK: - Seeded RNG (for daily challenge)

private struct SeededRNG: RandomNumberGenerator {
    private var state: UInt64
    init(seed: UInt64) { state = seed }
    mutating func next() -> UInt64 {
        state = state &* 6364136223846793005 &+ 1442695040888963407
        return state
    }
}

// MARK: - Game types

private enum GameMode  { case daily, freePlay }
private enum GameState { case menu, playing, roundComplete, dailyComplete, dailyAlreadyDone }

// MARK: - Airport data

private struct Airport { let code: String; let city: String }

private let allAirports: [Airport] = [
    Airport(code: "HND", city: "Tokyo"),
    Airport(code: "LHR", city: "London"),
    Airport(code: "JFK", city: "New York"),
    Airport(code: "CDG", city: "Paris"),
    Airport(code: "LAX", city: "Los Angeles"),
    Airport(code: "DXB", city: "Dubai"),
    Airport(code: "SIN", city: "Singapore"),
    Airport(code: "SYD", city: "Sydney"),
    Airport(code: "FCO", city: "Rome"),
    Airport(code: "BCN", city: "Barcelona"),
    Airport(code: "AMS", city: "Amsterdam"),
    Airport(code: "IST", city: "Istanbul"),
    Airport(code: "GRU", city: "São Paulo"),
    Airport(code: "HKG", city: "Hong Kong"),
    Airport(code: "ICN", city: "Seoul"),
    Airport(code: "BKK", city: "Bangkok"),
    Airport(code: "MEX", city: "Mexico City"),
    Airport(code: "YYZ", city: "Toronto"),
    Airport(code: "SFO", city: "San Francisco"),
    Airport(code: "DEL", city: "Delhi"),
    Airport(code: "CPT", city: "Cape Town"),
    Airport(code: "LIS", city: "Lisbon"),
    Airport(code: "KEF", city: "Reykjavík"),
    Airport(code: "ATH", city: "Athens"),
]

private let roundSize = 5

private struct Round {
    let codes:  [Airport]
    let cities: [Airport]
}

private func buildFreeRound() -> Round {
    let picks = Array(allAirports.shuffled().prefix(roundSize))
    return Round(codes: picks, cities: picks.shuffled())
}

private func buildDailyRound() -> Round {
    let cal   = Calendar.current
    let comps = cal.dateComponents([.year, .month, .day], from: Date())
    let seed  = UInt64((comps.year ?? 2026) * 10000 + (comps.month ?? 1) * 100 + (comps.day ?? 1))
    var rng   = SeededRNG(seed: seed)
    var pool  = allAirports
    for i in stride(from: pool.count - 1, through: 1, by: -1) {
        pool.swapAt(i, Int(rng.next() % UInt64(i + 1)))
    }
    let picks = Array(pool.prefix(roundSize))
    var cities = picks
    for i in stride(from: cities.count - 1, through: 1, by: -1) {
        cities.swapAt(i, Int(rng.next() % UInt64(i + 1)))
    }
    return Round(codes: picks, cities: cities)
}

private var todayString: String {
    let f = DateFormatter(); f.dateFormat = "yyyy-MM-dd"
    return f.string(from: Date())
}

// MARK: - Colors

private let gameGreenFg = Color(red: 0.18, green: 0.49, blue: 0.29)
private let gameGreenBg = Color(red: 0.88, green: 0.94, blue: 0.90)
private let gameRedFg   = Color(red: 0.76, green: 0.27, blue: 0.23)
private let gameRedBg   = Color(red: 0.98, green: 0.89, blue: 0.88)
private let gameGoldFg  = Color(red: 0.72, green: 0.50, blue: 0.08)
private let gameGoldBg  = Color(red: 0.99, green: 0.96, blue: 0.86)

// MARK: - Share card

private struct GameShareCard: View {
    let mode:    GameMode
    let rounds:  Int
    let score:   Int
    let seconds: Int
    let best:    Int
    let streak:  Int

    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack(spacing: 10) {
                ZStack {
                    RoundedRectangle(cornerRadius: 10)
                        .fill(gameGreenBg)
                        .frame(width: 40, height: 40)
                    Image(systemName: "airplane.departure")
                        .font(.system(size: 18))
                        .foregroundStyle(gameGreenFg)
                }
                VStack(alignment: .leading, spacing: 1) {
                    Text("Airport Match")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(Color(red: 0.10, green: 0.10, blue: 0.10))
                    Text(mode == .daily ? "Daily Challenge" : "Free Play · \(rounds) \(rounds == 1 ? "round" : "rounds")")
                        .font(.system(size: 12))
                        .foregroundStyle(Color(red: 0.45, green: 0.45, blue: 0.45))
                }
                Spacer()
                Text("HappenUpon")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(Color(red: 0.45, green: 0.45, blue: 0.45))
            }
            .padding(.horizontal, 20)
            .padding(.top, 20)
            .padding(.bottom, 16)

            // Stats row
            HStack(spacing: 0) {
                cardStat("SCORE",  "\(score)")
                cardDivider
                cardStat("TIME",   fmt(seconds))
                cardDivider
                cardStat("BEST",   "\(best)")
            }
            .padding(.vertical, 16)
            .background(Color(red: 0.96, green: 0.96, blue: 0.96))

            // Streak badge (only when notable)
            if streak >= 3 {
                HStack(spacing: 6) {
                    Image(systemName: "flame.fill").foregroundStyle(gameGoldFg)
                    Text("Best streak: \(streak) in a row")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(gameGoldFg)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 10)
                .background(gameGoldBg)
            }

            Text("Can you beat my score? ✈️")
                .font(.system(size: 13))
                .foregroundStyle(Color(red: 0.45, green: 0.45, blue: 0.45))
                .padding(.vertical, 14)
        }
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 20))
        .overlay(RoundedRectangle(cornerRadius: 20).stroke(Color.black.opacity(0.07), lineWidth: 0.5))
        .shadow(color: .black.opacity(0.10), radius: 12, y: 4)
        .frame(width: 300)
    }

    private var cardDivider: some View {
        Rectangle()
            .fill(Color(red: 0.85, green: 0.85, blue: 0.85))
            .frame(width: 1, height: 40)
    }

    private func cardStat(_ label: String, _ value: String) -> some View {
        VStack(spacing: 3) {
            Text(value)
                .font(.system(size: 22, weight: .bold).monospacedDigit())
                .foregroundStyle(Color(red: 0.10, green: 0.10, blue: 0.10))
            Text(label)
                .font(.system(size: 10, weight: .bold))
                .tracking(0.6)
                .foregroundStyle(Color(red: 0.50, green: 0.50, blue: 0.50))
        }
        .frame(maxWidth: .infinity)
    }

    private func fmt(_ s: Int) -> String {
        "\(s / 60):\(String(format: "%02d", s % 60))"
    }
}

// MARK: - Main view

struct AirportMatchView: View {
    @Environment(\.theme) private var theme
    @AppStorage("airportBestScore")       private var best:               Int    = 0
    @AppStorage("dailyCompletedDate")     private var dailyCompletedDate: String = ""
    @AppStorage("dailyScore")             private var dailyScore:         Int    = 0
    @AppStorage("dailyTime")              private var dailyTime:          Int    = 0
    @AppStorage("dailyBestStreak")        private var dailyBestStreak:    Int    = 0

    @State private var gameState: GameState = .menu
    @State private var gameMode:  GameMode  = .freePlay

    // Round state
    @State private var round:     Int         = 1
    @State private var deal:      Round       = buildFreeRound()
    @State private var matched:   Set<String> = []
    @State private var selCode:   String?     = nil
    @State private var wrongCode: String?     = nil
    @State private var wrongCity: String?     = nil

    // Scoring
    @State private var score:      Int = 0
    @State private var mistakes:   Int = 0
    @State private var seconds:    Int = 0
    @State private var streak:     Int = 0
    @State private var bestStreak: Int = 0
    @State private var bonusFlash: Int = 0

    private var isRoundComplete: Bool    { matched.count == roundSize }
    private var dailyDoneToday:  Bool    { dailyCompletedDate == todayString }

    // MARK: - Body

    var body: some View {
        ZStack {
            theme.bg.ignoresSafeArea()
            switch gameState {
            case .menu:             menuScreen
            case .playing,
                 .roundComplete:    gameScreen
            case .dailyComplete:    dailyCompleteScreen
            case .dailyAlreadyDone: dailyAlreadyDoneScreen
            }
        }
        .navigationTitle("Airport Match")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if gameState == .playing || gameState == .roundComplete {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Quit") { withAnimation { gameState = .menu } }
                        .foregroundStyle(theme.ink2)
                }
            }
        }
        .onReceive(Timer.publish(every: 1, on: .main, in: .common).autoconnect()) { _ in
            if gameState == .playing && !isRoundComplete { seconds += 1 }
        }
    }

    // MARK: - Menu screen

    private var menuScreen: some View {
        ScrollView {
            VStack(spacing: 24) {
                // Icon + title
                VStack(spacing: 10) {
                    ZStack {
                        Circle().fill(gameGreenBg).frame(width: 72, height: 72)
                        Image(systemName: "airplane.departure")
                            .font(.system(size: 30))
                            .foregroundStyle(gameGreenFg)
                    }
                    Text("Airport Match")
                        .font(.system(size: 26, weight: .bold))
                        .foregroundStyle(theme.ink)
                    Text("Match the code to the city.\nHow fast can you go?")
                        .font(.system(size: 14))
                        .foregroundStyle(theme.ink2)
                        .multilineTextAlignment(.center)
                        .lineSpacing(3)
                }
                .padding(.top, 32)

                // Daily Challenge card
                Button { startGame(mode: .daily) } label: {
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Label("Daily Challenge", systemImage: "calendar.badge.clock")
                                .font(.system(size: 16, weight: .bold))
                                .foregroundStyle(dailyDoneToday ? theme.ink2 : gameGreenFg)
                            Spacer()
                            if dailyDoneToday {
                                Label("Done", systemImage: "checkmark.circle.fill")
                                    .font(.system(size: 13, weight: .semibold))
                                    .foregroundStyle(gameGreenFg)
                            } else {
                                Text("NEW")
                                    .font(.system(size: 11, weight: .bold))
                                    .tracking(0.8)
                                    .foregroundStyle(.white)
                                    .padding(.horizontal, 8).padding(.vertical, 3)
                                    .background(gameGreenFg, in: Capsule())
                            }
                        }
                        Text(dailyDoneToday
                             ? "Score: \(dailyScore) · \(fmt(dailyTime)) · Come back tomorrow"
                             : "Same airports for everyone today. One shot — make it count.")
                            .font(.system(size: 13))
                            .foregroundStyle(theme.ink2)
                            .lineSpacing(2)
                    }
                    .padding(16)
                    .background(dailyDoneToday ? theme.surface : gameGreenBg,
                                in: RoundedRectangle(cornerRadius: 18))
                    .overlay(RoundedRectangle(cornerRadius: 18)
                        .stroke(gameGreenFg.opacity(dailyDoneToday ? 0.12 : 0.35), lineWidth: 1))
                }
                .buttonStyle(.plain)
                .padding(.horizontal, 16)

                // Free Play card
                Button { startGame(mode: .freePlay) } label: {
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Label("Free Play", systemImage: "infinity")
                                .font(.system(size: 16, weight: .bold))
                                .foregroundStyle(theme.accent)
                            Spacer()
                            if best > 0 {
                                Text("Best: \(best)")
                                    .font(.system(size: 13, weight: .medium))
                                    .foregroundStyle(theme.ink2)
                            }
                        }
                        Text("Unlimited rounds. Build your streak. Beat your best.")
                            .font(.system(size: 13))
                            .foregroundStyle(theme.ink2)
                            .lineSpacing(2)
                    }
                    .padding(16)
                    .background(theme.accentSoft, in: RoundedRectangle(cornerRadius: 18))
                    .overlay(RoundedRectangle(cornerRadius: 18)
                        .stroke(theme.accent.opacity(0.25), lineWidth: 1))
                }
                .buttonStyle(.plain)
                .padding(.horizontal, 16)

                // How to play
                VStack(alignment: .leading, spacing: 6) {
                    Text("HOW TO PLAY")
                        .font(.system(size: 10, weight: .bold))
                        .tracking(1.0)
                        .foregroundStyle(theme.ink3)
                    Text("+10 per match · streak bonuses for consecutive hits · -3 per miss")
                        .font(.system(size: 12.5))
                        .foregroundStyle(theme.ink2)
                        .lineSpacing(3)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 22)
                .padding(.bottom, 32)
            }
        }
    }

    // MARK: - Game screen

    private var gameScreen: some View {
        VStack(spacing: 0) {
            statStrip
            if isRoundComplete {
                completeBanner
            } else {
                promptRow
            }
            board
            Spacer(minLength: 0)
            gameFooter
        }
    }

    // MARK: - Stat strip

    private var statStrip: some View {
        HStack(spacing: 0) {
            if gameMode == .freePlay {
                statCell("Round", "\(round)", theme.ink)
                stripDivider
            }
            statCell("Score", "\(score)", theme.ink)
            stripDivider
            statCell("Time", fmt(seconds), theme.ink)
            stripDivider
            if streak >= 2 {
                statCell("Streak", "\(streak)🔥", gameGoldFg)
            } else {
                statCell("Best", "\(best)", theme.ink)
            }
        }
        .padding(.vertical, 14)
        .background(theme.surface, in: RoundedRectangle(cornerRadius: 16))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color.black.opacity(0.04), lineWidth: 0.5))
        .padding(.horizontal, 16)
        .padding(.top, 12)
        .animation(.easeInOut(duration: 0.2), value: streak)
    }

    private func statCell(_ label: String, _ value: String, _ color: Color) -> some View {
        VStack(spacing: 2) {
            Text(value)
                .font(.system(size: 20, weight: .bold).monospacedDigit())
                .foregroundStyle(color)
            Text(label.uppercased())
                .font(.system(size: 10, weight: .bold))
                .tracking(0.8)
                .foregroundStyle(theme.ink3)
        }
        .frame(maxWidth: .infinity)
    }

    private var stripDivider: some View {
        Rectangle().fill(theme.divider).frame(width: 1, height: 28)
    }

    // MARK: - Complete banner

    private var completeBanner: some View {
        VStack(spacing: 10) {
            HStack(spacing: 12) {
                ZStack {
                    Circle().fill(gameGreenFg).frame(width: 42, height: 42)
                    Image(systemName: "checkmark")
                        .font(.system(size: 18, weight: .bold))
                        .foregroundStyle(.white)
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text(gameMode == .daily ? "Daily complete!" : "Round \(round) cleared!")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(gameGreenFg)
                    Text("\(fmt(seconds)) · \(mistakes) \(mistakes == 1 ? "miss" : "misses") · \(score) pts")
                        .font(.system(size: 12.5))
                        .foregroundStyle(theme.ink2)
                }
                Spacer()
                if gameMode == .freePlay {
                    Button("Next →") { nextRound() }
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 14).padding(.vertical, 9)
                        .background(gameGreenFg, in: Capsule())
                } else {
                    Button("Done ✓") { finishDaily() }
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 14).padding(.vertical, 9)
                        .background(gameGreenFg, in: Capsule())
                }
            }

            if bestStreak >= 3 {
                HStack(spacing: 5) {
                    Image(systemName: "flame.fill").foregroundStyle(gameGoldFg)
                    Text("Best streak: \(bestStreak) in a row!")
                        .font(.system(size: 12.5, weight: .semibold))
                        .foregroundStyle(gameGoldFg)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 8)
                .background(gameGoldBg, in: RoundedRectangle(cornerRadius: 10))
            }
        }
        .padding(14)
        .background(gameGreenBg, in: RoundedRectangle(cornerRadius: 18))
        .overlay(RoundedRectangle(cornerRadius: 18).stroke(gameGreenFg.opacity(0.4), lineWidth: 1))
        .padding(.horizontal, 16)
        .padding(.top, 14)
        .transition(.scale(scale: 0.95).combined(with: .opacity))
    }

    // MARK: - Prompt row

    private var promptRow: some View {
        HStack(spacing: 8) {
            Text(selCode != nil ? "Now tap its city" : "Tap a code, then its city")
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(theme.ink2)
            if bonusFlash > 0 {
                Text("+\(bonusFlash) streak bonus!")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(gameGoldFg)
                    .transition(.scale.combined(with: .opacity))
            }
        }
        .padding(.top, 14)
        .animation(.easeInOut(duration: 0.15), value: selCode)
        .animation(.spring(duration: 0.3), value: bonusFlash)
    }

    // MARK: - Board

    private var board: some View {
        HStack(alignment: .top, spacing: 12) {
            VStack(spacing: 10) {
                Text("CODE").font(.system(size: 11, weight: .bold)).tracking(0.9).foregroundStyle(theme.ink3)
                ForEach(deal.codes, id: \.code) { codeCell($0) }
            }
            VStack(spacing: 10) {
                Text("CITY").font(.system(size: 11, weight: .bold)).tracking(0.9).foregroundStyle(theme.ink3)
                ForEach(deal.cities, id: \.code) { cityCell($0) }
            }
            .frame(maxWidth: .infinity)
        }
        .padding(.horizontal, 16)
        .padding(.top, 14)
    }

    @ViewBuilder
    private func codeCell(_ a: Airport) -> some View {
        let isMatched = matched.contains(a.code)
        let isSel     = selCode == a.code
        let isWrong   = wrongCode == a.code
        Button { pickCode(a.code) } label: {
            HStack(spacing: 8) {
                Text(a.code)
                    .font(.system(size: 22, weight: .bold)).tracking(1)
                    .foregroundStyle(cellFg(matched: isMatched, sel: isSel, wrong: isWrong))
                if isMatched {
                    Image(systemName: "checkmark")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(gameGreenFg)
                }
            }
            .frame(maxWidth: .infinity).frame(height: 52)
            .background(cellBg(matched: isMatched, sel: isSel, wrong: isWrong),
                        in: RoundedRectangle(cornerRadius: 14))
            .overlay(RoundedRectangle(cornerRadius: 14)
                .stroke(cellBorder(matched: isMatched, sel: isSel, wrong: isWrong), lineWidth: 1.5))
        }
        .buttonStyle(.plain).disabled(isMatched)
        .animation(.easeInOut(duration: 0.15), value: isMatched)
        .animation(.easeInOut(duration: 0.15), value: isSel)
        .animation(.easeInOut(duration: 0.15), value: isWrong)
    }

    @ViewBuilder
    private func cityCell(_ a: Airport) -> some View {
        let isMatched = matched.contains(a.code)
        let isWrong   = wrongCity == a.city
        Button { pickCity(a) } label: {
            Text(a.city)
                .font(.system(size: 15, weight: .semibold))
                .multilineTextAlignment(.center)
                .foregroundStyle(cellFg(matched: isMatched, sel: false, wrong: isWrong))
                .frame(maxWidth: .infinity).frame(minHeight: 52)
                .padding(.horizontal, 8)
                .background(cellBg(matched: isMatched, sel: false, wrong: isWrong),
                            in: RoundedRectangle(cornerRadius: 14))
                .overlay(RoundedRectangle(cornerRadius: 14)
                    .stroke(cellBorder(matched: isMatched, sel: false, wrong: isWrong), lineWidth: 1.5))
        }
        .buttonStyle(.plain).disabled(isMatched)
        .animation(.easeInOut(duration: 0.15), value: isMatched)
        .animation(.easeInOut(duration: 0.15), value: isWrong)
    }

    // MARK: - Game footer

    private var gameFooter: some View {
        HStack {
            Text("\(matched.count)/\(roundSize) matched")
                .font(.system(size: 12))
                .foregroundStyle(theme.ink3)
            Spacer()
            Button {
                shareResult(scoreVal: score, timeVal: seconds, streakVal: bestStreak, roundsVal: round)
            } label: {
                Label("Share", systemImage: "square.and.arrow.up")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(theme.accent)
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 22)
        .padding(.vertical, 20)
    }

    // MARK: - Daily complete screen

    private var dailyCompleteScreen: some View {
        ScrollView {
            VStack(spacing: 20) {
                VStack(spacing: 10) {
                    ZStack {
                        Circle().fill(gameGreenFg).frame(width: 64, height: 64)
                        Image(systemName: "checkmark")
                            .font(.system(size: 28, weight: .bold))
                            .foregroundStyle(.white)
                    }
                    .padding(.top, 32)
                    Text("Daily Complete!")
                        .font(.system(size: 24, weight: .bold))
                        .foregroundStyle(theme.ink)
                    Text("Come back tomorrow for a new challenge.")
                        .font(.system(size: 14))
                        .foregroundStyle(theme.ink2)
                }

                GameShareCard(mode: .daily, rounds: 1, score: score,
                              seconds: seconds, best: best, streak: bestStreak)
                    .padding(.horizontal, 28)

                Button {
                    shareResult(scoreVal: score, timeVal: seconds, streakVal: bestStreak, roundsVal: 1)
                } label: {
                    Label("Share Result", systemImage: "square.and.arrow.up")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 15)
                        .background(gameGreenFg, in: RoundedRectangle(cornerRadius: 14))
                }
                .buttonStyle(.plain)
                .padding(.horizontal, 16)

                Button { withAnimation { gameState = .menu } } label: {
                    Text("Back to Menu")
                        .font(.system(size: 15))
                        .foregroundStyle(theme.ink2)
                }
                .padding(.bottom, 32)
            }
        }
    }

    // MARK: - Daily already done screen

    private var dailyAlreadyDoneScreen: some View {
        ScrollView {
            VStack(spacing: 20) {
                VStack(spacing: 10) {
                    ZStack {
                        Circle().fill(gameGreenBg).frame(width: 64, height: 64)
                        Image(systemName: "checkmark.circle.fill")
                            .font(.system(size: 40))
                            .foregroundStyle(gameGreenFg)
                    }
                    .padding(.top, 32)
                    Text("Already played today!")
                        .font(.system(size: 24, weight: .bold))
                        .foregroundStyle(theme.ink)
                    Text("Come back tomorrow for a new challenge.")
                        .font(.system(size: 14))
                        .foregroundStyle(theme.ink2)
                }

                GameShareCard(mode: .daily, rounds: 1, score: dailyScore,
                              seconds: dailyTime, best: best, streak: dailyBestStreak)
                    .padding(.horizontal, 28)

                Button {
                    shareResult(scoreVal: dailyScore, timeVal: dailyTime,
                                streakVal: dailyBestStreak, roundsVal: 1)
                } label: {
                    Label("Share Result", systemImage: "square.and.arrow.up")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 15)
                        .background(gameGreenFg, in: RoundedRectangle(cornerRadius: 14))
                }
                .buttonStyle(.plain)
                .padding(.horizontal, 16)

                Button { withAnimation { gameState = .menu } } label: {
                    Text("Back to Menu")
                        .font(.system(size: 15))
                        .foregroundStyle(theme.ink2)
                }
                .padding(.bottom, 32)
            }
        }
    }

    // MARK: - Cell colour helpers

    private func cellBg(matched: Bool, sel: Bool, wrong: Bool) -> Color {
        if matched { return gameGreenBg }
        if wrong   { return gameRedBg }
        if sel     { return theme.accentSoft }
        return theme.surface
    }
    private func cellBorder(matched: Bool, sel: Bool, wrong: Bool) -> Color {
        if matched { return gameGreenFg }
        if wrong   { return gameRedFg }
        if sel     { return theme.accent }
        return Color.black.opacity(0.06)
    }
    private func cellFg(matched: Bool, sel: Bool, wrong: Bool) -> Color {
        if matched { return gameGreenFg }
        if wrong   { return gameRedFg }
        if sel     { return theme.accent }
        return theme.ink
    }

    // MARK: - Game logic

    private func startGame(mode: GameMode) {
        if mode == .daily && dailyDoneToday {
            gameState = .dailyAlreadyDone
            return
        }
        gameMode   = mode
        round      = 1
        deal       = mode == .daily ? buildDailyRound() : buildFreeRound()
        matched    = []; selCode = nil
        wrongCode  = nil; wrongCity = nil
        score      = 0; mistakes = 0; seconds = 0
        streak     = 0; bestStreak = 0; bonusFlash = 0
        withAnimation { gameState = .playing }
    }

    private func pickCode(_ code: String) {
        guard !matched.contains(code) else { return }
        wrongCode = nil; wrongCity = nil
        selCode = (selCode == code) ? nil : code
    }

    private func pickCity(_ a: Airport) {
        guard !matched.contains(a.code), let sel = selCode else { return }
        if a.code == sel {
            streak += 1
            if streak > bestStreak { bestStreak = streak }
            let bonus  = max(0, (streak - 1) * 2)
            let points = 10 + bonus
            withAnimation(.spring(duration: 0.25)) {
                matched.insert(sel)
                score  += points
                selCode = nil
                wrongCode = nil; wrongCity = nil
            }
            if bonus > 0 {
                bonusFlash = bonus
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) { bonusFlash = 0 }
            }
            if score > best { best = score }
            if matched.count == roundSize {
                withAnimation(.easeInOut(duration: 0.2)) { gameState = .roundComplete }
            }
        } else {
            wrongCode = sel; wrongCity = a.city
            mistakes += 1
            score     = max(0, score - 3)
            streak    = 0
            selCode   = nil
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.48) {
                wrongCode = nil; wrongCity = nil
            }
        }
    }

    private func nextRound() {
        withAnimation(.easeInOut(duration: 0.2)) {
            round  += 1
            deal    = buildFreeRound()
            matched = []; selCode = nil
            wrongCode = nil; wrongCity = nil
            seconds = 0; streak = 0; bonusFlash = 0
            gameState = .playing
        }
    }

    private func finishDaily() {
        dailyCompletedDate = todayString
        dailyScore         = score
        dailyTime          = seconds
        dailyBestStreak    = bestStreak
        withAnimation { gameState = .dailyComplete }
    }

    // MARK: - Share

    private func shareResult(scoreVal: Int, timeVal: Int, streakVal: Int, roundsVal: Int) {
        let card = GameShareCard(
            mode:    gameMode,
            rounds:  roundsVal,
            score:   scoreVal,
            seconds: timeVal,
            best:    best,
            streak:  streakVal
        )
        let renderer = ImageRenderer(content: card.padding(20))
        renderer.scale = 2.0
        guard let image = renderer.uiImage else { return }
        let text = gameMode == .daily
            ? "I scored \(scoreVal) on today's Airport Match Daily Challenge ✈️ Play on HappenUpon!"
            : "Airport Match: \(scoreVal) pts · \(roundsVal) rounds ✈️ Can you beat me? HappenUpon"
        let vc = UIActivityViewController(activityItems: [image, text], applicationActivities: nil)
        guard let scene = UIApplication.shared.connectedScenes
            .first(where: { $0.activationState == .foregroundActive }) as? UIWindowScene,
              var top = scene.windows.first(where: { $0.isKeyWindow })?.rootViewController
        else { return }
        while let presented = top.presentedViewController { top = presented }
        top.present(vc, animated: true)
    }

    private func fmt(_ s: Int) -> String {
        "\(s / 60):\(String(format: "%02d", s % 60))"
    }
}
