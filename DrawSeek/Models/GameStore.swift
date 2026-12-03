//
//  GameStore.swift
//  畫尋樂 DrawSeek
//
//  整個遊戲的狀態機。所有畫面都只讀這一份狀態、只呼叫這裡的方法。
//
//  這個版本在單機上模擬多人：其他玩家由 simulateXXX() 這幾個方法代勞，
//  加入房間、投票、提交答案都會隔一小段時間陸續發生，流程和真的連線一樣。
//  之後要接伺服器，只要把 simulateXXX() 換成網路事件即可。
//

import SwiftUI
import UIKit
import Combine
import CoreLocation

@MainActor
final class GameStore: ObservableObject {

    // MARK: 流程

    @Published private(set) var phase: Phase = .launch
    @Published var demoMode: Bool = true
    @Published var round: Int = 1
    @Published var waitMessage: String = ""
    @Published var toast: String? = nil

    // MARK: 房間

    @Published private(set) var roomCode: String = GameStore.makeRoomCode()
    @Published private(set) var players: [Player] = []
    @Published var typedCode: String = ""
    @Published private(set) var iAmHost: Bool = true

    // MARK: 回合

    @Published private(set) var setterID: UUID?
    @Published var pickMethodIndex: Int = 0        // 0 隨機 1 房主指定 2 輪流
    @Published var rouletteIndex: Int = 0
    @Published private(set) var isRolling: Bool = false

    @Published private(set) var polygon: [WPoint] = []
    @Published private(set) var votes: [UUID: VoteChoice] = [:]
    @Published private(set) var puzzle: Puzzle?
    @Published private(set) var submissions: [UUID: Submission] = [:]
    @Published private(set) var hitRate: Double = 0
    @Published private(set) var setterGain: Int = 0
    @Published private(set) var iGuessedRight: Bool = false

    // MARK: 定位

    @Published private(set) var myLocation: WPoint = CampusWorld.playerStart
    @Published private(set) var trail: [WPoint] = [CampusWorld.playerStart]
    @Published private(set) var inRange: Bool = false
    @Published private(set) var nearAnswer: Bool = false

    private var locationService: LocationProviding
    private var simulated: SimulatedLocationService?
    private var bag = Set<AnyCancellable>()
    private var jobs: [Task<Void, Never>] = []

    // MARK: 衍生資料

    var me: Player? { players.first(where: { $0.isMe }) }
    var setter: Player? { players.first(where: { $0.id == setterID }) }
    var iAmSetter: Bool { setterID != nil && setterID == me?.id }
    var seekers: [Player] { players.filter { $0.id != setterID } }
    var others: [Player] { players.filter { !$0.isMe } }

    var acceptCount: Int { votes.values.filter { $0 == .accept }.count }
    var votersNeeded: Int { max(players.count - 1, 1) }
    var majorityNeeded: Int { votersNeeded / 2 + 1 }

    var rangeArea: Double { GeoMath.area(polygon) }
    var distanceToRange: Double {
        guard !polygon.isEmpty else { return 0 }
        if inRange { return 0 }
        return GeoMath.distance(myLocation, GeoMath.centroid(polygon))
    }

    var ranking: [Player] {
        players.sorted { a, b in
            if a.score != b.score { return a.score > b.score }
            return a.name < b.name
        }
    }

    // MARK: 初始化

    init() {
        let sim = SimulatedLocationService(start: CampusWorld.playerStart)
        simulated = sim
        locationService = sim

        if AppConfig.useRealLocationByDefault {
            let origin = CLLocationCoordinate2D(latitude: AppConfig.originLatitude,
                                                longitude: AppConfig.originLongitude)
            let real = RealLocationService(origin: origin, fallback: CampusWorld.playerStart)
            locationService = real
            simulated = nil
            demoMode = false
        }

        locationService.publisher
            .receive(on: DispatchQueue.main)
            .sink { [weak self] p in self?.handleLocation(p) }
            .store(in: &bag)

        if let shot = ScreenshotMode.requested {
            prepareForScreenshot(shot)
        } else if AutoDemoMode.isOn {
            runAutoDemo()
        }
    }

    // MARK: 畫面切換

    func go(_ next: Phase, animation: Animation = .spring(response: 0.45, dampingFraction: 0.86)) {
        withAnimation(animation) { phase = next }
    }

    private func cancelJobs() {
        jobs.forEach { $0.cancel() }
        jobs = []
    }

    private func schedule(_ seconds: Double, _ work: @escaping () -> Void) {
        let job = Task { @MainActor in
            try? await Task.sleep(nanoseconds: UInt64(seconds * 1_000_000_000))
            if Task.isCancelled { return }
            work()
        }
        jobs.append(job)
    }

    private func flash(_ text: String, for seconds: Double = 2.2) {
        withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) { toast = text }
        schedule(seconds) { [weak self] in
            withAnimation { self?.toast = nil }
        }
    }

    // MARK: 開始

    func tapCreateRoom() {
        iAmHost = true
        go(.permission)
    }

    func tapJoinRoom() {
        iAmHost = false
        go(.permission)
    }

    func finishPermission() {
        locationService.start()
        if iAmHost {
            setupHostRoom()
            go(.hostRoom)
        } else {
            typedCode = ""
            go(.joinRoom)
        }
    }

    // MARK: 房間

    private func setupHostRoom() {
        roomCode = GameStore.makeRoomCode()
        players = [Player(id: UUID(), name: "你", colorIndex: 1, isHost: true, isMe: true)]
        simulateMembersJoining()
    }

    /// 其他玩家陸續加入，列表一列一列長出來
    private func simulateMembersJoining() {
        let names = ["小米", "阿哲", "大雄", "小傑"]
        for (i, n) in names.enumerated() {
            schedule(0.9 + Double(i) * 0.75) { [weak self] in
                guard let self = self else { return }
                guard self.phase == .hostRoom else { return }
                withAnimation(.spring(response: 0.45, dampingFraction: 0.75)) {
                    self.players.append(Player(id: UUID(), name: n, colorIndex: (i + 2) % 6))
                }
                Haptics.tap()
            }
        }
    }

    func appendCodeCharacter(_ c: String) {
        guard typedCode.count < 6 else { return }
        typedCode += c
    }

    func deleteCodeCharacter() {
        if !typedCode.isEmpty { typedCode.removeLast() }
    }

    func submitCode() {
        guard typedCode.count == 6 else { return }
        roomCode = typedCode
        players = [
            Player(id: UUID(), name: "阿哲", colorIndex: 1, isHost: true),
            Player(id: UUID(), name: "小米", colorIndex: 0),
            Player(id: UUID(), name: "你", colorIndex: 2, isMe: true),
            Player(id: UUID(), name: "大雄", colorIndex: 3)
        ]
        go(.lobby)
        // 房主（由程式模擬）過幾秒後按下開始
        schedule(3.2) { [weak self] in
            guard let self = self, self.phase == .lobby else { return }
            self.beginRound()
        }
    }

    // MARK: 回合開始

    func beginRound() {
        cancelJobs()
        votes = [:]
        submissions = [:]
        polygon = []
        puzzle = nil
        hitRate = 0
        setterGain = 0
        iGuessedRight = false
        rouletteIndex = 0
        setterID = nil
        resetLocation()
        go(.pickSetter)
    }

    /// 轉盤：先快後慢，最後停在某個人身上
    func rollSetter() {
        guard !isRolling, !players.isEmpty else { return }
        isRolling = true
        let target = Int.random(in: 0..<players.count)
        let spins = players.count * 3 + target

        let job = Task { @MainActor in
            for step in 0...spins {
                if Task.isCancelled { return }
                rouletteIndex = step % players.count
                Haptics.tap()
                // 越接近終點轉越慢
                let t = Double(step) / Double(max(spins, 1))
                let delay = 0.055 + pow(t, 3) * 0.28
                try? await Task.sleep(nanoseconds: UInt64(delay * 1_000_000_000))
            }
            guard !Task.isCancelled else { return }
            isRolling = false
            withAnimation(.spring(response: 0.5, dampingFraction: 0.6)) {
                setterID = players[target].id
            }
            Haptics.success()
        }
        jobs.append(job)
    }

    func chooseSetter(_ player: Player) {
        guard !isRolling else { return }
        Haptics.medium()
        withAnimation(.spring(response: 0.45, dampingFraction: 0.7)) {
            setterID = player.id
            rouletteIndex = players.firstIndex(where: { $0.id == player.id }) ?? 0
        }
    }

    func confirmSetter() {
        guard setterID != nil else { return }
        if iAmSetter {
            go(.setterDrawRange)
        } else {
            waitMessage = "\(setter?.name ?? "出題者")正在圈選範圍"
            go(.seekerWaitPuzzle)
            schedule(2.0) { [weak self] in
                guard let self = self, self.phase == .seekerWaitPuzzle else { return }
                self.polygon = CampusWorld.defaultRange
                self.recomputeInRange()
                self.votes = [:]
                self.go(.seekerVote)
            }
        }
    }

    // MARK: 圈選範圍（出題者）

    func setPolygon(_ p: [WPoint]) {
        withAnimation(.spring(response: 0.4, dampingFraction: 0.85)) { polygon = p }
        Haptics.medium()
    }

    func clearPolygon() {
        withAnimation { polygon = [] }
    }

    /// 範圍是否包住自己（出題者要在範圍內才能拍謎底）
    var polygonContainsMe: Bool {
        !polygon.isEmpty && GeoMath.contains(polygon, myLocation)
    }

    func submitRangeForVote() {
        guard polygon.count >= 4 else { return }
        recomputeInRange()
        votes = [:]
        go(.setterWaitVotes)
        simulateVotes(amISetter: true)
    }

    /// 我是成員時投票
    func castMyVote(_ choice: VoteChoice) {
        guard let myID = me?.id else { return }
        votes[myID] = choice
        Haptics.medium()
        simulateVotes(amISetter: false)
    }

    /// 其他玩家陸續投票
    private func simulateVotes(amISetter: Bool) {
        let voters = players.filter { $0.id != setterID && !$0.isMe }
        for (i, p) in voters.enumerated() {
            schedule(0.8 + Double(i) * 1.0) { [weak self] in
                guard let self = self else { return }
                guard self.phase == .setterWaitVotes || self.phase == .seekerVote else { return }
                // 範圍太誇張時比較容易被否決
                let area = self.rangeArea
                let acceptChance = area > 120_000 ? 0.35 : 0.9
                let choice: VoteChoice = Double.random(in: 0...1) < acceptChance ? .accept : .reject
                withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) {
                    self.votes[p.id] = choice
                }
                Haptics.tap()
                self.checkVoteOutcome(amISetter: amISetter)
            }
        }
        checkVoteOutcome(amISetter: amISetter)
    }

    private func checkVoteOutcome(amISetter: Bool) {
        let accepts = votes.values.filter { $0 == .accept }.count
        let rejects = votes.values.filter { $0 == .reject }.count

        if accepts >= majorityNeeded {
            cancelJobs()
            Haptics.success()
            schedule(0.9) { [weak self] in
                guard let self = self else { return }
                if amISetter {
                    self.go(.setterShoot)
                } else {
                    self.waitMessage = "\(self.setter?.name ?? "出題者")正在拍謎底、畫下來"
                    self.go(.seekerWaitPuzzle)
                    self.schedule(2.6) { [weak self] in
                        self?.makeBotPuzzle()
                    }
                }
            }
        } else if rejects > votersNeeded - majorityNeeded {
            cancelJobs()
            Haptics.warning()
            schedule(0.9) { [weak self] in
                guard let self = self else { return }
                self.votes = [:]
                if amISetter {
                    self.flash("沒有過半數，請重新圈選範圍")
                    self.go(.setterDrawRange)
                } else {
                    self.waitMessage = "沒有通過，\(self.setter?.name ?? "出題者")正在重新圈選"
                    self.go(.seekerWaitPuzzle)
                    self.schedule(2.2) { [weak self] in
                        guard let self = self, self.phase == .seekerWaitPuzzle else { return }
                        self.polygon = CampusWorld.defaultRange
                        self.recomputeInRange()
                        self.go(.seekerVote)
                    }
                }
            }
        }
    }

    // MARK: 出題（我是出題者）

    func publishPuzzle(photos: [UIImage], sketch: Sketch, title: String) {
        guard let sid = setterID else { return }
        puzzle = Puzzle(setterID: sid,
                        polygon: polygon,
                        answer: myLocation,
                        photos: photos,
                        sketch: sketch.isEmpty ? Sketch.samplePlane : sketch,
                        title: title.isEmpty ? "我出的題目" : title)
        submissions = [:]
        go(.setterWait)
        simulateSeekers()
    }

    /// 由程式模擬的出題者產生題目
    private func makeBotPuzzle() {
        guard let sid = setterID, phase == .seekerWaitPuzzle else { return }
        puzzle = Puzzle(setterID: sid,
                        polygon: polygon.isEmpty ? CampusWorld.defaultRange : polygon,
                        answer: CampusWorld.answerSpot,
                        photos: [],
                        sketch: .samplePlane,
                        title: "丘逢甲紀念館前的飛機")
        submissions = [:]
        Haptics.success()
        go(.seekerGo)
    }

    // MARK: 猜題（我是猜題者）

    var canSubmitGuess: Bool { inRange }

    func submitGuess(photo: UIImage?) {
        guard let myID = me?.id, let pz = puzzle else { return }
        let correct = GeoMath.distance(myLocation, pz.answer) <= Scoring.hitRadius
        iGuessedRight = correct
        submissions[myID] = Submission(playerID: myID, location: myLocation,
                                       correct: correct, photo: photo)
        if correct { Haptics.success() } else { Haptics.warning() }
        go(.seekerWaitOthers)
        simulateSeekers()
    }

    /// 其他猜題者陸續提交
    private func simulateSeekers() {
        guard let pz = puzzle else { return }
        let p = Scoring.botHitProbability(area: GeoMath.area(pz.polygon))
        let bots = seekers.filter { !$0.isMe }

        for (i, bot) in bots.enumerated() {
            schedule(1.3 + Double(i) * 1.3) { [weak self] in
                guard let self = self else { return }
                guard self.phase == .setterWait || self.phase == .seekerWaitOthers else { return }
                let correct = Double.random(in: 0...1) < p
                let loc = correct
                    ? WPoint(pz.answer.x + Double.random(in: -12...12),
                             pz.answer.y + Double.random(in: -12...12))
                    : WPoint(pz.answer.x + Double.random(in: -90...90),
                             pz.answer.y + Double.random(in: 60...110))
                withAnimation(.spring(response: 0.4, dampingFraction: 0.75)) {
                    self.submissions[bot.id] = Submission(playerID: bot.id, location: loc,
                                                          correct: correct, photo: nil)
                }
                Haptics.tap()
                self.checkAllSubmitted()
            }
        }
        checkAllSubmitted()
    }

    private func checkAllSubmitted() {
        guard submissions.count >= seekers.count, seekers.count > 0 else { return }
        cancelJobs()
        schedule(0.9) { [weak self] in self?.finishRound() }
    }

    /// 展示模式用：直接讓所有人提交，不用等
    func forceAllSubmit() {
        guard let pz = puzzle else { return }
        let p = Scoring.botHitProbability(area: GeoMath.area(pz.polygon))
        for bot in seekers where !bot.isMe {
            if submissions[bot.id] == nil {
                let correct = Double.random(in: 0...1) < p
                submissions[bot.id] = Submission(playerID: bot.id, location: pz.answer,
                                                 correct: correct, photo: nil)
            }
        }
        cancelJobs()
        finishRound()
    }

    // MARK: 結算

    private func finishRound() {
        let total = seekers.count
        guard total > 0 else { return }
        let correct = submissions.values.filter { $0.correct }.count
        hitRate = Double(correct) / Double(total)
        setterGain = Scoring.setterPoints(hitRate: hitRate)

        for i in players.indices {
            if players[i].id == setterID {
                players[i].lastGain = setterGain
                players[i].score += setterGain
            } else if submissions[players[i].id]?.correct == true {
                players[i].lastGain = Scoring.correctGuessPoints
                players[i].score += Scoring.correctGuessPoints
            } else {
                players[i].lastGain = 0
            }
        }
        Haptics.success()
        go(.roundResult, animation: .spring(response: 0.5, dampingFraction: 0.8))
    }

    func showScoreboard() {
        go(.scoreboard, animation: .spring(response: 0.45, dampingFraction: 0.85))
    }

    /// 下一回合：出題者換下一位
    func nextRound() {
        round += 1
        let order = players
        if let idx = order.firstIndex(where: { $0.id == setterID }) {
            let next = order[(idx + 1) % order.count]
            beginRound()
            setterID = next.id
            rouletteIndex = (idx + 1) % order.count
        } else {
            beginRound()
        }
    }

    /// 下一回合的出題者（總排行畫面預告用）
    var nextSetter: Player? {
        guard let idx = players.firstIndex(where: { $0.id == setterID }) else { return players.first }
        return players[(idx + 1) % players.count]
    }

    func endGame() {
        cancelJobs()
        players = []
        round = 1
        typedCode = ""
        resetLocation()
        go(.launch)
    }

    // MARK: 定位

    private func resetLocation() {
        simulated?.teleport(to: CampusWorld.playerStart)
        myLocation = CampusWorld.playerStart
        trail = [CampusWorld.playerStart]
        inRange = false
        nearAnswer = false
    }

    /// 範圍變了的時候重新判斷一次，不用等下一次定位更新
    private func recomputeInRange() {
        let nowIn = !polygon.isEmpty && GeoMath.contains(polygon, myLocation)
        if nowIn != inRange {
            withAnimation(.spring(response: 0.45, dampingFraction: 0.8)) { inRange = nowIn }
        }
    }

    private func handleLocation(_ p: WPoint) {
        // 截圖模式的位置是寫死的，不讓定位服務覆蓋掉
        if ScreenshotMode.isOn { return }
        myLocation = p
        if let last = trail.last, GeoMath.distance(last, p) > 6 {
            trail.append(p)
            if trail.count > 160 { trail.removeFirst() }
        }

        let nowIn = !polygon.isEmpty && GeoMath.contains(polygon, p)
        if nowIn != inRange {
            withAnimation(.spring(response: 0.45, dampingFraction: 0.8)) { inRange = nowIn }
            if nowIn {
                Haptics.success()
                flash("已進入範圍")
            }
        }

        if let pz = puzzle {
            let near = GeoMath.distance(p, pz.answer) <= 60
            if near != nearAnswer {
                withAnimation(.spring(response: 0.45, dampingFraction: 0.8)) { nearAnswer = near }
                if near { Haptics.heavy() }
            }
        }
    }

    /// 點地圖走過去（展示模式）
    func walk(to p: WPoint) {
        simulated?.walk(to: p)
    }

    /// 展示模式的傳送按鈕
    func teleportIntoRange() {
        let c = polygon.isEmpty ? CampusWorld.answerSpot : GeoMath.centroid(polygon)
        simulated?.walk(to: WPoint(c.x - 60, c.y + 20))
    }

    func teleportToAnswer() {
        let a = puzzle?.answer ?? CampusWorld.answerSpot
        simulated?.walk(to: WPoint(a.x + 9, a.y + 9))
    }

    /// 走到範圍內但離答案很遠的地方，用來示範「猜錯」
    func teleportToWrongSpot() {
        let c = polygon.isEmpty ? CampusWorld.answerSpot : GeoMath.centroid(polygon)
        simulated?.walk(to: WPoint(c.x - 45, c.y - 25))
    }

    // MARK: 工具

    /// 6 位數字，電話鍵盤就打得完，念給朋友聽也不會錯
    static func makeRoomCode() -> String {
        (0..<6).map { _ in String(Int.random(in: 0...9)) }.joined()
    }
}

// MARK: - 截圖模式
//
// 自動化測試用：用啟動參數 -screenshot <畫面名稱> 直接跳到指定畫面，
// 並填好示範資料。這樣 CI 可以在模擬器上把每個畫面都截下來，
// 不需要真的一步一步操作。正常執行時完全不會觸發。

enum ScreenshotMode {
    static let requested: String? = {
        let args = ProcessInfo.processInfo.arguments
        if let i = args.firstIndex(of: "-screenshot"), i + 1 < args.count {
            return args[i + 1]
        }
        return nil
    }()

    static var isOn: Bool { requested != nil }

    /// CI 會依這個順序逐一截圖
    static let allPhases = [
        "launch", "permission", "hostRoom", "joinRoom", "lobby", "pickSetter",
        "setterDrawRange", "setterWaitVotes", "setterShoot", "setterDraw", "setterWait",
        "seekerVote", "seekerWaitPuzzle", "seekerGo", "seekerShoot", "seekerWaitOthers",
        "roundResult", "scoreboard"
    ]
}

extension GameStore {

    func prepareForScreenshot(_ name: String) {
        cancelJobs()
        buildDemoPlayers(meIsSetter: name.hasPrefix("setter"))

        switch name {
        case "launch":
            players = []
            phase = .launch

        case "permission":
            players = []
            phase = .permission

        case "hostRoom":
            iAmHost = true
            phase = .hostRoom

        case "joinRoom":
            iAmHost = false
            typedCode = "4816"
            phase = .joinRoom

        case "lobby":
            iAmHost = false
            phase = .lobby

        case "pickSetter":
            setterID = players.first(where: { !$0.isMe })?.id
            rouletteIndex = 1
            phase = .pickSetter

        case "setterDrawRange":
            applyRange()
            phase = .setterDrawRange

        case "setterWaitVotes":
            applyRange()
            applyVotes(accepts: 2)
            phase = .setterWaitVotes

        case "setterShoot":
            applyRange()
            phase = .setterShoot

        case "setterDraw":
            applyRange()
            phase = .setterDraw

        case "setterWait":
            applyRange()
            applyPuzzle()
            applySubmissions(correct: 2, wrong: 1, includeMe: false)
            phase = .setterWait

        case "seekerVote":
            applyRange()
            applyVotes(accepts: 2)
            phase = .seekerVote

        case "seekerWaitPuzzle":
            applyRange()
            waitMessage = "\(setter?.name ?? "出題者")正在拍謎底、畫下來"
            phase = .seekerWaitPuzzle

        case "seekerGo":
            applyRange()
            applyPuzzle()
            moveMeNearAnswer()
            phase = .seekerGo

        case "seekerShoot":
            applyRange()
            applyPuzzle()
            moveMeNearAnswer()
            phase = .seekerShoot

        case "seekerWaitOthers":
            applyRange()
            applyPuzzle()
            applySubmissions(correct: 1, wrong: 1, includeMe: true)
            phase = .seekerWaitOthers

        case "roundResult":
            applyRange()
            applyPuzzle()
            applySubmissions(correct: 2, wrong: 2, includeMe: true)
            applyScores()
            phase = .roundResult

        case "scoreboard":
            applyRange()
            applyPuzzle()
            applySubmissions(correct: 2, wrong: 2, includeMe: true)
            applyScores()
            phase = .scoreboard

        default:
            phase = .launch
        }
    }

    // MARK: 示範資料

    private func buildDemoPlayers(meIsSetter: Bool) {
        players = [
            Player(id: UUID(), name: "你", colorIndex: 1, isHost: true, isMe: true),
            Player(id: UUID(), name: "小米", colorIndex: 0),
            Player(id: UUID(), name: "阿哲", colorIndex: 2),
            Player(id: UUID(), name: "大雄", colorIndex: 3),
            Player(id: UUID(), name: "小傑", colorIndex: 4)
        ]
        roomCode = "481629"
        setterID = meIsSetter ? players[0].id : players[1].id
    }

    private func applyRange() {
        polygon = CampusWorld.defaultRange
        let c = GeoMath.centroid(polygon)
        myLocation = WPoint(c.x - 60, c.y + 20)
        trail = [CampusWorld.playerStart,
                 WPoint(130, 430), WPoint(150, 350), myLocation]
        inRange = true
    }

    private func moveMeNearAnswer() {
        myLocation = WPoint(CampusWorld.answerSpot.x - 18, CampusWorld.answerSpot.y + 16)
        inRange = true
        nearAnswer = true
    }

    private func applyVotes(accepts: Int) {
        votes = [:]
        var n = 0
        for p in players where p.id != setterID {
            guard n < accepts else { break }
            votes[p.id] = .accept
            n += 1
        }
    }

    private func applyPuzzle() {
        guard let sid = setterID else { return }
        let photos = [PhotoSource.sample].compactMap { $0 }
        puzzle = Puzzle(setterID: sid,
                        polygon: polygon,
                        answer: CampusWorld.answerSpot,
                        photos: photos,
                        sketch: .samplePlane,
                        title: "丘逢甲紀念館前的飛機")
    }

    private func applySubmissions(correct: Int, wrong: Int, includeMe: Bool) {
        submissions = [:]
        var c = correct, w = wrong
        for p in seekers {
            if !includeMe && p.isMe { continue }
            if c > 0 {
                submissions[p.id] = Submission(playerID: p.id, location: CampusWorld.answerSpot,
                                               correct: true, photo: nil)
                if p.isMe { iGuessedRight = true }
                c -= 1
            } else if w > 0 {
                submissions[p.id] = Submission(playerID: p.id, location: WPoint(180, 320),
                                               correct: false, photo: nil)
                w -= 1
            }
        }
    }

    private func applyScores() {
        let total = seekers.count
        let right = submissions.values.filter { $0.correct }.count
        hitRate = total > 0 ? Double(right) / Double(total) : 0
        setterGain = Scoring.setterPoints(hitRate: hitRate)
        for i in players.indices {
            if players[i].id == setterID {
                players[i].lastGain = setterGain
                players[i].score = setterGain
            } else if submissions[players[i].id]?.correct == true {
                players[i].lastGain = Scoring.correctGuessPoints
                players[i].score = Scoring.correctGuessPoints
            } else {
                players[i].lastGain = 0
                players[i].score = 0
            }
        }
    }
}

// MARK: - 自動示範模式
//
// 用啟動參數 -autodemo 啟動後，App 會自己把一整輪玩過一遍：
// 建房間 → 選出題者 → 確認範圍 → 走進範圍 → 找到並拍照 → 看結果 → 看排行。
// 用途有兩個：
//   1. CI 可以錄下完整的操作影片，不需要有人手動點
//   2. 發表時萬一現場出狀況，這段影片可以當備案
// 它呼叫的都是一般操作會呼叫的同一批方法，所以畫面和動畫跟真的玩一模一樣。

enum AutoDemoMode {
    static var isOn: Bool {
        ProcessInfo.processInfo.arguments.contains("-autodemo")
    }
}

extension GameStore {

    func runAutoDemo() {
        Task { @MainActor in
            await pause(2.0)

            tapCreateRoom()
            await waitFor(.permission)
            await pause(3.0)

            finishPermission()
            await waitFor(.hostRoom)
            await pause(5.5)            // 等其他玩家陸續加入

            beginRound()
            await waitFor(.pickSetter)
            await pause(3.0)            // 看轉盤轉完

            if let bot = players.first(where: { !$0.isMe }) {
                chooseSetter(bot)
            }
            await pause(1.8)

            confirmSetter()
            await waitFor(.seekerVote, timeout: 25)
            await pause(3.0)

            castMyVote(.accept)
            await waitFor(.seekerGo, timeout: 30)
            await pause(2.5)

            let a = puzzle?.answer ?? CampusWorld.answerSpot
            walk(to: WPoint(a.x - 80, a.y + 70))   // 走進範圍
            await pause(4.5)
            walk(to: WPoint(a.x + 10, a.y + 12))   // 走到答案旁
            await pause(4.5)

            go(.seekerShoot)
            await pause(4.0)

            submitGuess(photo: PhotoSource.sample)
            await waitFor(.roundResult, timeout: 35)
            await pause(7.0)

            showScoreboard()
            await pause(6.0)
        }
    }

    private func pause(_ seconds: Double) async {
        try? await Task.sleep(nanoseconds: UInt64(seconds * 1_000_000_000))
    }

    /// 等到進入指定畫面再往下，時間抓不準也不會亂掉
    private func waitFor(_ target: Phase, timeout: Double = 15) async {
        let deadline = Date().addingTimeInterval(timeout)
        while phase != target && Date() < deadline {
            try? await Task.sleep(nanoseconds: 200_000_000)
        }
    }
}
