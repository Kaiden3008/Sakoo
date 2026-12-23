import Foundation
#if !ARCHIVE_TEST
import UIKit
import AuthenticationServices
#endif
import CryptoKit
import CommonCrypto
import Security

private struct HTTPStatusError: Error { let code: Int }
private struct DriveError: LocalizedError {
    let message: String
    init(_ text: String) { message = text }
    var errorDescription: String? { message }
}

private struct Account: Codable {
    var id, email, name, refresh, client: String
    var drive: Bool
    var password: String?
    var revision: String?
    var last: Date?
    var slots = [String]()
    var cursor = 0
}

private func url64(_ data: Data) -> String {
    data.base64EncodedString().replacingOccurrences(of:"+",with:"-")
        .replacingOccurrences(of:"/",with:"_").replacingOccurrences(of:"=",with:"")
}
private func randomBytes(_ count: Int) throws -> Data {
    var bytes = [UInt8](repeating:0,count:count)
    guard SecRandomCopyBytes(kSecRandomDefault,count,&bytes) == errSecSuccess else {
        throw DriveError("Gagal menyiapkan keamanan.")
    }
    return Data(bytes)
}

// Same archive as local exports. Keep the saved passphrase inside the native layer.
private func sealArchive(_ body: String, password: String) throws -> Data {
    let data = Data(body.utf8)
    guard data.count <= 20_000_000 else { throw DriveError("Jurnal melebihi 20 MB.") }
    let salt = [UInt8](try randomBytes(16))
    var key = [UInt8](repeating:0,count:32)
    defer { for i in key.indices { key[i] = 0 } }
    let status = password.withCString {
        CCKeyDerivationPBKDF(CCPBKDFAlgorithm(kCCPBKDF2),$0,password.utf8.count,salt,16,
            CCPseudoRandomAlgorithm(kCCPRFHmacAlgSHA256),600000,&key,32)
    }
    guard status == kCCSuccess else { throw DriveError("Gagal mengenkripsi.") }
    let format = "Sakoo/v1/PBKDF2-SHA256/600000/AES-256-GCM"
    let box = try AES.GCM.seal(data,using:SymmetricKey(data:key),authenticating:Data(format.utf8))
    let iv = Data(box.nonce).base64EncodedString()
    let cipher = (box.ciphertext + box.tag).base64EncodedString()
    let packet = #"{"format":"\#(format)","salt":"\#(Data(salt).base64EncodedString())","iv":"\#(iv)","ciphertext":"\#(cipher)"}"#
    let checksum = SHA256.hash(data:Data(packet.utf8)).map { String(format:"%02x",$0) }.joined()
    return Data((String(packet.dropLast()) + #","checksum":"\#(checksum)"}"#).utf8)
}

#if !ARCHIVE_TEST
@MainActor final class Drive: NSObject, ASWebAuthenticationPresentationContextProviding {
    private var browser: ASWebAuthenticationSession?
    private weak var window: UIWindow?
    private var busy = false
    private var client: String { Bundle.main.object(forInfoDictionaryKey:"GoogleClientID") as? String ?? "" }
    private let scope = "https://www.googleapis.com/auth/drive.appdata"
    private let api = "https://www.googleapis.com/drive/v3/files"
    private let network = URLSession(configuration:.ephemeral)
    private let keyError = DriveError("Keychain tidak tersedia. Buka kunci iPhone lalu coba lagi.")
    private let loginError = DriveError("Hubungkan ulang Google dengan akun yang sama.")
    private var query: [String:Any] {
        [kSecClass as String:kSecClassGenericPassword,kSecAttrService as String:"Sakoo.Google.v1",
         kSecAttrAccount as String:"account"]
    }
    private func read() throws -> Account? {
        var q = query
        q[kSecReturnData as String] = true
        var result: CFTypeRef?
        let code = SecItemCopyMatching(q as CFDictionary,&result)
        if code == errSecItemNotFound { return nil }
        guard code == errSecSuccess, let data = result as? Data else { throw keyError }
        return try JSONDecoder().decode(Account.self,from:data)
    }
    private func save(_ account: Account?) throws {
        if let account {
            let attrs: [String:Any] = [kSecValueData as String:try JSONEncoder().encode(account),
                kSecAttrAccessible as String:kSecAttrAccessibleWhenUnlockedThisDeviceOnly]
            let status = SecItemUpdate(query as CFDictionary,attrs as CFDictionary)
            if status == errSecItemNotFound {
                guard SecItemAdd(query.merging(attrs){_,v in v} as CFDictionary,nil)==errSecSuccess else { throw keyError }
            } else if status != errSecSuccess { throw keyError }
        } else {
            let status = SecItemDelete(query as CFDictionary)
            guard status == errSecSuccess || status == errSecItemNotFound else { throw keyError }
        }
    }
    func presentationAnchor(for session: ASWebAuthenticationSession) -> ASPresentationAnchor {
        window ?? UIWindow()
    }
    private func encode(_ fields:[String:String]) -> String {
        let allowed = CharacterSet.alphanumerics.union(CharacterSet(charactersIn:"-._~"))
        return fields.map { $0.key + "=" + ($0.value.addingPercentEncoding(withAllowedCharacters:allowed) ?? "") }.joined(separator:"&")
    }
    private func request(_ url:String, _ token:String? = nil, method:String = "GET",
                         body:Data? = nil, type:String = "application/json") async throws -> Data {
        guard let address = URL(string:url) else { throw DriveError("Alamat Google tidak valid.") }
        var req = URLRequest(url:address,timeoutInterval:45)
        req.httpMethod = method
        req.httpBody = body
        if let token { req.setValue("Bearer "+token,forHTTPHeaderField:"Authorization") }
        if body != nil { req.setValue(type,forHTTPHeaderField:"Content-Type") }
        let (data,res) = try await network.data(for:req)
        let status = (res as? HTTPURLResponse)?.statusCode ?? 0
        if status == 404 { throw HTTPStatusError(code:status) }
        if [400,401].contains(status) { throw loginError }
        if status == 403 { throw DriveError("Cek izin Drive, kuota dan Google Drive API.") }
        guard (200..<300).contains(status) else { throw DriveError("Google gagal merespons (\(status)). Coba lagi.") }
        return data
    }
    private func json(_ data:Data) throws -> [String:Any] {
        guard let obj = try JSONSerialization.jsonObject(with:data) as? [String:Any] else { throw loginError }
        return obj
    }
    private func tokens(_ params:[String:String]) async throws -> [String:Any] {
        var fields = params
        fields["client_id"] = client
        return try json(await request("https://oauth2.googleapis.com/token",method:"POST",
            body:Data(encode(fields).utf8),type:"application/x-www-form-urlencoded"))
    }
    private func login(_ prior: Account?, drive:Bool) async throws -> Account {
        guard !client.isEmpty else { throw DriveError("OAuth belum dikonfigurasi pada build ini.") }
        let scheme = client.split(separator:".").reversed().joined(separator:".")
        let redirect = scheme + ":/oauthredirect"
        let verifier = url64(try randomBytes(48)), state = url64(try randomBytes(32))
        let challenge = url64(Data(SHA256.hash(data:Data(verifier.utf8))))
        let params = ["client_id":client,"redirect_uri":redirect,"response_type":"code",
            "scope":"openid email profile" + (drive ? " "+scope : ""),
            "state":state,"code_challenge":challenge,"code_challenge_method":"S256",
            "prompt":"select_account consent","access_type":"offline"]
        let url = URL(string:"https://accounts.google.com/o/oauth2/v2/auth?"+encode(params))!
        let callback: URL = try await withCheckedThrowingContinuation { continuation in
            let session = ASWebAuthenticationSession(url:url,callbackURLScheme:scheme) { url,_ in
                if let url { continuation.resume(returning:url) }
                else { continuation.resume(throwing:DriveError("Login dibatalkan.")) }
            }
            browser = session
            session.presentationContextProvider = self
            if !session.start() { continuation.resume(throwing:DriveError("Tidak bisa membuka login Google.")) }
        }
        browser = nil
        let items = URLComponents(url:callback,resolvingAgainstBaseURL:false)?.queryItems ?? []
        guard callback.scheme == scheme, callback.path == "/oauthredirect",
            items.first(where:{$0.name=="state"})?.value == state,
            let code = items.first(where:{$0.name=="code"})?.value else { throw loginError }
        let response = try await tokens(["code":code,"code_verifier":verifier,"redirect_uri":redirect,"grant_type":"authorization_code"])
        guard let access = response["access_token"] as? String, let refresh = response["refresh_token"] as? String else { throw loginError }
        if drive && !(response["scope"] as? String ?? "").split(separator:" ").contains(Substring(scope)) {
            throw DriveError("Izin folder aplikasi Drive diperlukan.")
        }
        let user = try json(await request("https://openidconnect.googleapis.com/v1/userinfo",access))
        guard let id = user["sub"] as? String,let email = user["email"] as? String,
              user["email_verified"] as? Bool == true else { throw loginError }
        if let prior, prior.id != id { throw DriveError("Akun berbeda. Pilih akun yang terhubung atau keluar dulu.") }
        var account = prior ?? Account(id:id,email:email,name:"",refresh:refresh,client:client,drive:drive)
        account.email = email
        account.name = user["name"] as? String ?? email
        account.refresh = refresh
        account.client = client
        account.drive = drive
        return account
    }
    private func validID(_ id:String) -> Bool {
        id.range(of:"^[a-zA-Z0-9_-]+$",options:.regularExpression) != nil
    }
    private func upload(_ payload:Data, token:String, account:inout Account) async throws {
        let endpoint = "https://www.googleapis.com/upload/drive/v3/files"
        // Rotate only this installation's own five slots, after a successful initial upload.
        if account.slots.count >= 5 {
            let id = account.slots[account.cursor]
            do {
                _ = try await request(endpoint+"/"+id+"?uploadType=media",token,method:"PATCH",body:payload)
                account.cursor = (account.cursor+1)%5
                return
            } catch {
                if (error as? HTTPStatusError)?.code != 404 { throw error }
                account.slots.remove(at:account.cursor)
                account.cursor = 0
            }
        }
        let boundary = UUID().uuidString
        var body = Data("--\(boundary)\r\nContent-Type: application/json\r\n\r\n{\"name\":\"Sakoo.json\",\"parents\":[\"appDataFolder\"]}\r\n--\(boundary)\r\nContent-Type: application/json\r\n\r\n".utf8)
        body.append(payload)
        body.append(Data("\r\n--\(boundary)--\r\n".utf8))
        let result = try json(await request(endpoint+"?uploadType=multipart&fields=id",token,method:"POST",body:body,type:"multipart/related; boundary="+boundary))
        guard let id = result["id"] as? String, validID(id) else { throw loginError }
        account.slots.append(id)
    }
    private func status(_ account:Account?) -> [String:Any] {
        ["configured":!client.isEmpty,"bundle":Bundle.main.bundleIdentifier ?? "",
         "email":account?.email ?? "","name":account?.name ?? "","drive":account?.drive ?? false,
         "auto":account?.password != nil,"rev":account?.revision ?? "",
         "last":account?.last?.timeIntervalSince1970 ?? 0]
    }
    func run(_ info:[String:Any],window:UIWindow?) async throws -> [String:Any] {
        guard let op = info["op"] as? String else { throw loginError }
        self.window = window
        var stored = try read()
        // Keychain may survive an uninstall. Never link a fresh journal silently.
        if !UserDefaults.standard.bool(forKey:"driveInstall") && stored != nil {
            try save(nil)
            stored = nil
        }
        if op == "status" { return status(stored) }
        guard !busy else { throw DriveError("Tunggu proses Google selesai.") }
        busy = true
        defer { busy = false; browser = nil }
        if op == "logout" {
            try save(nil)
            UserDefaults.standard.removeObject(forKey:"driveInstall")
            return status(nil)
        }
        if op == "login" || op == "authorize" {
            let next = try await login(stored,drive:op == "authorize" || stored?.drive == true)
            try save(next)
            UserDefaults.standard.set(true,forKey:"driveInstall")
            return status(next)
        }
        guard var account = stored, account.drive, account.client == client,
              info["email"] as? String == account.email else { throw loginError }
        if op == "stop" {
            account.password = nil
            try save(account)
            return status(account)
        }
        let response = try await tokens(["refresh_token":account.refresh,"grant_type":"refresh_token"])
        guard let token = response["access_token"] as? String else { throw loginError }
        if op == "list" {
            let args = encode(["spaces":"appDataFolder","q":"name = 'Sakoo.json' and trashed = false",
                "orderBy":"modifiedTime desc","fields":"files(id,modifiedTime,size)","pageSize":"30"])
            let list = try json(await request(api+"?"+args,token))
            return ["files":list["files"] as? [[String:Any]] ?? []]
        }
        if op == "download",let id = info["id"] as? String,validID(id) {
            let data = try await request(api+"/"+id+"?alt=media",token)
            guard data.count <= 27_000_000, let text = String(data:data,encoding:.utf8) else {
                throw DriveError("Cadangan tidak valid.")
            }
            return ["archive":text]
        }
        guard op == "enable" || op == "upload",let body = info["body"] as? String,
              let rev = info["rev"] as? String,
              let pass = (op == "enable" ? info["password"] as? String : account.password),
              pass.utf8.count >= 12 else { throw loginError }
        let data = try await Task.detached(priority:.utility) { try sealArchive(body,password:pass) }.value
        try await upload(data,token:token,account:&account)
        account.password = pass
        account.last = Date()
        account.revision = rev
        try save(account)
        return status(account)
    }
}
#endif
