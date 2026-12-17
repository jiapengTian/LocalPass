import Foundation

// MARK: - 加密备份

enum BackupError: LocalizedError {
    case notABackup
    case wrongPasswordOrDamaged
    case verificationFailed

    var errorDescription: String? {
        switch self {
        case .notABackup: return "这不是一个有效的私钥库备份文件。"
        case .wrongPasswordOrDamaged: return "备份密码不正确，或文件已损坏。"
        case .verificationFailed: return "导出的备份校验没通过，请重新导出。"
        }
    }

    static func describe(_ error: Error) -> String {
        if let localized = error as? LocalizedError, let description = localized.errorDescription {
            return description
        }
        return error.localizedDescription
    }
}

struct BackupEnvelope: Codable {
    var format: String
    var version: Int
    var app: String
    var createdAt: Date
    var kdf: String
    var iterations: Int
    var salt: Data
    var nonce: Data
    var cipher: Data
    var tag: Data
}

/// 导出后的回读校验结果
struct BackupVerification: Equatable {
    var itemCount: Int
    var mediaCount: Int
    var categoryCount: Int
    var fileBytes: Int
}

enum BackupService {

    static let fileExtension = "lpbk"

    /// 导出后自检：把写到磁盘的文件读回来，用同一个备份密码走一遍完整恢复流程，
    /// 再和导出时的快照逐字节比对，确认文件可解密、内容没有缺漏。
    static func verify(fileData: Data, password: String, matching expected: VaultContent) throws -> BackupVerification {
        let restored: VaultContent
        do {
            restored = try restore(data: fileData, password: password)
        } catch {
            throw BackupError.verificationFailed
        }
        let expectedPlain = try VaultCodec.encode(expected)
        let restoredPlain = try VaultCodec.encode(restored)
        guard expectedPlain == restoredPlain else {
            throw BackupError.verificationFailed
        }
        return BackupVerification(
            itemCount: restored.items.count,
            mediaCount: restored.media.count,
            categoryCount: restored.categories.count,
            fileBytes: fileData.count
        )
    }

    static func makeBackupFileData(content: VaultContent, password: String) throws -> Data {
        try VaultPolicy.validatePassword(password)
        let salt = try CryptoUtils.randomBytes(16)
        let key = try CryptoUtils.pbkdf2SHA256(
            password: password,
            salt: salt,
            iterations: KDFProfile.backup,
            keyLength: 32
        )
        let box = try AESGCM.encrypt(try VaultCodec.encode(content), key: key)
        let envelope = BackupEnvelope(
            format: "LocalPass-Backup",
            version: 1,
            app: "LocalPass",
            createdAt: Date(),
            kdf: "PBKDF2-HMAC-SHA256",
            iterations: KDFProfile.backup,
            salt: salt,
            nonce: box.nonce,
            cipher: box.cipher,
            tag: box.tag
        )
        return try VaultCodec.encode(envelope)
    }

    static func restore(data: Data, password: String) throws -> VaultContent {
        guard let envelope = try? VaultCodec.decode(BackupEnvelope.self, from: data),
              envelope.format == "LocalPass-Backup" else {
            throw BackupError.notABackup
        }
        let key = try CryptoUtils.pbkdf2SHA256(
            password: password,
            salt: envelope.salt,
            iterations: envelope.iterations,
            keyLength: 32
        )
        do {
            let plaintext = try AESGCM.decrypt(
                cipher: envelope.cipher,
                nonce: envelope.nonce,
                tag: envelope.tag,
                key: key
            )
            return try VaultCodec.decode(VaultContent.self, from: plaintext)
        } catch {
            throw BackupError.wrongPasswordOrDamaged
        }
    }

    static func suggestedFileName() -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyyMMdd-HHmm"
        return "LocalPass-\(formatter.string(from: Date())).\(fileExtension)"
    }
}
