#if os(macOS)
import AppKit
import ImageIO
import Foundation
import Synchronization
import SwiftUI
import Testing

@testable import SmileyfaceFeedbackMacOS

private let report = FeedbackReport(
    message: "The total is wrong",
    appVersion: "1.4.0",
    buildNumber: "212",
    stage: "staging",
    osVersion: "15.1.0",
    locale: "en",
    route: "/orders/103",
    user: SmileyfaceFeedbackUser(id: "user-1", email: "tester@example.com"),
    sentAt: Date(timeIntervalSince1970: 1_764_504_000)
)

@Test func theReportHasTheFieldsOfEveryPlatform() {
    #expect(
        report.fields.map(\.name) == [
            "message", "appVersion", "buildNumber", "stage", "platform", "osVersion", "locale", "route",
            "userId", "email", "sentAt",
        ])
    #expect(report.fields.first { $0.name == "platform" }?.value == "macos")
    #expect(report.fields.last?.value == "2025-11-30T12:00:00.000Z")
    var anonymous = report
    anonymous.user = nil
    #expect(!anonymous.fields.contains { $0.name == "userId" || $0.name == "email" })
}

@Test func theBodyIsAFormWithTheScreenshot() {
    let body = FeedbackSender.body(
        fields: [(name: "message", value: "Hi")], screenshot: Data([0x89, 0x50]), boundary: "b")
    let text = String(decoding: body, as: UTF8.self)
    #expect(text.hasPrefix("--b\r\nContent-Disposition: form-data; name=\"message\"\r\n\r\nHi\r\n"))
    #expect(
        text.contains(
            "--b\r\nContent-Disposition: form-data; name=\"screenshot\"; filename=\"screenshot.png\"\r\nContent-Type: image/png\r\n\r\n"
        ))
    #expect(text.hasSuffix("\r\n--b--\r\n"))
}

/// Answers every request with [status] and keeps what it was sent.
final class Server: URLProtocol {
    static let status = Mutex(201)
    static let received = Mutex<[(URLRequest, Data)]>([])

    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
        var body = Data()
        if let stream = request.httpBodyStream {
            stream.open()
            var buffer = [UInt8](repeating: 0, count: 4096)
            while stream.hasBytesAvailable {
                let read = stream.read(&buffer, maxLength: buffer.count)
                if read <= 0 { break }
                body.append(buffer, count: read)
            }
            stream.close()
        }
        let request = request
        Self.received.withLock { $0.append((request, body)) }
        let response = HTTPURLResponse(
            url: request.url!, statusCode: Self.status.withLock { $0 }, httpVersion: nil,
            headerFields: nil)!
        client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        client?.urlProtocolDidFinishLoading(self)
    }

    override func stopLoading() {}
}

@Suite(.serialized) struct Sending {
    let session: URLSession = {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [Server.self]
        return URLSession(configuration: configuration)
    }()

    let url = URL(string: "https://feedback.example.com/shop?token=secret")!

    @Test func postsTheFormToTheUrl() async throws {
        Server.status.withLock { $0 = 201 }
        Server.received.withLock { $0 = [] }
        let sent = await FeedbackSender(url: url, session: session).send(
            report, screenshot: Data("png".utf8))
        #expect(sent)
        let (request, body) = try #require(Server.received.withLock { $0.first })
        #expect(request.httpMethod == "POST")
        #expect(request.url == url)
        let type = try #require(request.value(forHTTPHeaderField: "Content-Type"))
        #expect(type.hasPrefix("multipart/form-data; boundary="))
        let text = String(decoding: body, as: UTF8.self)
        #expect(text.contains("name=\"message\"\r\n\r\nThe total is wrong\r\n"))
        #expect(text.contains("name=\"email\"\r\n\r\ntester@example.com\r\n"))
        #expect(text.contains("filename=\"screenshot.png\""))
    }

    @Test func anythingButA2xxIsNotSent() async {
        Server.status.withLock { $0 = 500 }
        let sent = await FeedbackSender(url: url, session: session).send(
            report, screenshot: Data())
        #expect(!sent)
    }

    @Test func withoutAUrlItIsNotSent() async {
        Server.status.withLock { $0 = 201 }
        Server.received.withLock { $0 = [] }
        let sent = await FeedbackSender(url: nil, session: session).send(report, screenshot: Data())
        #expect(!sent)
        #expect(Server.received.withLock { $0.isEmpty })
    }
}

/// The color of the pixel at [x], [y] from the top left of a PNG, in sRGB.
private func pixel(_ png: Data, _ x: Int, _ y: Int) throws -> (Int, Int, Int) {
    let source = try #require(CGImageSourceCreateWithData(png as CFData, nil))
    let image = try #require(CGImageSourceCreateImageAtIndex(source, 0, nil))
    var bytes = [UInt8](repeating: 0, count: 4)
    let context = try #require(
        CGContext(
            data: &bytes, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 4,
            space: CGColorSpace(name: CGColorSpace.sRGB)!,
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue))
    // The one pixel of the context is the pixel at x, y of the image.
    context.draw(
        image,
        in: CGRect(
            x: -x, y: -(image.height - 1 - y), width: image.width, height: image.height))
    return (Int(bytes[0]), Int(bytes[1]), Int(bytes[2]))
}

private func image(width: Int, height: Int, red: CGFloat, green: CGFloat, blue: CGFloat) -> CGImage {
    let context = CGContext(
        data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0,
        space: CGColorSpace(name: CGColorSpace.sRGB)!,
        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    context.setFillColor(CGColor(srgbRed: red, green: green, blue: blue, alpha: 1))
    context.fill(CGRect(x: 0, y: 0, width: width, height: height))
    return context.makeImage()!
}

@Test func theLinesGoOntoTheScreenshotFromTheTopLeft() throws {
    let screenshot = image(width: 1000, height: 500, red: 1, green: 1, blue: 1)
    let line = Stroke(ink: .blue, points: [CGPoint(x: 0.1, y: 0.2), CGPoint(x: 0.9, y: 0.2)])
    let png = try #require(render(screenshot, [line]))
    let bitmap = try #require(NSBitmapImageRep(data: png))
    #expect(bitmap.pixelsWide == 1000 && bitmap.pixelsHigh == 500)
    let (red, green, blue) = try pixel(png, 500, 100)
    #expect(red == 0x3B && green == 0x82 && blue == 0xF6)
    let below = try pixel(png, 500, 400)
    #expect(below == (255, 255, 255))
}

@Test func theSmileyStaysInsideTheWindow() {
    let window = CGSize(width: 800, height: 600)
    #expect(SmileyPlace().center(in: window) == CGPoint(x: 756, y: 556))
    #expect(SmileyPlace.near(CGPoint(x: -100, y: 5000), in: window).center(in: window) == CGPoint(x: 44, y: 556))
    let middle = SmileyPlace.near(CGPoint(x: 400, y: 300), in: window)
    #expect(middle.center(in: window) == CGPoint(x: 400, y: 300))
    // In a larger window it keeps its place in the room.
    #expect(middle.center(in: CGSize(width: 1000, height: 800)) == CGPoint(x: 500, y: 400))
}

@Test func theDialogPutsTheMessageBesideTheScreenshotWhenItIsWide() {
    let wide = DialogLayout(window: CGSize(width: 1440, height: 900), ratio: 1.6)
    #expect(wide.wide)
    #expect(wide.card == 1080)
    #expect(abs(wide.screenshot.width / wide.screenshot.height - 1.6) < 0.01)
    #expect(wide.screenshot.width <= 1080 - 48 - 24 - DialogLayout.composerWidth)
    let narrow = DialogLayout(window: CGSize(width: 700, height: 900), ratio: 1.6)
    #expect(!narrow.wide)
    #expect(narrow.screenshot.width <= 700 - 64 - 48)
}

@MainActor
@Test func theStoreKeepsWhereTheSmileyIsAndWhetherTheIntroShows() throws {
    let suite = "smileyface-feedback-tests"
    let defaults = try #require(UserDefaults(suiteName: suite))
    defaults.removePersistentDomain(forName: suite)
    FeedbackStore.defaults = defaults
    FeedbackStore.resetLaunch()
    defer {
        FeedbackStore.defaults = .standard
        defaults.removePersistentDomain(forName: suite)
    }

    #expect(FeedbackStore.position == SmileyPlace.corner)
    FeedbackStore.position = CGPoint(x: 0.25, y: 0.5)
    #expect(FeedbackStore.position == CGPoint(x: 0.25, y: 0.5))
    FeedbackStore.position = SmileyPlace.corner
    #expect(defaults.object(forKey: "smileyface-feedback.position.x") == nil)

    #expect(FeedbackStore.introDue)
    FeedbackStore.markIntroShown()
    #expect(!FeedbackStore.introDue, "the same launch")
    FeedbackStore.resetLaunch()
    #expect(FeedbackStore.introDue, "the next launch")
    FeedbackStore.hideIntro()
    FeedbackStore.resetLaunch()
    #expect(!FeedbackStore.introDue, "kept away")
}

@MainActor
@Test func theScreenshotIsWhatTheWindowShows() throws {
    let window = NSWindow(
        contentRect: CGRect(x: 0, y: 0, width: 320, height: 200), styleMask: [.titled],
        backing: .buffered, defer: false)
    window.contentView = NSHostingView(
        rootView: Color(.sRGB, red: 0, green: 0.8, blue: 0).frame(width: 320, height: 200))
    window.contentView?.layoutSubtreeIfNeeded()
    let screenshot = try #require(capture(window))
    #expect(screenshot.width >= 320 && screenshot.height >= 200)
    let png = try #require(render(screenshot, []))
    let (red, green, blue) = try pixel(png, screenshot.width / 2, screenshot.height / 2)
    #expect(red < 20 && green > 180 && blue < 20)
}

@Test func theBadgeThatPutsTheSmileyBackIsAtItsBottomRightOnEitherSide() {
    let window = CGSize(width: 1200, height: 800)
    for at in [CGPoint(x: 0.1, y: 0.3), CGPoint(x: 0.9, y: 0.6), CGPoint(x: 0, y: 1)] {
        let place = SmileyPlace(at: at)
        let center = place.center(in: window)
        #expect(place.resetCenter(in: window) == CGPoint(x: center.x + 22, y: center.y + 22))
    }
    // Inside the window by the margin, in its corner too.
    let corner = SmileyPlace().resetCenter(in: window)
    #expect(corner.x + SmileyPlace.resetSize / 2 <= window.width)
    #expect(corner.y + SmileyPlace.resetSize / 2 <= window.height)
}

/// The smileyface api of the feedback URL: the answer of each path, its status and its JSON.
final class AccountServer: URLProtocol {
    static let answers = Mutex<[String: (Int, String)]>([:])
    static let received = Mutex<[(URLRequest, Data)]>([])

    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
        var body = request.httpBody ?? Data()
        if let stream = request.httpBodyStream {
            stream.open()
            var buffer = [UInt8](repeating: 0, count: 4096)
            while stream.hasBytesAvailable {
                let read = stream.read(&buffer, maxLength: buffer.count)
                if read <= 0 { break }
                body.append(buffer, count: read)
            }
            stream.close()
        }
        let request = request
        Self.received.withLock { $0.append((request, body)) }
        let (status, json) = Self.answers.withLock { $0[request.url!.path()] } ?? (201, "")
        let response = HTTPURLResponse(url: request.url!, statusCode: status, httpVersion: nil, headerFields: nil)!
        client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        client?.urlProtocol(self, didLoad: Data(json.utf8))
        client?.urlProtocolDidFinishLoading(self)
    }

    override func stopLoading() {}
}

@MainActor
@Suite(.serialized) struct SigningIn {
    let accounts: FeedbackAccounts = {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [AccountServer.self]
        return FeedbackAccounts(
            url: URL(string: "https://api.example.com:8443/projects/x/feedback/?token=t"),
            session: URLSession(configuration: configuration))
    }()

    static func session(_ expiresAt: String, token: String = "sff1.ada.signature") -> String {
        """
        {"token": "\(token)", "expiresAt": "\(expiresAt)",
         "account": {"id": "ada-id", "email": "ada@example.com", "name": "Ada Lovelace"}}
        """
    }

    init() throws {
        let suite = "smileyface-feedback-account-tests"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defaults.removePersistentDomain(forName: suite)
        FeedbackStore.defaults = defaults
        AccountServer.answers.withLock { $0 = [:] }
        AccountServer.received.withLock { $0 = [] }
    }

    @Test func readsTheAccountOfTheApi() throws {
        let json = #"{"id": "ada-id", "email": "ada@example.com", "avatarUrl": "http://example.com/a.png"}"#
        let account = try JSONDecoder().decode(SmileyfaceAccount.self, from: Data(json.utf8))
        #expect(account.name == "")
        #expect(account.avatarUrl == nil)
        #expect(account.shownName == "ada@example.com")
        #expect(initials(of: "Ada Lovelace") == "AL")
    }

    @Test func signsInAtTheFeedbackUrlItselfWithItsKey() {
        #expect(accounts.codeUrl == URL(string: "https://api.example.com:8443/projects/x/feedback/code?token=t"))
        #expect(accounts.sessionUrl == URL(string: "https://api.example.com:8443/projects/x/feedback/session?token=t"))
        #expect(FeedbackAccounts(url: nil).codeUrl == nil)
        #expect(FeedbackAccounts(url: URL(string: "feedback")).codeUrl == nil)
    }

    @Test func emailsTheCodeAndSaysWhenNoAccountHasTheEmailAndAfterTooMany() async throws {
        AccountServer.answers.withLock { $0 = ["/projects/x/feedback/code": (204, "")] }
        #expect(await accounts.sendCode("ada@example.com") == nil)
        let (request, body) = try #require(AccountServer.received.withLock { $0.first })
        #expect(request.url == URL(string: "https://api.example.com:8443/projects/x/feedback/code?token=t"))
        #expect(try JSONDecoder().decode([String: String].self, from: body) == ["email": "ada@example.com"])

        AccountServer.answers.withLock { $0 = ["/projects/x/feedback/code": (404, "")] }
        #expect(await accounts.sendCode("nobody@example.com") == .noAccount)
        AccountServer.answers.withLock { $0 = ["/projects/x/feedback/code": (429, "")] }
        #expect(await accounts.sendCode("ada@example.com") == .tooMany)
        AccountServer.answers.withLock { $0 = ["/projects/x/feedback/code": (403, #"{"error": "forbidden"}"#)] }
        #expect(await accounts.sendCode("ada@example.com") == .failed)
        AccountServer.answers.withLock { $0 = ["/projects/x/feedback/code": (500, "")] }
        #expect(await accounts.sendCode("ada@example.com") == .failed)
    }

    @Test func signsInWithTheCodeAndKeepsTheToken() async throws {
        AccountServer.answers.withLock { $0 = ["/projects/x/feedback/session": (401, "")] }
        #expect(await accounts.signIn(email: "ada@example.com", code: "000000") == .failure(.wrongCode))
        AccountServer.answers.withLock {
            $0 = ["/projects/x/feedback/session": (403, #"{"error": "not_member"}"#)]
        }
        #expect(await accounts.signIn(email: "ada@example.com", code: "123456") == .failure(.notMember))
        AccountServer.answers.withLock { $0 = ["/projects/x/feedback/session": (429, "")] }
        #expect(await accounts.signIn(email: "ada@example.com", code: "123456") == .failure(.tooMany))
        #expect(FeedbackStore.account == nil)

        AccountServer.answers.withLock {
            $0 = ["/projects/x/feedback/session": (200, Self.session("2099-01-01T00:00:00.000Z"))]
        }
        let session = try await accounts.signIn(email: "ada@example.com", code: "123456").get()
        #expect(session.token == "sff1.ada.signature")
        #expect(session.account.shownName == "Ada Lovelace")
        #expect(FeedbackStore.account == session)
        #expect(accounts.current() == session)
        let (request, _) = try #require(AccountServer.received.withLock { $0.last })
        #expect(request.url == URL(string: "https://api.example.com:8443/projects/x/feedback/session?token=t"))
    }

    @Test func signsOutWhenTheTokenEndedWithoutRenewingIt() throws {
        FeedbackStore.account = try JSONDecoder().decode(
            AccountSession.self, from: Data(Self.session("2000-01-01T00:00:00Z").utf8))
        #expect(accounts.current() == nil)
        #expect(FeedbackStore.account == nil)
        #expect(AccountServer.received.withLock { $0.isEmpty })
    }

    @Test func forgetsAWholeSessionOfSmileyfaceThatABuildBeforeKept() throws {
        let former = #"""
            {"accessToken": "access-1", "refreshToken": "refresh-1", "expiresAt": "2099-01-01T00:00:00Z",
             "account": {"id": "ada-id", "email": "ada@example.com", "name": "Ada Lovelace"}}
            """#
        FeedbackStore.defaults.set(Data(former.utf8), forKey: "smileyface-feedback.account")
        #expect(FeedbackStore.account == nil)
        #expect(FeedbackStore.defaults.data(forKey: "smileyface-feedback.account") == nil)
    }

    @Test func sendsTheFeedbackWithTheTokenAsItsBearer() async throws {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [AccountServer.self]
        let sent = await FeedbackSender(
            url: URL(string: "https://api.example.com/projects/x/feedback"),
            session: URLSession(configuration: configuration)
        ).send(report, screenshot: Data(), token: "sff1.ada.signature")
        #expect(sent)
        let (request, _) = try #require(AccountServer.received.withLock { $0.first })
        #expect(request.value(forHTTPHeaderField: "Authorization") == "Bearer sff1.ada.signature")
    }
}

@Test func theTextsAreTheOnesOfTheLanguageBuiltIn() {
    #expect(SmileyfaceFeedbackTexts.forLanguage("de-AT") == .german)
    #expect(SmileyfaceFeedbackTexts.forLanguage("tr_TR") == .turkish)
    #expect(SmileyfaceFeedbackTexts.forLanguage("fr") == .english)
    #expect(SmileyfaceFeedbackTexts() == .english)
    #expect(
        SmileyfaceFeedbackTexts.english.smileyBody
            == "Click the smiley to share feedback with your team, directly on smileyface.dev.")
    for texts in [SmileyfaceFeedbackTexts.english, .german, .turkish] {
        for child in Mirror(reflecting: texts).children {
            let text = child.value as? String ?? ""
            #expect(!text.trimmingCharacters(in: .whitespaces).isEmpty, "\(child.label ?? "")")
        }
    }
}

@Test func theColorsAreSmileyfacesLightAndDark() {
    let light = Palette.light
    let dark = Palette.dark
    #expect(
        [light.background, light.surface, light.text, light.muted, light.line] == [
            Color(hex: 0xFBFAF6), Color(hex: 0xFFFFFF), Color(hex: 0x141414), Color(hex: 0x5C5C62),
            Color(hex: 0xE4DFD2),
        ])
    #expect(
        [dark.background, dark.surface, dark.text, dark.muted, dark.line] == [
            Color(hex: 0x0A0A0B), Color(hex: 0x111113), Color(hex: 0xEDEDEF), Color(hex: 0xA1A1A6),
            Color(hex: 0x232326),
        ])
    #expect(light.accent == Color(hex: 0xFFC93C) && dark.accent == Color(hex: 0xFFC93C))
    #expect(Palette.of(.dark) == .dark && Palette.of(.light) == .light)
}
#endif
