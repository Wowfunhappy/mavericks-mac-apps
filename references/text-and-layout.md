# Text, fonts and layout

Contents
1. Fonts
2. Capitalization
3. The ellipsis
4. The colon
5. Wording: labels, messages, terminology
6. Layout

## 1. Fonts

The system font on 10.9 is Lucida Grande. Never name a font for interface text; ask `NSFont` for the role and the right face and size follow.

| Role | Face and size | Used for | `NSFont` call |
|---|---|---|---|
| System font | Regular 13 | Menus, dialogs, full-size controls | `systemFontOfSize:[NSFont systemFontSize]` |
| Emphasized system font | Bold 13 | Sparingly; the message line of an alert | `boldSystemFontOfSize:[NSFont systemFontSize]` |
| Small system font | Regular 11 | Informative text in alerts, list column headings, help tags, small controls, icon-button labels | `systemFontOfSize:[NSFont smallSystemFontSize]` |
| Emphasized small system font | Bold 11 | A heading over a group of settings that has no group box; a brief note under a field | `boldSystemFontOfSize:[NSFont smallSystemFontSize]` |
| Mini system font | Regular 9 | Mini controls; labels and text in panels | `systemFontOfSize:[NSFont systemFontSizeForControlSize:NSMiniControlSize]` |
| Label font | Regular 10 | Toolbar item labels, tick-mark labels on full-size sliders | `labelFontOfSize:[NSFont labelFontSize]` |
| View font | Regular 12 | Default for text in lists and tables | `controlContentFontOfSize:12` |
| Source list text | Regular 11 or 13, chosen by AppKit | Rows of a source list; follows the user's sidebar size setting | Set no font (see `windows.md` section 6) |
| App font | Regular 13 | Default for content the user creates | `systemFontOfSize:13`, or `userFontOfSize:0` to honor the user's own default document font |

- Keep font and size consistent within a window.
- Buttons, text fields, search fields and combo boxes created in code start with the system font at 12 points, not the 13 that Interface Builder would have set. Set the font explicitly from the table (the `MVKControls` helpers do).
- A fixed-width font for user content: `userFixedPitchFontOfSize:0`.
- One space between sentences.

## 2. Capitalization

Two styles only.

**Title style**: capitalize every word except articles (a, an, the), coordinating conjunctions (and, or) and prepositions of four letters or fewer. Always capitalize the first and last word. A short preposition that is part of a verb phrase is capitalized ("Set Up Printers", "Log Out").

**Sentence style**: capitalize the first word and proper nouns only. End with punctuation only if it is a complete sentence.

| Element | Style | Examples |
|---|---|---|
| Menu titles | Title | Highlight Color, Refresh Rate |
| Menu items, contextual and Dock menu items, pop-up menu items | Title | Save a Version, Add Sender to Contacts, Go to Page… |
| Push buttons | Title | Add to Favorites, Don't Save, Restore Defaults |
| Toolbar item labels, text in toolbar controls | Title | Reading List, Zoom to Fit, Get Mail |
| Tab labels, segmented control text, icon-button labels | Title | General, Network |
| Table column headings, list headings | Title | Date Modified |
| Labels that are not sentences, such as the label before a text field | Title | Mouse Speed:, Account Type: |
| Window and panel titles | Title | Inspector |
| Checkbox and radio button text | Sentence | Show displays in menu bar |
| Introductory label for a pop-up menu, radio group, slider or checkbox group | Sentence | Minimize windows using: |
| Group box title | Sentence | Sharing options |
| Disclosure triangle label | Sentence | Show advanced settings |
| Alert message and informative text, dialog messages | Sentence | Are you sure you want to quit? |
| Progress and status text | Sentence | Checking for new software… |
| Help tags | Sentence, usually a fragment with no period | Restores default settings |
| Notification text | Sentence, with end punctuation | |

## 3. The ellipsis

In the name of a menu item or button, `…` tells the user that choosing it will not act immediately: a window or dialog will ask for something first.

Use it when the command:
- needs specific information from the user before it can run (Open…, Find…, Print…, Choose Picture…),
- is carried out by the user in a separate window or dialog (Preferences…, Customize Toolbar…),
- always shows an alert that lets the user back out (Restart…).

Don't use it when the command:
- needs no further input (New, Duplicate, Save a Version),
- is finished once a panel or window is showing (Get Info, Show Inspector, About *AppName*),
- shows an alert only some of the time (Close).

Also:
- In progress text, a trailing ellipsis shows something is under way ("Loading…").
- A name too long for its space is shortened with an ellipsis in the middle, keeping both ends.
- Always the single ellipsis character (Option-; on a US keyboard, U+2026). Three periods are spaced differently and are read wrongly by screen readers.

## 4. The colon

A colon ties a piece of introductory text to the control or controls it introduces.

Use a colon:
- after a label that precedes a control on the same line ("Name: [ ]"),
- after a label that precedes or sits above a column or row of controls ("Show: ☐ … ☐ …"),
- after checkbox or radio text that leads into a second control ("Remove history items: [After one day]"); disable that second control while the checkbox is off.

No colon:
- in text inside a control: button titles, menu titles and items, tabs, segments, pull-down titles,
- in table column headings,
- in a group box title,
- after checkbox or radio text that stands alone.

When a control sits in the middle of a sentence ("Check for updates every [7] days") the colon is optional; leave it out if it makes the sentence read oddly.

## 5. Wording

**Labels**
- Short, specific, in everyday words. Clarity beats brevity.
- Don't repeat what the context already says: in a Save dialog the pop-up is "Format:", not "File Format:".
- A dialog's title is the command that opened it, without the ellipsis.

**User terms, not developer terms**

| Don't write | Write |
|---|---|
| Cursor | Pointer |
| Launch | Open, start |
| Reboot | Restart |
| String | Text |
| String length | Number of characters |
| Dirty document | Document with unsaved changes |
| Focus ring | Highlighted area |
| Mouse-up event | Click |
| Data browser | Scrolling list, multicolumn list |
| Override | Take the place of |
| Control | Button, checkbox, slider, menu (name the thing) |
| Picker, people picker | Describe the contents: Addresses, Contacts |
| Check / uncheck a box | Select / deselect a checkbox |

- Match the vocabulary to the audience: plain words for general users, the field's own terms for specialists.
- Capitalize Apple's names the way Apple does: Dock, Finder, Trash, Spotlight, Mission Control, Launchpad, Notification Center, System Preferences.
- Show the user's own names for things: display names for files (honoring the hide-extension setting), never raw paths unless asked.
- Sizes use decimal units to match the Finder: 1 GB is 1,000,000,000 bytes.
- Format dates, times and numbers with `NSDateFormatter` and `NSNumberFormatter` so they follow the user's settings.

**Contractions and abbreviations**
- Common contractions are fine where space is short and the contracted word isn't the point ("Don't Allow Printing"). Spell it out when the negative is the point ("does not contain"). No unusual ones ("it'll", "should've"), and none made from a noun and a verb.
- Use an abbreviation only if the audience knows it at least as well as the full form (CD, DVD, PDF).

**Alerts**: see `windows.md` section 14. Message says what happened in the user's terms; informative text says what it means and what to do; the button names the action.

**Help tags** (tool tips, `setToolTip:`)
- A few words saying what the control does, starting with a verb: "Add or remove a language from the list".
- About 60 to 75 characters at most; one idea.
- Don't name the control, don't describe neighboring controls or a wider task, and don't tag standard window parts.
- Say what the control does for the user, never how the app does it or when it applies: "Share the selected note", not "Uploads the note in the background and copies a link when the upload finishes".
- May differ by state.
- Give one to every toolbar item and every image-only control.

**Explanatory text**

Less text is better. Most controls need a label and nothing else; a sentence of explanation under a control is the exception, and every one makes the others harder to find.

- Add one only when the user cannot choose correctly without it and the label cannot be reworded to say it. Typical case: a checkbox whose short title cannot carry a consequence the user must know. In General preferences, "Close windows when quitting an application" earns the line "When selected, open documents and windows will not be restored when you re-open an application."
- One sentence, about what the setting does for the user. Never describe edge cases, exceptions, timing details, how the feature is implemented, or anything the user will see for themselves the first time they use it. Wrong, under a checkbox that turns on a time limit: "The timer runs only while the window is in front. If you are still typing when time runs out, the app waits for you to finish." If the behavior is right, nobody needs to be told; they find it by using it.
- Having built a behavior is not a reason to describe it. Care spent on edge cases shows in the app behaving well, not in text.
- The same goes for instructions and introductions in windows ("Use this window to…", "Select an item to…"), and repeated hints.
- Status text is for something the user is waiting on or must deal with: progress ("Checking for new software…"), a failure. Never report that things are normal ("Ready", "Running", "Connected", "Up to date", "Starts when you log in"), and never report on the app's own machinery (processes, helpers, caches, files it keeps).
- An empty area gets at most a few gray words naming the state, as Mail shows "No Message Selected". No instructions for filling it ("Click + to add your first item").
- No welcome window, tour or first-run tips. The app opens ready to use.
- If a control seems to need a paragraph, the control or its label is wrong: rename it, split it, or remove the option.
- Test for every sentence of static text: what would the user do differently without it? If nothing, delete it.

**For translation**: keep all user-visible text out of code paths that glue fragments together. Use whole sentences in `NSLocalizedString` with format placeholders; text can grow by half in other languages, which is one more reason to use Auto Layout.

## 6. Layout

Get the standard Aqua spacing from Auto Layout:

- In the visual format language, a bare dash is the standard Aqua spacing, and AppKit chooses the distance from the kinds of view on each side. Measured on 10.9:

| Format | Distance AppKit uses |
|---|---|
| `\|-[view]` and `[view]-\|` (any view to its container's edge) | 20 |
| `[label]-[field]`, `[label]-[popUp]`, `[popUp]-[field]`, `[checkbox]-[checkbox]` side by side | 8 |
| `[cancel]-[save]` (two push buttons side by side) | 12 |
| `V:[checkbox]-[checkbox]`, `V:[radio]-[radio]` (stacked) | 6 |
| `V:[field]-[field]` (stacked text fields) | 10 |
| `V:[label]-[checkbox]` | 8 |
| `V:[field]-[popUp]`, `V:[popUp]-[pushButton]` (stacked controls of different kinds) | 20 |

- The last row is wider than a group of related controls wants. Between rows of one form, write the distance explicitly, `V:[field]-(8)-[popUp]`, and keep the bare dash (20) for the gap above the row of dismissing buttons.
- Use the dashes rather than hard-coded numbers wherever the standard spacing is what you want:

```objc
NSDictionary *v = NSDictionaryOfVariableBindings(nameLabel, nameField, cancel, save);
[content addConstraints:[NSLayoutConstraint constraintsWithVisualFormat:@"H:|-[nameLabel]-[nameField(>=200)]-|"
    options:NSLayoutFormatAlignAllBaseline metrics:nil views:v]];
[content addConstraints:[NSLayoutConstraint constraintsWithVisualFormat:@"H:[cancel]-[save]-|"
    options:NSLayoutFormatAlignAllBaseline metrics:nil views:v]];
[content addConstraints:[NSLayoutConstraint constraintsWithVisualFormat:@"V:|-[nameField]-(20)-[save]-|"
    options:0 metrics:nil views:v]];
```

- Every view placed with constraints needs `setTranslatesAutoresizingMaskIntoConstraints:NO`.
- A label that is squeezed truncates with an ellipsis instead of reporting a constraint conflict, so a layout mistake shows up as clipped text ("Modifi…"). For a column of right-aligned labels, pin their trailing edges to one another (`NSLayoutAttributeTrailing`) rather than giving them equal widths to a short label, and look at a screenshot.
- Let controls size themselves from their content (their intrinsic size). Don't set heights for buttons, fields, pop-ups or checkboxes.

Layout conventions of Mavericks windows:

- 20 points between the window edge and the content, on all sides.
- 8 points between related controls (6 between stacked checkboxes or radio buttons, 10 between stacked text fields, 12 between push buttons in a row); about 20 points, or a separator line, between unrelated groups.
- A label and its control share a text baseline.
- In a form, labels are right-aligned in one column, each ending with a colon, and the controls are left-aligned in the next column, so the colons and the controls' left edges form one vertical line. In a preferences pane the whole block is centered in the window.
- Checkboxes and radio buttons that belong together are stacked and left-aligned; dependent ones are indented under their parent.
- Text fields stacked in a form are the same width; so are stacked pop-up menus.
- Dismissing buttons are in the bottom right corner, in one row, the action button rightmost. Short ones (OK, Cancel) are given the same width.
- A tab view or group box is inset from the window edges.
- Windows are laid out for left-to-right reading with the most important things at the upper left. Describe positions as leading and trailing where you can, so a right-to-left layout can mirror them.
- Keep windows uncluttered. Hide rarely needed controls behind progressive disclosure (a disclosure triangle, a drawer, a separate pane) rather than shrinking everything to fit.
- Don't scatter icons, colors or decorative graphics around a window. Color never carries meaning alone; pair it with text, shape or position.
