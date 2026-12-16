import Testing

@Suite("Window titles")
struct TitleTextTests {
    @Test func shortTitlesAreUntouched() {
        #expect(TitleText.middleTruncated("Inbox", maxLength: 10) == "Inbox")
        #expect(TitleText.middleTruncated("1234567890", maxLength: 10) == "1234567890")
    }

    @Test("Long titles lose their middle, keeping start and end")
    func middle() {
        let result = TitleText.middleTruncated("Quarterly report final v3.pages", maxLength: 15)
        #expect(result == "Quarter…3.pages")
        #expect(result.count == 15)
    }

    @Test("Spaces next to the ellipsis are dropped")
    func trimsAroundEllipsis() {
        #expect(TitleText.middleTruncated("Hello there my good friend", maxLength: 13) == "Hello…friend")
    }

    @Test("Emoji and accents are never split")
    func graphemes() {
        let result = TitleText.middleTruncated("👩‍👩‍👧‍👦 Família Ávila 🇧🇷 viagem", maxLength: 9)
        #expect(result.count <= 9)
        #expect(result.hasPrefix("👩‍👩‍👧‍👦"))
        #expect(result.hasSuffix("agem"))
    }

    @Test func tinyLimits() {
        #expect(TitleText.middleTruncated("abcdef", maxLength: 0) == "")
        #expect(TitleText.middleTruncated("abcdef", maxLength: 2) == "…")
        #expect(TitleText.middleTruncated("abcdef", maxLength: 3) == "a…f")
    }

    @Test func untitledWindowsUseTheAppName() {
        #expect(TitleText.display(title: nil, appName: "Preview") == "Preview")
        #expect(TitleText.display(title: "  \n", appName: "Preview") == "Preview")
        #expect(TitleText.display(title: "  Notes.txt ", appName: "Preview") == "Notes.txt")
    }

    @Test func windowCounts() {
        #expect(TitleText.windowCount(total: 1, minimized: 0) == "1 window")
        #expect(TitleText.windowCount(total: 3, minimized: 1) == "3 windows, 1 minimized")
    }
}

@Suite("Apps that never get a preview")
struct ExclusionListTests {
    @Test func matchesIgnoringCaseAndSpaces() {
        let list = ExclusionList(["com.example.Editor"])
        #expect(list.contains("com.example.editor"))
        #expect(list.contains(" COM.EXAMPLE.EDITOR "))
        #expect(!list.contains("com.example.other"))
        #expect(!list.contains(nil))
        #expect(!list.contains(""))
    }

    @Test("Adding twice or adding nothing changes nothing; ids keep their spelling")
    func insertAndRemove() {
        var list = ExclusionList()
        let added = list.insert("com.Example.Zed")
        let again = list.insert("COM.EXAMPLE.ZED")
        let blank = list.insert("   ")
        let second = list.insert("com.example.alpha")
        #expect(added && second)
        #expect(!again && !blank)
        #expect(list.bundleIDs == ["com.example.alpha", "com.Example.Zed"])
        list.remove("com.example.zed")
        #expect(list.bundleIDs == ["com.example.alpha"])
        #expect(!list.contains("com.Example.Zed"))
    }

    @Test("The Dock and TabView itself are always excluded")
    func builtIn() {
        let list = ExclusionList()
        #expect(list.contains("com.apple.dock"))
        #expect(list.contains("io.github.rafabittt.tabview"))
        #expect(list.bundleIDs.isEmpty)
    }

    @Test func duplicatesCollapseOnLoad() {
        #expect(ExclusionList(["a.b", "A.B", "c.d", ""]).bundleIDs == ["a.b", "c.d"])
    }
}
