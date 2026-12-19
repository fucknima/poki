import Foundation
import XCTest
import PiSwiftAI
import PiSwiftAgent
@testable import Poki

/// Offline regression tests for native Go model routing, credentials and session affinity.
final class OpenCodeGoProviderTests: XCTestCase {
    func testProviderIdentityAndDefaults() {
        XCTAssertTrue(ModelProvider.allCases.contains(.opencodeGo))
        XCTAssertEqual(ModelProvider.opencodeGo.rawValue, "opencode-go")
        XCTAssertEqual(ModelProvider.opencodeGo.piProvider, "opencode-go")
        XCTAssertTrue(ModelProvider.opencodeGo.wired)
        XCTAssertFalse(ModelProvider.opencodeGo.signsIn)
        XCTAssertTrue(ModelCatalog.defaults(.opencodeGo).contains("deepseek-v4.1-flash"))
    }

    func testNativeProtocolFamiliesAndExactBases() throws {
        let expectations: [(String, Api, String)] = [
            ("deepseek-v4.1-flash", .openAICompletions, "https://opencode.ai/inference/go/openai/v1"),
            ("gpt-6-luna", .openAIResponses, "https://opencode.ai/inference/go/openai/v1"),
            ("claude-haiku-5-5", .anthropicMessages, "https://opencode.ai/inference/go/anthropic"),
            ("gemini-4-argon", .googleGenerativeAI, "https://opencode.ai/inference/go/google/v1beta"),
        ]
        for (id, api, base) in expectations {
            let model = try XCTUnwrap(ModelProvider.opencodeGo.piModel(id), "Go model not in pinned PiSwift: \(id)")
            XCTAssertEqual(model.provider, "opencode-go", id)
            XCTAssertEqual(model.api, api, id)
            XCTAssertEqual(model.baseUrl, base, id)
        }
        XCTAssertNil(ModelProvider.opencodeGo.piModel("unknown-go-model"))
    }

    func testBearerAuthAndStableSessionHeaders() throws {
        let bearer = PiLoop.goModelAuth(apiKey: "fixture-key")
        XCTAssertEqual(bearer.apiKey, "fixture-key")
        XCTAssertEqual(bearer.headers?["Authorization"] ?? nil, "Bearer fixture-key")
        for id in ["deepseek-v4.1-flash", "gpt-6-luna", "claude-haiku-5-5", "gemini-4-argon"] {
            let model = try XCTUnwrap(ModelProvider.opencodeGo.piModel(id))
            let headers = PiLoop.goSessionHeaders(
                provider: .opencodeGo, model: model, sessionID: "ses_poki_123", headers: bearer.headers)
            XCTAssertEqual(headers?["x-opencode-session"] ?? nil, "ses_poki_123", id)
            XCTAssertEqual(headers?["Authorization"] ?? nil, "Bearer fixture-key", id)
        }
    }

    func testNonGoProviderDoesNotGetGoSessionHeaders() throws {
        let model = try XCTUnwrap(ModelProvider.deepseek.piModel("deepseek-flash"))
        XCTAssertNil(PiLoop.goSessionHeaders(provider: .deepseek, model: model, sessionID: "ses_test", headers: nil))
    }
}
