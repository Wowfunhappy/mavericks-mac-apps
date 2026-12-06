# Fitting into OS X 10.9

Contents
1. Experience rules that apply everywhere
2. Dock
3. Finder, files and the bundle
4. Preferences
5. Notification Center
6. Sharing and Services
7. Drag and drop
8. Pointers
9. Gestures
10. Animation
11. Help
12. Accessibility
13. Internationalization
14. Printing, Colors, Fonts
15. Spotlight, Quick Look, Search Kit
16. Security, multiple users, network, power
17. Features that need Apple signing (iCloud, Game Center, In-App Purchase, push)
18. Calendar, Reminders, Contacts

## 1. Experience rules that apply everywhere

These are concrete rules. The design principles behind them, for use when no rule fits, are in `principles.md`.

- **Spare users housekeeping.** Save for them, restore windows for them, remember their settings. Ask whether the user should have to do a chore at all before designing UI for it.
- **Solutions over features.** Every feature should serve the app's main purpose. Roughly 80 percent of users use a handful of features; make those obvious and keep the rest out of the way.
- **Avoid modes.** People should be able to do things in any order. Use a modal dialog only when something truly must be settled first. When a mode is right (drawing tools, a full-screen task), show clearly which mode is active and make it easy to leave without losing work.
- **Progressive disclosure.** Show the common choices; reveal the rest on request.
- **Everything reversible.** Support Undo broadly. Warn only before the rare action that destroys data unexpectedly and cannot be undone; never before ordinary, expected deletions.
- **Immediate feedback.** Acknowledge every click and keystroke. Show progress for anything slow, with an estimate where possible ("about a minute remaining", "Copying 30 of 850 files"). Show partial results early. If a command can't be done, say why and what would work instead.
- **Standard elements, used correctly.** See `controls.md`.
- **What you see is what you get.** Printed and exported output matches the screen.
- **Ready at once.** No restart, no setup assistant before first use. Ask for information only when it is needed, and take what the system already knows (the user's name and addresses from Contacts, language and formats from system settings).
- **Subtle branding.** The icon and the About window carry the brand. Working windows carry the user's content.
- **Real-world look only where it helps.** Textures and realistic objects are permitted in this era, but only when they make the task clearer and are executed to a professional standard. The default is the plain standard window.

## 2. Dock

- Clicking the Dock icon always yields an active window. Rules by app type are in `app-structure.md`.
- **Dock menu**: optional extra commands via `applicationDockMenu:`; see `menus.md`.
- **Badge**: a number for things waiting for the user (unread, pending). `[[NSApp dockTile] setBadgeLabel:@"3"]`; set it to `nil` at zero, never "0". Update it the moment the user has dealt with the items. Numbers only; don't use it for other kinds of status, and don't draw a look-alike.
- **Bounce**: `[NSApp requestUserAttention:NSCriticalRequest]` only for something that truly needs the user now; `NSInformationalRequest` bounces once. Stop when the user responds.
- Keep new, zoomed and restored windows clear of the Dock (`[[window screen] visibleFrame]` excludes the Dock and menu bar).
- Don't assume the running-app indicator is visible.

## 3. Finder, files and the bundle

- The app is a bundle named `AppName.app` with an `Info.plist` describing it and its document types. Layout and keys are in `building-without-xcode.md`.
- Documents get the right filename extension and are declared in `CFBundleDocumentTypes`. Don't change the creator or type of files the app didn't make.
- Prefer standard formats. For a custom format, provide import and export of standard ones, and consider a Quick Look generator so the Finder can preview the files.
- Show display names (`[[NSFileManager defaultManager] displayNameAtPath:]`), not raw filenames or paths.
- Report sizes in decimal units (`NSByteCountFormatter` with `NSByteCountFormatterCountStyleFile`) so they match the Finder.
- Store the app's own data in `~/Library/Application Support/AppName/`, caches in `~/Library/Caches/`, never in the bundle or loose in the home folder. Don't assume the home folder is on a local disk.
- Don't make users open the Finder to bring content in while in full screen; offer an Open dialog or a source list.

## 4. Preferences

- Few, and only for things people set once. A setting someone would change every session belongs in a menu, toolbar, drawer or panel.
- No preferences that duplicate or override system settings, and none about Auto Save.
- Defaults chosen so most people never open the window.
- Stored with `NSUserDefaults`. Register defaults at launch: `[[NSUserDefaults standardUserDefaults] registerDefaults:@{ … }]`. Inspect from Terminal with `defaults read <bundle id>`.
- Opened only from *AppName* > Preferences… (⌘,). Never a toolbar item. Window rules are in `windows.md`.
- Settings that belong to one document are stored in the document and reached from the File menu under a specific name.

## 5. Notification Center

For telling the user that something happened while they were not looking at the app (a message arrived, a long task finished, an event is due). `NSUserNotification` and `NSUserNotificationCenter`; the app must be a proper bundle with a bundle identifier (it need not be signed).

```objc
NSUserNotification *note = [[NSUserNotification alloc] init];
[note setTitle:@"Import Finished"];
[note setInformativeText:@"12 notes were added to “Work”."];
[[NSUserNotificationCenter defaultUserNotificationCenter] deliverNotification:note];
```

While the app is frontmost the notification goes into Notification Center without a banner, which is the behavior the rules below ask for. (A delegate that returns `YES` from `userNotificationCenter:shouldPresentNotification:` forces the banner; rarely right.)

- The user chooses banner, alert or none, and whether badges and sounds are allowed, in System Preferences. Respect it; don't work around it.
- The message is one or two short lines, sentence-style with ending punctuation, without the app's name (the system adds it), understandable without any buttons, and about the information rather than about what to click.
- One notification per event.
- **Not for errors** or anything that needs a decision; those are alerts in the app.
- Use the alert style only when the user would rather be interrupted than miss it. Give alert buttons action names.
- Offer a sound (a system sound or a short custom one).
- Don't show a notification for something happening in the window the user is looking at; update the window.
- Never build your own floating notice or "toast".

## 6. Sharing and Services

**Sharing** (`NSSharingServicePicker`, `NSSharingService`): for sending the user's content to other people or to social and messaging services.
- A Share button in the toolbar (system Share image) and a matching Share submenu in the File menu, same items, same words.
- System services first, your own after.
- Not for exporting, converting or passing content to another app; those are Export and Action menu commands.

**Services**: the app menu's Services submenu comes free. To offer a service to other apps, declare it under `NSServices` in `Info.plist`; give it a short, specific, title-style name ("Look Up in Dictionary", "Make New Sticky Note"). Don't offer "Open in *AppName*" (the Finder's Open With covers it), and don't use services for sharing.

## 7. Drag and drop

People expect to drag anything they can select: text, images, files, list rows, objects.

- Always provide another way to do the same thing (a menu command, Copy and Paste), except where dragging is the whole point.
- **Move or copy**: within one container (the same window, document or volume) a drag moves. Between containers it copies. Holding Option within a container copies. Read the Option key at the moment of the drop, not at the start.
- Two windows on the same document count as one container.
- **Drag feedback**: after about 3 points of movement, show a translucent image of the item under the pointer for the whole drag. Several items: a combined image with a count badge; update the count if the destination will take only some.
- **Destination feedback**: highlight the target while the pointer is over it, one target at a time. Don't highlight when the drag stays inside its own container. Show an insertion line where the item will land (vertical in text, horizontal between list rows). Change the pointer to copy (+), alias, or not-allowed as appropriate.
- **Drop feedback**: the dropped item ends up selected at its destination. Text keeps its style if the destination supports styles, otherwise takes the style at the insertion point. If the drop starts a process, show its progress. A refused or failed drop zooms back to where it came from.
- Take only what makes sense from what is dropped (a contact dropped on an address field yields just the address).
- Dropping into a window that already has a selection deselects it first; it doesn't replace it.
- A selection stays put (drawn as an inactive selection) when its window is not frontmost, so it can be dragged from a background window.
- Selecting and dragging in one motion works for single items.
- Auto-scroll the destination only when it is also the source and is frontmost.
- If a drop can't be undone, confirm first.
- Drawers: open one when a draggable item nears its edge and it has something to drop on.

## 8. Pointers

Use the standard pointers for their standard meanings (`NSCursor`):

| Pointer | Means |
|---|---|
| Arrow | Default; select, click |
| I-beam | Text can be selected or inserted |
| Crosshair | Precise rectangular selection |
| Pointing hand | A link |
| Open hand / closed hand | Content can be / is being pushed around within its view |
| Resize left, right, left-right, up, down, up-down | An edge or divider can be moved in those directions |
| Copy (arrow with +) | Dropping here copies |
| Alias (arrow with curved arrow) | Dropping here makes an alias |
| Not allowed | Can't drop here |
| Poof | The dragged proxy will disappear if released here |
| Contextual menu | Shown with Control held over something that has a contextual menu |

The spinning wait cursor is the system's and means the app has stopped responding; you never show it. A custom pointer is rarely worth it; if you make one, its hot spot must be obvious.

## 9. Gestures

- Respond to what a gesture means (scroll, magnify, rotate, swipe between pages, smart zoom), not to finger counts. Users can remap them. AppKit delivers them as `scrollWheel:`, `magnifyWithEvent:`, `rotateWithEvent:`, `swipeWithEvent:`, `smartMagnifyWithEvent:`.
- Never intercept system gestures (Mission Control, switching spaces, Launchpad), in full screen or in games.
- Respond live and continuously during the gesture.
- A gesture is never the only way to do something; not everyone has a trackpad.
- Be very reluctant to invent gestures.

## 10. Animation

- Use it to explain: where something went, what a drop will do, that a state changed.
- Keep it quick and subtle. No animation for its own sake, and none added to standard controls doing routine things.
- The system animates sheets, drawers, popovers, minimizing and full screen. Leave those alone.

## 11. Help

Two mechanisms, both standard. Don't invent a third.

**Help tags**: see `text-and-layout.md`.

**Help book**, opened from Help > *AppName* Help and from Help buttons. It is task-oriented: how to accomplish things, not a tour of controls. To ship one without Xcode:

1. Write HTML pages in a folder, for example `Resources/AppName Help/`, with an `index.html` whose head contains `<meta name="AppleTitle" content="AppName Help">`. Give every page a `<title>` and a `<meta name="description" content="…">`; mark a place a Help button should open with `<a name="anchor"></a>`. Help Viewer shows the pages with the browser's default look, so add a small style sheet (`font: 13px "Lucida Grande"`, modest margins).
2. In `Info.plist`: `CFBundleHelpBookFolder` = the folder name, `CFBundleHelpBookName` = the AppleTitle value.
3. Index it, from inside `Resources`: `hiutil -Caf "AppName Help/AppName Help.helpindex" "AppName Help"`. Check the result with `hiutil -Fvf` on the index (lists the pages with their titles and descriptions) and `hiutil -Avf` (lists the anchors). Rerun it whenever a page changes; `build.sh` copies the folder, index included, into the bundle.
4. Install the menu bar with `MVKMenuHelp`. Help > *AppName* Help sends `showHelp:`, which opens the book's `index.html` in Help Viewer with no code of yours. A Help button opens a specific page with `[[NSHelpManager sharedHelpManager] openHelpAnchor:@"anchor" inBook:bookName]`.

Help registration is cached by the system; after changing it, launch the app from the Finder or with `open` (not by running the executable directly), and test that the item opens your book. If the app has no help content, leave the Help menu out rather than shipping one that reports that help isn't available.

## 12. Accessibility

- Everything can be done from the keyboard. Standard controls already support full keyboard access and VoiceOver; custom views must be given the same (`acceptsFirstResponder`, key handling, the `NSAccessibility` protocol methods).
- Set a sensible tab order: `[window setInitialFirstResponder:]` and `setNextKeyView:` chains, or let the window compute it (`setAutorecalculatesKeyViewLoop:YES`).
- Give image-only controls a description: `[[button cell] accessibilitySetOverrideValue:@"Add" forAttribute:NSAccessibilityDescriptionAttribute]`.
- Never convey something by color alone, or by sound alone. Use the system alert sound (`NSBeep()`), which the user may have set to flash the screen.
- Don't override accessibility shortcuts or keyboard-navigation settings.
- Use the real ellipsis character.

## 13. Internationalization

- Keep user-visible strings in `Resources/en.lproj/Localizable.strings` and load them with `NSLocalizedString`. Set `CFBundleDevelopmentRegion` to `en`.
- Whole sentences with placeholders; never sentences assembled from fragments.
- Auto Layout, so longer translations and right-to-left layouts fit.
- Dates, times, numbers, currency and units through formatters.
- No assumptions about address or name formats.
- Avoid images and symbols that are tied to one culture, and text inside images.

## 14. Printing, Colors, Fonts

- **Print**: the standard dialog through `NSPrintOperation`; Page Setup through `NSPageLayout`. Never a custom print dialog. Custom options go in an accessory view titled with the app's name; show a preview of what they do; keep them for things only the app can know about.
- **Colors**: `NSColorWell` and the shared `NSColorPanel`. Never a home-made color picker.
- **Fonts**: the shared `NSFontPanel` through `NSFontManager`. Never a home-made font menu or picker for choosing typefaces.

## 15. Spotlight, Quick Look, Search Kit

- A custom document format should come with a Spotlight importer so its contents are searchable, and a Quick Look generator so it can be previewed. Both are plug-in bundles inside the app; they can be built with `clang -bundle`, but skip them unless the person asks, and say they were skipped.
- Searching inside the app's own documents or database is the app's job (Search Kit or its own index), not Spotlight's.
- An app can run Spotlight queries (`NSMetadataQuery`) to find the user's files instead of making them browse.

## 16. Security, multiple users, network, power

- Passwords and other secrets go in the keychain (Keychain Services), never in preferences or plain files. Password fields show bullets and start empty.
- Don't invent authentication schemes. Code that needs elevated privileges is split into a separate minimal helper.
- Several users may be logged in at once (fast user switching), some with limited privileges. Don't write outside the user's own Library, and include the session in the name of any shared resource (pipes, shared memory, temporary files).
- Network settings change under a running app. Don't cache addresses; discover local services with Bonjour (`NSNetServiceBrowser`) rather than asking for IP addresses. Stay useful offline, and show plainly, without an alert, when a server can't be reached.
- Displays come and go; windows must stay reachable (see `windows.md`).
- Don't poll. An app that is not being used should do nothing at all.
- Don't depend on particular hardware (a specific GPU, keyboard key or pointing device).

## 17. Features that need Apple signing

iCloud document and key-value storage, Game Center, In-App Purchase and push notifications all require entitlements and a provisioning profile issued for an Apple developer account, plus Mac App Store or Developer ID signing. With only the command line tools and no account these cannot be made to work. Don't add UI for them. If the person asks for one, say what is missing.

A locally built, unsigned app runs on the machine that built it. Gatekeeper's default setting blocks unsigned apps that were downloaded, so an app meant for other people needs a Developer ID signature (`codesign` is available; the certificate is not).

Design rules, should these become available: iCloud is the default save location with "On My Mac" as the alternative, storage is used only for the user's own content, and conflicts are shown only when they can't be resolved silently. Game Center and purchase confirmation use the system's own UI unchanged.

## 18. Calendar, Reminders, Contacts

- Reading the user's data through Event Kit or the Address Book framework saves them retyping. On 10.9 the system asks the user for permission the first time; the app must work if they refuse.
- Never create, change or delete events, reminders or contacts without the user asking for it, and say clearly what a bulk change will do first.
- Show only the fields the app needs, and call the window something meaningful ("Addresses"), not a developer term.
