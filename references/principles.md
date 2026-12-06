# Design principles: what to reason from when no rule applies

Every specific rule elsewhere in this skill is one of these twelve principles applied to a standard situation. Use this file when the rules run out: a custom view or control, an interaction no standard element covers, or a choice between two things the rules both allow.

Contents
1. How to use the principles
2. The principles
3. Where each one already shows up as a rule

## 1. How to use the principles

1. Check first that no rule really applies. Most "new" situations are a standard element in disguise, and the standard element is the answer (consistency is itself a principle).
2. Describe the task the way the user would, in their words: what objects they think they are working with, and what they do to them, in what order. That is the mental model, and it settles more questions than any other principle.
3. Run the candidate designs past the principles below. Prefer the one that breaks none. When principles pull against each other, use this order: don't lose the user's work (forgiveness), then match what they expect (mental model, consistency), then make it direct and visible (direct manipulation, see and point), then keep it clean (aesthetic integrity).
4. Do not settle the question by what a later version of macOS, iOS, Windows or a web app would do. Those are different conventions. Apple's own Mavericks apps are fair evidence; your general habits are not.
5. Write the decision into `DESIGN.md` in one line, naming the principle: "Tags are edited by dragging them onto notes (direct manipulation); also available as Note > Add Tag… (explicit action)". The person can then see and overrule judgment calls.

## 2. The principles

**Metaphors.** Convey what the app does through things people already know from the world: folders for stored documents, playlists and albums for collections, a trash can for discarding. Pick concrete, familiar ideas and make them obvious, so people bring the right expectations. A metaphor suggests how something is used; it does not have to carry the limits of the real object (the Trash holds more than a wastebasket could).

**Mental model.** Users arrive with a picture of the task, formed by real life and by other software. Someone writing email expects to create a message, choose a recipient and send it. An app that ignores this picture forces people to learn its own, and feels hard to use. Find out the user's picture before designing, and let it shape the window layout, the organization of menus and toolbars, and what goes in panels and drawers. Four qualities support it:
- *Familiarity*: use the model's own symbols and words (play and pause symbols on playback controls), and standard OS X components for standard functions such as searching and navigating a hierarchy.
- *Simplicity*: the few basic parts of the task are prominent and do not compete with optional detail for attention.
- *Availability*: uncluttered does not mean hidden. Features and settings people need are easy to reach, not buried deep in submenus or available only from a contextual menu. Things done rarely can live in menus without a dedicated control in the main window.
- *Discoverability*: elements show how they are used. If something can be clicked, it looks clickable. Recognizable toolbar icons invite exploration. Easy reversal invites it too.

**Explicit and implied actions.** Every operation is an object plus an action. An *explicit* action states its result: a menu command names what will happen and dims when it does not apply, so nothing has to be memorized. An *implied* action conveys its result through visual cues and context: dragging a file to the Trash. An implied action only works if the user can recognize the objects involved, the manipulation, and the consequence. Choose by the user's mental model: implied where a relationship between visible objects is the natural way to think, explicit where specific information has to be supplied.

**Direct manipulation.** People should feel they are handling the objects themselves. The object stays visible while it is acted on, and the effect shows immediately: dragging a file to move it, dragging text into another document, resizing a shape by its handles. Support it wherever users are likely to expect it, and don't make them go through controls to manipulate data. In a lending-library app, dragging a book onto a patron's name is better than opening a window, picking a title, picking a patron and clicking Check Out.

**See and point.** People act by choosing among things they can see, using a pointer. The pattern is noun, then verb. Either the user selects an object and then picks an action from the menus, where every available action is listed and none has to be remembered; or the user drags an object onto another object that stands for an action. For the second form to work, both objects must look like what they are.

**User control.** The user, not the computer, starts and directs actions. Offering only the choices judged good for the user, or shielding them from detailed decisions, puts the computer in charge; keep that approach to parts of the interface aimed at novices, and fit the level of control to the audience. Give people the capabilities they need while helping them avoid dangerous, irreversible steps: warn where data might be destroyed by accident, then let them proceed if they choose.

**Feedback and communication.** Keep people informed, not only when something goes wrong.
- Acknowledge every action at once, so the user knows the command was received.
- Feedback is the interface responding: the item highlights, the result appears, a progress bar moves. It is not text describing how the app works or reporting that everything is normal.
- If a command cannot be carried out, say why, and what can be done instead.
- Use subtle animation to show what is happening and how things relate: a minimized window slides into the Dock, showing where to find it; a sheet unfurls from its window's title bar; a drawer slides out from under its window.
- For long operations show progress with a rough estimate ("about a minute remains") or a count of steps ("Copying 30 of 850 files"). After about 2 seconds without response the system shows the spinning wait cursor, and people assume the app has frozen.
- Messages are plain and specific: exactly what happened ("There's not enough space on that disk to save the document") and what to do about it ("Try saving the document in another location").
- A background process never puts up its own window or dialog asking for settings or information. It opens or brings forward the app it belongs to (and may bounce its Dock icon), so the message comes from something the user recognizes. A background-only process with no app may show an alert, and the alert sends the user to another app (such as System Preferences) to deal with it.

**Consistency.** Consistency lets people carry what they know from one app to the next. Ask four questions:
- Is it consistent with OS X? Standard and reserved shortcuts used for their proper purposes, standard Aqua elements, the system's own solutions for standard tasks.
- Is it consistent with itself? The same term, icon and concept mean the same thing everywhere, and similar controls sit in similar places in every window and dialog.
- Is it consistent with earlier versions of the app? Terms, meanings and basic concepts stay put between releases.
- Is it consistent with what people expect? It meets the need without extraneous features and fits the mental model. This is the hardest kind; weigh it against who the audience is.

**WYSIWYG (what you see is what you get).** Where people format something for print, the web or another output, the screen and the result do not differ in any way that matters. Changes show immediately; nobody should have to wait for output or work out in their head how it will look. Offer a preview if needed. The same idea applies to features: people must be able to find everything the app can do, which is why every command is in a menu and none lives only in a toolbar or contextual menu that might be hidden.

**Forgiveness.** People explore when they feel safe. Make most actions easy to reverse and provide safety nets (Undo, Revert to Saved), so that trying something never risks their data. Warn before a task that will lose data irreversibly. If alerts are appearing often, the design is at fault: with clear options and timely feedback, using an app should be nearly error-free. Anticipate common problems and tell people about side effects before they happen.

**Perceived stability.** The interface should feel understandable, familiar and predictable.
- Visually: standard elements (menu bar, window controls) that always look and behave the same.
- Conceptually: a clear, finite set of objects and a finite set of actions on them. A command that does not apply is dimmed, not removed.
- Over time: what the user arranges stays arranged. Window sizes and positions and other settings the user changed persist until the user changes them.
- Status and feedback add to it, by showing that the app is doing what was asked.

**Aesthetic integrity.** Information is well organized and the design follows the principles of good visual design. The app should be pleasant to look at for hours.
- Keep graphics simple and use them only where they truly help. Don't fill windows and dialogs with dozens of icons or buttons. Don't use arbitrary symbols for concepts.
- Layout and element design reflect the user's mental model of the task.
- Quality in the details: well-drawn icons, anti-aliased text (automatic with the system fonts), one font and size scheme per window, one control size per window.
- An element behaves the way its appearance promises. Never change the meaning or behavior of a standard item: checkboxes are for independent choices, never mutually exclusive ones; push buttons are for immediate commands, never for pop-up menus or tabs.

## 3. Where each one already shows up as a rule

Useful as worked examples of how a principle becomes a rule.

| Principle | Rules that come from it |
|---|---|
| Mental model, metaphors | Document-based or not (`app-structure.md`); source lists that show the app's own containers; menus named after the app's objects (`menus.md` section 8); user terms in labels (`text-and-layout.md`) |
| Explicit and implied actions; see and point | Every command in the menu bar; drag and drop always has a menu or Copy/Paste alternative (`system-integration.md` section 7) |
| Direct manipulation | Drag and drop rules; live feedback during gestures; resizing and reordering table columns |
| User control | No routine "Are you sure?"; warn only before unexpected, unrecoverable loss and offer a way to proceed (`windows.md` section 14) |
| Feedback and communication | Progress indicators (`controls.md` section 5); alert wording; destination highlighting during a drag; Notification Center for background events |
| Consistency | Standard controls for their standard jobs; standard menu names, order and shortcuts; the system's Open, Save, Print, Fonts and Colors |
| WYSIWYG | Standard print path with preview; preferences that take effect immediately |
| Forgiveness | Undo broadly; Auto Save and Versions; Cancel restores the prior state; safe default buttons |
| Perceived stability | Dim, don't hide; fixed menus; remembered window frames, drawer state and toolbar configuration |
| Aesthetic integrity | One control size and font scheme per window; standard spacing; subtle branding; few icons |
