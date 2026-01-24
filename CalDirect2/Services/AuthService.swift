//
//  AuthService.swift
//  CalDirect2
//
//  认证服务 - Sign in with Apple + Supabase
//

import AuthenticationServices
import CryptoKit
import SwiftUI
import Supabase

// 认证状态
enum AuthState {
    case loading
    case authenticated(AppUser)
    case unauthenticated
    case error(Error)
}

// 认证错误
enum AuthError: LocalizedError {
    case signInCancelled
    case signInFailed(Error)
    case tokenNotFound
    case userNotFound
    case networkError
    case supabaseError(Error)

    var errorDescription: String? {
        switch self {
        case .signInCancelled:
            return "登录已取消"
        case .signInFailed(let error):
            return "登录失败: \(error.localizedDescription)"
        case .tokenNotFound:
            return "无法获取认证令牌"
        case .userNotFound:
            return "用户不存在"
        case .networkError:
            return "网络连接失败"
        case .supabaseError(let error):
            return "服务错误: \(error.localizedDescription)"
        }
    }
}

// 认证服务
@MainActor
class AuthService: NSObject, ObservableObject {
    @Published var authState: AuthState = .loading

    private var currentNonce: String?
    private let supabase: SupabaseClient

    override init() {
        // 配置 Supabase 客户端选项，启用新的 session 行为
        // 本地存储的 session 始终会被发出
        // 如果需要验证 session 有效性，需要额外检查 session.isExpired
        self.supabase = SupabaseClient(
            supabaseURL: AppConfig.supabaseURL,
            supabaseKey: AppConfig.supabaseAnonKey,
            options: .init(
                auth: .init(
                    emitLocalSessionAsInitialSession: true
                )
            )
        )
        super.init()
        // UI 测试期间使用模拟用户，直接显示主界面
        let mockUser = AppUser(
            id: "mock-user-id",
            email: "test@example.com",
            displayName: "测试用户",
            appleUserId: "test-apple-id",
            subscriptionTier: .premium,
            isActive: true,
            createdAt: Date(),
            updatedAt: Date()
        )
        authState = .authenticated(mockUser)
    }

    // 检查现有会话
    private func checkExistingSession() async {
        do {
            // 尝试获取当前用户
            let user = try await supabase.auth.user()
            let appUser = try await fetchUserProfile(userId: user.id.uuidString)
            authState = .authenticated(appUser)
        } catch {
            authState = .unauthenticated
        }
    }

    // 获取用户资料
    private func fetchUserProfile(userId: String) async throws -> AppUser {
        let response: [Profile] = try await supabase.database
            .from(AppConfig.Tables.profiles)
            .select()
            .eq("id", value: userId)
            .execute()
            .value

        guard let profile = response.first else {
            throw AuthError.userNotFound
        }

        return AppUser(
            id: profile.id,
            email: profile.email,
            displayName: profile.display_name,
            appleUserId: profile.apple_id,
            subscriptionTier: AppUser.SubscriptionTier(rawValue: profile.subscription_tier) ?? .free,
            isActive: profile.is_active,
            createdAt: ISO8601DateFormatter().date(from: profile.created_at) ?? Date(),
            updatedAt: ISO8601DateFormatter().date(from: profile.updated_at) ?? Date()
        )
    }

    // 创建用户资料
    private func createUserProfile(
        appleUserId: String,
        email: String?,
        displayName: String?
    ) async throws -> AppUser {
        let dateFormatter = ISO8601DateFormatter()
        dateFormatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]

        let profile = Profile(
            id: UUID().uuidString,
            apple_id: appleUserId,
            email: email,
            display_name: displayName,
            subscription_tier: "free",
            is_active: true,
            created_at: dateFormatter.string(from: Date()),
            updated_at: dateFormatter.string(from: Date())
        )

        let response: [Profile] = try await supabase.database
            .from(AppConfig.Tables.profiles)
            .insert(profile)
            .select()
            .execute()
            .value

        guard let createdProfile = response.first else {
            throw AuthError.userNotFound
        }

        return AppUser(
            id: createdProfile.id,
            email: createdProfile.email,
            displayName: createdProfile.display_name,
            appleUserId: createdProfile.apple_id,
            subscriptionTier: .free,
            isActive: true,
            createdAt: Date(),
            updatedAt: Date()
        )
    }

    // 执行 Sign in with Apple
    func signInWithApple() {
        let nonce = randomNonceString()
        currentNonce = nonce

        let request = ASAuthorizationAppleIDProvider().createRequest()
        request.requestedScopes = [.fullName, .email]
        request.nonce = sha256(nonce)

        let authorizationController = ASAuthorizationController(authorizationRequests: [request])
        authorizationController.delegate = self
        authorizationController.presentationContextProvider = self
        authorizationController.performRequests()
    }

    // 登出
    func signOut() {
        Task {
            try? await supabase.auth.signOut()
            authState = .unauthenticated
        }
    }

    // 删除账号
    func deleteAccount() async throws {
        guard case .authenticated(let user) = authState else {
            throw AuthError.userNotFound
        }

        // 删除用户的 profile
        try await supabase.database
            .from(AppConfig.Tables.profiles)
            .delete()
            .eq("id", value: user.id)
            .execute()

        // TODO: 调用 Cloudflare 清除缓存

        authState = .unauthenticated
    }
}

// MARK: - ASAuthorizationControllerDelegate
extension AuthService: ASAuthorizationControllerDelegate {
    func authorizationController(
        controller: ASAuthorizationController,
        didCompleteWithAuthorization authorization: ASAuthorization
    ) {
        guard let appleIDCredential = authorization.credential as? ASAuthorizationAppleIDCredential,
              let nonce = currentNonce else {
            authState = .error(AuthError.tokenNotFound)
            return
        }

        guard let appleIDToken = appleIDCredential.identityToken else {
            authState = .error(AuthError.tokenNotFound)
            return
        }

        guard let idTokenString = String(data: appleIDToken, encoding: .utf8) else {
            authState = .error(AuthError.tokenNotFound)
            return
        }

        // 获取用户信息
        let email = appleIDCredential.email
        let displayName = [appleIDCredential.fullName?.givenName, appleIDCredential.fullName?.familyName]
            .compactMap { $0 }
            .joined(separator: " ")
        let appleUserId = appleIDCredential.user

        Task {
            await handleAppleSignInSuccess(
                appleUserId: appleUserId,
                email: email,
                displayName: displayName.isEmpty ? nil : displayName,
                idToken: idTokenString
            )
        }
    }

    func authorizationController(
        controller: ASAuthorizationController,
        didCompleteWithError error: Error
    ) {
        if (error as? ASAuthorizationError)?.code == .canceled {
            authState = .unauthenticated
        } else {
            authState = .error(AuthError.signInFailed(error))
        }
    }

    private func handleAppleSignInSuccess(
        appleUserId: String,
        email: String?,
        displayName: String?,
        idToken: String
    ) async {
        do {
            // 使用 Apple ID Token 与 Supabase 进行认证
            let signInResult = try await supabase.auth.signInWithIdToken(
                credentials: .init(
                    provider: .apple,
                    idToken: idToken
                )
            )

            // 尝试获取用户资料
            let userId = signInResult.user.id.uuidString

            do {
                // 检查用户是否已存在
                let appUser = try await fetchUserProfile(userId: userId)
                authState = .authenticated(appUser)
            } catch {
                // 用户不存在，创建新用户
                let newUser = try await createUserProfile(
                    appleUserId: appleUserId,
                    email: email,
                    displayName: displayName
                )
                authState = .authenticated(newUser)
            }
        } catch {
            authState = .error(AuthError.supabaseError(error))
        }
    }
}

// MARK: - ASAuthorizationControllerPresentationContextProviding
extension AuthService: ASAuthorizationControllerPresentationContextProviding {
    func presentationAnchor(for controller: ASAuthorizationController) -> ASPresentationAnchor {
        guard let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
              let window = windowScene.windows.first else {
            return UIWindow()
        }
        return window
    }
}

// MARK: - Nonce Helpers
extension AuthService {
    private func randomNonceString(length: Int = 32) -> String {
        precondition(length > 0)
        let charset: [Character] = Array("0123456789ABCDEFGHIJKLMNOPQRSTUVXYZabcdefghijklmnopqrstuvwxyz-._")
        var result = ""
        var remainingLength = length

        while remainingLength > 0 {
            let randoms: [UInt8] = (0..<16).map { _ in
                var random: UInt8 = 0
                _ = SecRandomCopyBytes(kSecRandomDefault, 1, &random)
                return random
            }

            for random in randoms {
                if remainingLength == 0 {
                    break
                }
                if random < charset.count {
                    result.append(charset[Int(random)])
                    remainingLength -= 1
                }
            }
        }

        return result
    }

    private func sha256(_ input: String) -> String {
        let inputData = Data(input.utf8)
        let hashedData = SHA256.hash(data: inputData)
        let hashString = hashedData.compactMap {
            String(format: "%02x", $0)
        }.joined()

        return hashString
    }
}

// MARK: - Profile Model for Supabase
struct Profile: Codable {
    let id: String
    let apple_id: String
    let email: String?
    let display_name: String?
    let subscription_tier: String
    let is_active: Bool
    let created_at: String
    let updated_at: String
}
