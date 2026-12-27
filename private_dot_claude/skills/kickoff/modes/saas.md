# Mode: saas

A hosted product around an app or CLI that already exists.

## Layout

```
<name>/
  app/ or cli/   the existing project
  cloud/         the hosted service, repository <name>-cloud
  examples/      projects to try it against, local only, in no repository
```

If the existing project already fills `<name>/` itself, leave it there and put the service beside it, in `<name>-cloud/`.

You may improve the existing app. Rename its repository only if nothing depends on it, and ask first.

## Before asking

1. Run the existing app and its tests.
2. Read its open issues. Fix the ones that are in the way, and leave the rest.
3. Find what stops it from serving several customers: settings, caches and secrets that are global to the process, queries without a tenant, files on the local disk.
4. Find what the hosted service can import from it, and what would have to become public for that.
5. Look for an old landing page in the org, for prices, wording and looks.

Show the findings from steps 3 and 4 together with the first questions, because they decide the architecture.

## Rules

- **The app keeps working on its own,** for personal projects and for enterprise clients. Everything hosting needs is an option that is off by default. Test both ways.
- **Hosted and standalone use the same code or image.** No fork.
- **Plan limits are rows in the database,** not constants. An admin command can raise a limit for one customer.
- **A downgrade or a failed payment deletes nothing.**
- **Addresses that customers type in** are only called after the resolved address was checked. Refuse private, loopback, link-local and metadata addresses, and connect to the address that was checked.
- **Secrets of customers** are encrypted, and never shown again.

## Billing

Stripe, behind a setting that has three values:

| Value | Behaviour |
|---|---|
| `fake` | The default in development. A local page with buttons to pay, fail or cancel, which go through the same code as Stripe's events. Refuses to start with an `https` address |
| `stripe` | Stripe in test or live mode |
| `off` | Everyone is on the free plan, and prices are hidden |

Everything must run and be testable locally without a Stripe account.

## Topics to ask about

- How the existing app relates to the hosted one: a client of it, the same thing hosted, or both
- How customers are kept apart, given what you found
- The plans: their shape, the limits of the free one, the price
- What happens when the same thing can be changed in the app and on the website
- What enterprise clients get, and how they are licensed
- Which features with running costs, such as AI or SMS, are included, and which need the customer's own key

## Milestones

1. Holding page, built and ready to put live first
2. App groundwork: what hosting needs, in the app's own repository
3. Cloud foundations: database roles, access rules, layout, CI
4. Accounts, including pre-release mode
5. The hosted core
6. Teams and roles, if they are in the first release
7. Billing
8. Launch: website, docs, production stack, backups, deploys, deletion, privacy and terms
