import Foundation
public enum ActionCatalog {
    public static let media: [Action] = [
        Action(id: "previous", name: "Previous Track", icon: "backward.end.fill", kind: .media, argument: "previous"),
        Action(id: "play", name: "Play / Pause", icon: "playpause.fill", kind: .media, argument: "play"),
        Action(id: "next", name: "Next Track", icon: "forward.end.fill", kind: .media, argument: "next")]
    public static func key(_ id: String, _ name: String, _ code: UInt16, _ mods: [String] = ["command"], _ icon: String = "command") -> Action {
        Action(id: id, name: name, icon: icon, keyCode: code, modifiers: mods)
    }
    public static let all: [Action] = media + [
        key("copy", "Copy", 8), key("paste", "Paste", 9), key("cut", "Cut", 7), key("undo", "Undo", 6), key("redo", "Redo", 6, ["command","shift"]), key("selectAll", "Select All", 0), key("find", "Find", 3),
        key("newTab", "New Tab", 17), key("closeTab", "Close Tab", 13), key("nextTab", "Next Tab", 48, ["control"]), key("previousTab", "Previous Tab", 48, ["control","shift"]), key("reopen", "Reopen Closed Tab", 17, ["command","shift"]),
        key("back", "Back", 33), key("forward", "Forward", 30), key("reload", "Reload", 15), key("minimize", "Minimize Window", 46), key("fullScreen", "Full Screen", 3, ["control","command"]), key("lastApp", "Switch to Last App", 48),
        key("spotlight", "Spotlight", 49), key("mission", "Mission Control", 126, ["control"]), key("windows", "App Windows", 125, ["control"]), key("desktop", "Show Desktop", 103, []),
        key("lock", "Lock Screen", 12, ["control","command"]), key("screenshot", "Full Screenshot", 20, ["command","shift"]), key("selection", "Selected Screenshot", 21, ["command","shift"]), key("clipboardShot", "Screenshot to Clipboard", 20, ["command","shift","control"]),
        key("build", "Build", 11), key("run", "Run", 15), key("stop", "Stop", 47), key("definition", "Jump to Definition", 38, ["control","command"]), key("references", "Find References", 3, ["control","shift","command"]),
        key("newFolder", "New Folder", 45, ["command","shift"]), key("quickLook", "Quick Look", 49, []), key("rename", "Rename", 36, []), key("info", "Get Info", 34), key("trash", "Move to Trash", 51), key("reader", "Reader", 15, ["command","shift"]),
        Action(id: "mute", name: "Mute", icon: "speaker.slash", kind: .media, argument: "mute"),
        Action(id: "volumeUp", name: "Volume Up", icon: "speaker.plus", kind: .media, argument: "volumeUp"),
        Action(id: "volumeDown", name: "Volume Down", icon: "speaker.minus", kind: .media, argument: "volumeDown"),
        Action(id: "url", name: "Open URL", icon: "link", kind: .openURL, argument: "https://example.com"),
        Action(id: "file", name: "Open File / Folder", icon: "folder", kind: .openFile),
        Action(id: "app", name: "Open Application", icon: "app", kind: .openApplication),
        Action(id: "text", name: "Type Text", icon: "text.cursor", kind: .text),
        Action(id: "shortcut", name: "Run macOS Shortcut", icon: "square.stack.3d.up", kind: .shortcut),
        Action(id: "customKey", name: "Custom Keyboard Shortcut", keyCode: 0),
        Action(id: "brightness", name: "Screen Brightness — unavailable", kind: .unavailable),
        Action(id: "keyboardBrightness", name: "Keyboard Brightness — unavailable", kind: .unavailable)
    ]
    public static func action(_ id: String) -> Action { all.first { $0.id == id } ?? all[0] }
    public static let sliderActions = ["volume", "scroll", "zoom", "applications", "tabs", "desktops", "undoRedo", "brightness", "keyboardBrightness", "playbackPosition", "customA", "customB"]
    public static func sliderAvailable(_ id: String) -> Bool { ["volume","scroll","zoom","applications","tabs","desktops","undoRedo"].contains(id) }
}
public enum TemplateLibrary {
    public static let all: [Layout] = {
        let apps: [(String,String,String)] = [
            ("Claude","com.anthropic.claudefordesktop","writing"), ("ChatGPT","com.openai.chat","writing"), ("Codex","com.openai.codex","code"),
            ("Safari","com.apple.Safari","browser"), ("Chrome","com.google.Chrome","browser"), ("Xcode","com.apple.dt.Xcode","xcode"), ("VS Code","com.microsoft.VSCode","code"), ("Grok Build / Cursor","com.todesktop.230313mzl4w4u92","code"),
            ("Terminal","com.apple.Terminal","writing"), ("Finder","com.apple.finder","finder"), ("Mail","com.apple.mail","writing"), ("Notes","com.apple.Notes","writing"), ("Messages","com.apple.MobileSMS","writing"),
            ("Music","com.apple.Music","media"), ("Spotify","com.spotify.client","media"), ("Photos","com.apple.Photos","visual"), ("Pages","com.apple.iWork.Pages","writing"), ("Keynote","com.apple.iWork.Keynote","visual"), ("Numbers","com.apple.iWork.Numbers","writing"),
            ("Final Cut Pro","com.apple.FinalCut","visual"), ("Logic Pro","com.apple.logic10","visual"), ("Figma","com.figma.Desktop","visual"), ("Photoshop","com.adobe.Photoshop","visual"), ("Premiere Pro","com.adobe.PremierePro","visual"), ("After Effects","com.adobe.AfterEffects","visual"),
            ("Slack","com.tinyspeck.slackmacgap","writing"), ("Zoom","us.zoom.xos","everyday"), ("Notion","notion.id","writing"), ("Word","com.microsoft.Word","writing"), ("Excel","com.microsoft.Excel","writing"), ("PowerPoint","com.microsoft.Powerpoint","visual")]
        let general: [(String,String,String)] = [("Media","","media"),("Everyday","","everyday"),("Windows and Spaces","","windows"),("Browsing","","browser"),("Writing","","writing"),("Reading","","reading"),("Screenshots","","screenshots"),("Presenter","","visual"),("Video","","media"),("Mac Controls","","windows"),("Minimal","","minimal")]
        let mappings = ["writing": ["undo","redo","copy","paste","selectAll","find"], "code": ["find","undo","redo","newTab","closeTab"], "xcode": ["build","run","stop","find","definition","references"], "browser": ["back","forward","reload","newTab","closeTab","reopen","previousTab","nextTab"], "finder": ["newFolder","quickLook","copy","paste","rename","info","trash"], "media": ["previous","play","next","mute"], "visual": ["undo","redo","copy","paste","fullScreen"], "everyday": ["copy","paste","spotlight","lastApp"], "windows": ["mission","windows","desktop","minimize","fullScreen"], "reading": ["find","back","forward","reader"], "screenshots": ["screenshot","selection","clipboardShot"], "minimal": ["play"]]
        return (apps + general).map { name, bundle, group in
            var layout = Layout(name: name, buttons: (mappings[group] ?? ["copy"]).map { PadButton(ActionCatalog.action($0)) })
            layout.bundleIDs = bundle.isEmpty ? [] : [bundle]
            if ["writing","code","xcode"].contains(group) { layout.left.actionID = "undoRedo" }
            if group == "browser" { layout.right.actionID = "tabs"; layout.bottom.actionID = "zoom" }
            return layout
        }
    }()
}
