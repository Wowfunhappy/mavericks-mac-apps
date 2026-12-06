# Controls

Contents
1. Rules for all controls
2. Where each control may be used
3. Buttons
4. Selection controls
5. Indicators
6. Text controls
7. View controls
8. Light-content controls
9. Controls not to use

Class and constant names are those of the 10.9 SDK. `MVKControls.m` in the templates creates the common ones with the right style, size and font.

## 1. Rules for all controls

- Use the system's controls. They are familiar, they draw correctly at every resolution, and they are what makes an app look like a Mavericks app.
- Use each control only for its documented job. Don't give a standard control a new behavior, and don't draw a custom control that looks or acts like a standard one. A custom control is justified only by a behavior no standard control offers, and then it should look clearly different. Don't copy controls from other platforms.
- **One control size per window**: regular in ordinary windows; small (or, rarely, mini) in panels and tight panes. All panes of one window use the same size.
- Don't change a control's height. Most are fixed-height per size; stretching one vertically can change its style. Widen freely.
- Use the font that belongs to the control's size: system font 13 for regular, 11 for small, 9 for mini. Set it yourself: an `NSButton`, `NSTextField`, `NSSearchField` or `NSComboBox` made in code starts with the system font at 12 points, which belongs to no control size (`NSPopUpButton` and `NSSegmentedControl` start at 13). The `MVKControls` functions set the font, and `MVKMakeSmall()` switches a control and its font to the small size.
- Space controls evenly using the standard Aqua spacing (see `text-and-layout.md`).
- A control that is on, off or unavailable must look that way. Dim what can't be used rather than hiding it.
- Give every custom-drawn or image-only control an accessibility description and a help tag.

## 2. Where each control may be used

| Area | Allowed |
|---|---|
| Toolbar (window frame) | Textured rounded button, textured rounded segmented control, textured rounded pop-up or pull-down menu, search field, Share button, Action menu. Or freestanding icon buttons instead (not mixed with the others). |
| Scope bar | Search field, recessed scope buttons, round-rectangle scope buttons |
| Window body, drawers, sheets, dialogs, popovers, panels | Everything else in this file |
| Under a list or source list | Gradient buttons |

The textured toolbar styles look wrong in the window body, and body controls look wrong in the toolbar. The icon button, the search field and the Action menu are the only controls at home in both.

## 3. Buttons

A button starts an action immediately.

| Control | Use it for | Rules | 10.9 code |
|---|---|---|---|
| **Push button** | An immediate action in the window body or a dialog: Print, Delete, Add, Cancel. May open another window. | Text only, never an icon. Verb or verb phrase, title-style capitalization. As specific as possible ("Choose Picture…" rather than "Choose…"). Ellipsis if it opens a window or dialog for further input. No "Now" ("Scan", not "Scan Now"). Wide enough for its title. No introductory label. Keep destructive buttons away from safe ones. Never shows state, never acts as a label, never has a menu attached. | `NSButton`, `setButtonType:NSMomentaryPushInButton`, `setBezelStyle:NSRoundedBezelStyle`. Default button: `[button setKeyEquivalent:@"\r"]`. |
| **Icon button** | An action or a pane switch, shown as a freestanding image. Toolbars (especially preferences) and the window body. | Meaning must be obvious from the image. Label below in the small system font, title-style: a noun for a pane (Network), a verb phrase for an action (Show Art). Leave about 10 points of clickable margin around the image; keep it clear of neighbors since the whole area is clickable. | `NSButton` with an image, `setBordered:NO`, `setBezelStyle:NSShadowlessSquareBezelStyle` |
| **Gradient button** | Actions tied to the view directly above it: add, remove, Action menu under a list or source list. | Image only, system template images where possible. No label. Can be a push button, a toggle, or a pop-up. | `setBezelStyle:NSSmallSquareBezelStyle`, image such as `NSImageNameAddTemplate`. The bezel has no height of its own (the button collapses to about 12 points), so `MVKGradientButton` fixes it at 23 high and at least 24 wide. |
| **Scope button** | Inside a scope bar only. Recessed: the places or categories to search. Round-rectangle: save or adjust criteria. | Usually text. | `NSRecessedBezelStyle`; `NSRoundRectBezelStyle` |
| **Help button** | Opens the help page for this window or dialog. | The standard round "?" only; never imitate it. Only where specific help exists. Lower left when the dialog has OK/Cancel-type buttons; lower right when it has none. | `setBezelStyle:NSHelpButtonBezelStyle`, empty title |
| **Toolbar button** | An action in a toolbar. | Icon or text, not both. Needs a toolbar item label. | `setBezelStyle:NSTexturedRoundedBezelStyle` |

## 4. Selection controls

| Control | Use it for | Rules | 10.9 code |
|---|---|---|---|
| **Radio buttons** | One choice out of two to about five, all visible. | Never to start an action. Never a single radio button. Fixed set: the options don't change with context. Each has a sentence-style label; the group has an introductory label ending in a colon. Stack vertically, or space evenly if horizontal. More than five choices: pop-up menu. | `NSButton` with `setButtonType:NSRadioButton`. Radio buttons that have the same superview and the same action form a group: selecting one deselects the others, with no further code. Put two groups in different container views or give them different actions. Select the initial choice with `setState:NSOnState`. |
| **Checkbox** | One setting that is on or off, independent of others. | The label must make both states obvious; if it can't, use two radio buttons. Sentence-style capitalization. Stack in a column, left-aligned. Indent checkboxes that depend on another under it, and disable them while it is off. A dash inside means "mixed" for a multiple selection. An introductory label for a group helps. | `NSButton` with `setButtonType:NSSwitchButton`; `setAllowsMixedState:` |
| **Segmented control** (body style) | A few closely related choices that act on the selection, or switching views in part of a window. | All icons or all text. Equal-width segments. Text: nouns, title-style. Not for add/remove under a list (gradient buttons). Icon sizes 17×15 regular, 14×13 small, 12×11 mini. | `NSSegmentedControl`; tracking mode select-one, select-any or momentary |
| **Pop-up menu** | One choice out of up to about 12 that need not all be visible. | Items are nouns or adjectives, title-style; never commands. Introductory label to its left, sentence-style, with a colon. A fixed list, not a varying one. No submenus. No multiple selection. A command that edits the list ("Edit Locations…") goes last, below a separator. Pop-ups stacked in a column are the same width. More than 12: scrolling list. | `NSPopUpButton`, `pullsDown:NO` |
| **Command pop-down menu** | A menu of commands for the window it sits in, typically in a window shared by several windows or apps (as in the Colors window). | 3 to 12 commands. Its text is the title; no introductory label. | `NSPopUpButton`, `pullsDown:YES` (first item is the title) |
| **Action menu** | A visible contextual menu for the selection: toolbar, or under a list. | See `menus.md`. System gear image only. | Pull-down `NSPopUpButton` with `NSImageNameActionTemplate` |
| **Share menu** | Sharing the selection with people or services. Toolbar. | System Share image only. Mirror in File > Share. | `NSButton` + `NSSharingServicePicker` |
| **Combo box** | Typing a value, with a list of likely ones. | Single choice. Show a meaningful default. Introductory label. List no wider than the control. Use this rather than a text field beside a pop-up. | `NSComboBox` |
| **Slider** | Picking from a continuous range with live feedback. | Label what it changes. With tick marks: pointed thumb, label at least the ends. Without: round thumb. Up or right means more. Circular for angles. Not a scroll bar, and a scroll bar is not a slider. | `NSSlider`; `setNumberOfTickMarks:` |
| **Stepper** | Nudging a value up and down, beside a field showing it. | | `NSStepper` |
| **Date picker** | Entering a date or time. | Text-field-with-stepper style where space is tight or precision matters; calendar or clock style for browsing. | `NSDatePicker` |
| **Color well** | Showing and changing a color. | Opens the system Colors window. | `NSColorWell` |
| **Image well** | A drop target for a picture. | If it can be emptied, support Cut, Copy, Paste and Delete for it. | `NSImageView` with `setEditable:YES` and a bezel frame |
| **Path control** | Showing where a file is. | Rarely needed outside file-browsing apps. | `NSPathControl` |

## 5. Indicators

| Control | Use it for | Rules | 10.9 code |
|---|---|---|---|
| **Determinate progress bar** | A task whose length is known. | Progress must track time honestly. Let it reach the end before removing it, then remove it promptly. Offer Cancel (or Stop, if stopping leaves side effects), and honor Esc. A sentence-style label may say what is happening ("Copying 30 of 850 files"). | `NSProgressIndicator`, bar style, `setIndeterminate:NO` |
| **Indeterminate progress bar** | A task of unknown length, in a dialog or window about that task. | Switch to determinate as soon as the length is known. Label may end in an ellipsis. | bar style, `setIndeterminate:YES`, `startAnimation:` |
| **Spinner** (asynchronous progress indicator) | A short background task tied to a small area: beside a field, in a list row, in a status line. | Usually no label. If the task may become measurable, start with an indeterminate bar instead. | `NSProgressIndicatorSpinningStyle`, `setDisplayedWhenStopped:NO` |
| **Capacity indicator** | How full something is. Continuous for fine values, discrete (segments) for coarse ones. | Can turn yellow and red at warning and critical values. Tick marks on the continuous style only; label first and last. | `NSLevelIndicator`, continuous or discrete capacity style |
| **Rating indicator** | Stars, in lists and tables. | Whole stars only. May be editable. | `NSRatingLevelIndicatorStyle` |
| **Relevance indicator** | Relative relevance in a list of search results. | | `NSRelevancyLevelIndicatorStyle` |

Keep progress indicators in a consistent place in the app's windows. Show progress for anything that takes more than a moment: if the app is unresponsive for a couple of seconds the system shows the spinning wait cursor and people assume it has hung. Do long work off the main thread and show partial results as they arrive.

## 6. Text controls

| Control | Use it for | Rules | 10.9 code |
|---|---|---|---|
| **Static text** (label) | Text the user reads. | Selectable when copying it would be useful. | `NSTextField` with `setBezeled:NO`, `setDrawsBackground:NO`, `setEditable:NO` |
| **Text field** | Typed input. | Introductory label, title-style, with a colon. Width hints at the expected length; fields in a column are the same width. Check input when the user leaves the field (Tab, Return, click away), and prefer preventing bad input to reporting it. Don't mark fields "required" in advance; flag a missed one when the user tries to move on. Fill in values only when sure they are right. Use `NSSecureTextField` for passwords and leave it empty. | `NSTextField`, `NSSecureTextField`; attach an `NSNumberFormatter` or `NSDateFormatter` to restrict input |
| **Token field** | Turning typed entries into movable tokens (recipients, tags). | A token may have a contextual menu. | `NSTokenField` |
| **Search field** | Starting a search. | No label in the body; in a toolbar its item label is "Search". Search as the user types when filtering what is in view; otherwise on Return. Placeholder text may say what is searched. Don't show search history in its menu; use the menu for the kind or scope of search. | `NSSearchField` |
| **Scrolling list** | Choosing among many items in one column. | Introductory label. Not for a short fixed set (pop-up menu). Truncate long names in the middle with an ellipsis. Alternating row stripes when rows look alike. Supports Shift- and Command-click selection, arrow keys and type-to-select. | Single-column `NSTableView` without header, in an `NSScrollView` |

## 7. View controls

| Control | Use it for | Rules | 10.9 code |
|---|---|---|---|
| **Table view** | Items with attributes in columns. | Column headings are nouns, title-style, no colon. Clicking a heading sorts by it; clicking again reverses; only one column appears selected. Let users resize and reorder columns. A single click on a selected row edits; a double-click opens. Hierarchy shows as disclosure triangles in the first column only. | `NSTableView`, `NSOutlineView` (use view-based tables); `setSortDescriptorPrototype:` |
| **Column view** | A deep hierarchy browsed level by level, one way of ordering. | Root at the left. No headings. Resizable columns. The last column can show details of the selected leaf. | `NSBrowser` |
| **Split view** | Two or more resizable panes. | Thin one-point divider. Set minimum sizes so a pane is never lost, or provide a button or menu command that brings a collapsed pane back. | `NSSplitView`, `NSSplitViewDividerStyleThin` |
| **Tab view** | Two to about six peer panes in one place. | Tab labels are nouns, title-style. Controls in a pane affect only that pane. Inset the tab view so the window body shows on all sides; controls that apply to every tab sit outside it. The view does not change size between tabs. Too many tabs means the content needs restructuring, not a pop-up menu. | `NSTabView` |
| **Disclosure triangle** | Showing and hiding detail in a dialog, or child rows in a list. | In a dialog, give it a label that flips ("Show advanced settings" / "Hide advanced settings"). | `NSButton`, `NSDisclosureBezelStyle`, `NSPushOnPushOffButton` |
| **Disclosure button** | Expanding a dialog to offer more choices for the control right beside it (as in the Save dialog). | Place it next to that control. Not for general extra detail. | `NSRoundedDisclosureBezelStyle`, `NSPushOnPushOffButton` |
| **Group box** | Marking off a logical group of controls. | Seldom needed; white space, a separator line or a small bold heading usually does. Never nested. A title, if any, is sentence-style with no colon. | `NSBox` |

## 8. Light-content controls

New in 10.9. Push button, radio button, checkbox, segmented control, slider, text field, combo box, pop-up menu, pull-down menu and search field have an alternative look meant for white or very light backgrounds such as a popover or the inside of a document view.

- Apply with `[view setAppearance:[NSAppearance appearanceNamed:NSAppearanceNameLightContent]]`.
- Not in toolbars, and not on dark backgrounds.
- Several of these are one point taller than the Aqua versions; with Auto Layout the window or popover adjusts by itself.
- Setting the appearance on a container view applies it to the controls inside, including a popover's content view (set it in the view controller's `loadView`). A popover's own background is light gray, not white, so the plain Aqua controls are usually the better match there.
- A light-content push button may show an image and has no default (pulsing) state.

Use the standard Aqua appearance unless a white background makes it look heavy.

## 9. Controls not to use

- **Bevel buttons** and **round buttons**: not recommended since 10.7. Use gradient buttons or segmented controls.
- **Placards** (a control tucked beside the horizontal scroll bar): not recommended, and they force old-style scroll bars.
- **A pop-up menu used to switch tab panes.**
- **A push button with a menu attached**, or used as a toggle.
- **Switches**, steppers styled as "+/−" pills, pill-shaped filter chips, floating round action buttons, and other controls from iOS, the web, or later versions of macOS. Use a checkbox for on/off.
- **Custom-drawn flat buttons** or borderless text buttons in place of push buttons.
