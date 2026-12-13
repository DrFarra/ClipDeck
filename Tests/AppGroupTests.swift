import XCTest

final class AppGroupTests: XCTestCase {
    func testReadsGroupsFromSignedProfile() {
        let plist = """
        <?xml version="1.0" encoding="UTF-8"?>
        <plist version="1.0"><dict><key>Entitlements</key><dict>
        <key>com.apple.security.application-groups</key><array><string>group.a</string><string>group.b</string></array>
        </dict></dict></plist>
        """
        // Bytes de la envoltura CMS antes y después del XML.
        let profile = Data([0x30, 0x82, 0xFF]) + Data(plist.utf8) + Data([0x00, 0xA0])
        XCTAssertEqual(AppGroup.provisionedGroups(profile: profile), ["group.a", "group.b"])
        XCTAssertNil(AppGroup.provisionedGroups(profile: Data("basura".utf8)))
    }
}
