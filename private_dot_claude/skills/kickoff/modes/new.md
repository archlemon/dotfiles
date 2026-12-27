# Mode: new

A product from scratch.

## Before asking

- Treat the name as a placeholder unless the owner says it is final. Keep it in as few places as possible: the module path, one constant for the display name, and the prefix of the settings.
- If a domain is mentioned, look at what it serves now and where its DNS is.

## Topics to ask about

Skip what the request already answers.

- **The core action:** what exactly happens when the main thing succeeds, and who takes part
- **Who can see what:** signed-out visitors, members, the person concerned
- **Who can add or change content,** and whether it goes live at once, after a review, or by trust level
- **Getting in:** open, invite-only, or closed until the launch
- **Proof:** whether claims such as an employer or an owner need checking
- **First release:** which of the usual features are in, as a multiple choice
- **The look,** if the request doesn't describe it
- **Data to import:** where it comes from, and whether its licence allows publishing it

## Settle in the plan without asking

- Personal data under UK GDPR: export, deletion, how long things are kept, a minimum age where people post content. Keep sensitive data on the device when the server doesn't need it.
- Reporting, blocking and an audit trail, when people can post
- Rate limits on every form that a signed-out visitor can send
- Admin work as commands of the binary, not pages

## More than a website

- A mobile app gets its own repository, `<name>-ios` or `<name>-android`, and uses a versioned API of the server.
- iOS is native SwiftUI. Test it in the simulator, not only with unit tests.
- Build the server and the website first, so the app has something real to call.

## A CLI or a library

- Skip everything about websites: pages, sign-in, holding page and pre-release mode. Skip the database too, unless it needs one.
- Use the `go-release-setup` skill for CI and releases.
- Ask whether it will be public, and under which licence, before the first push.
- Milestones: the smallest useful command, the rest of the commands, docs and examples, first release.

## Milestones for a website

1. Holding page
2. Foundations: database roles, access rules, layout, CI
3. Sign-in and accounts, including pre-release mode
4. One milestone for each part of the core action
5. Launch: production stack, backups, deploys, deletion, privacy and terms
