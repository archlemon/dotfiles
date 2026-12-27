# Holding page and pre-release mode

Every website gets both, without being asked. They let the owner put something live early, and test the real stack before anyone else can use it.

## Holding page

The first milestone, so it can go live while the rest is built.

- One static page in the look of the product, saying what is coming. No form, no scripts, no outside requests.
- `holding/` with its own `Dockerfile`, served by Caddy on port 8080, for amd64 and arm64
- A service in `compose.yaml` under the profile `holding`
- `make push-holding` builds and pushes `suprbdev/<name>-holding` to Docker Hub

Show it to the owner first. Push after they confirm. New repositories in that Docker Hub org are private by default. If the push is refused, ask the owner to run `docker login` in a terminal, because signing in to Docker Desktop may not be enough.

On the server it runs from a compose file that points at the image.

## Pre-release mode

The whole product runs on the live server, and only listed people can use it.

One setting, `<NAME>_SIGN_UP`: either `open`, or email addresses separated by commas.

- **It has no default in the binary.** Without it the server refuses to start, so a forgotten setting can't open the site. `compose.yaml` sets it to `open` for development.
- **Visitors see the holding page** at `/`, served by the product itself. Launching then changes no address.
- **Every other page** sends signed-out visitors to the sign-in page. Search engines may only list the home page.
- **An address that isn't listed** gets no email, and the page doesn't say so.
- **People invited by a listed person** can join, if the product has invitations.
- **Billing** is `off`, or Stripe with test keys.

Test it with a listed address, an unlisted one, and a signed-out visitor on every route.

## `docs/launch.md`

Written for the owner, with commands to copy:

1. Setting up the server, DNS, email and backups
2. Deploying in pre-release mode, and how to check that it is closed
3. What can wait until the launch: Stripe, optional sign-ins, the legal review
4. Moving from Stripe's test mode to live, because customers and subscriptions don't carry over
5. Opening it, and closing it again

The privacy and terms pages are drafts, written from what the code does. Say so on the page until the owner has had them reviewed.

`make test-production` rehearses it locally: deploy, sign in, back up, and restore on an empty stack.
