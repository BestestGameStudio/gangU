# Two-player overworld co-op

From the overworld press Esc and choose **Online co-op**. Enter a display name or leave it blank for Host or Guest. Create a room and share its eight-character code privately. The second player enters the code and clicks **Join room**. The host is cyan and the guest is gold. Esc opens room controls. **Leave room** disconnects both players.

## Local play

Use Godot 4.5.1 and Node 24. From the repository root run the following commands.

```sh
cd tools/relay
npm ci
npx wrangler dev --local --port 8787
```

Run two game instances on the same computer or serve the exported build with `python3 -m http.server 8181 --bind 127.0.0.1 --directory build/web` and open it in two browser profiles. Desktop and local HTTP builds default to `ws://127.0.0.1:8787`. Keep both game windows visible. Browser throttling can stall a background host.

## GitHub Pages

Pages serves the unthreaded Web build. The separate Worker forwards messages over secure WebSockets and assigns a Durable Object per invite. For production, use an authenticated Cloudflare account with Workers and Durable Objects enabled. Review usage limits and costs before publishing.

1. In tools/relay run `npm ci` then `npx wrangler deploy`.
2. Set the GitHub Actions repository variable `COOP_RELAY_URL` to the public Worker origin with a wss scheme, for example `wss://gangu-coop.example.workers.dev`. Keep credentials out of the repository and Web build.
3. The next Pages build embeds that address and hides the address field. Without the variable, both players can enter the same trusted wss origin manually. The Web build never deploys the Worker.
4. Test from separate networks before announcing availability. Check room creation, joining, movement, casting, tab backgrounding, disconnect and return to solo.

## Current scope

The host runs combat and owns the shared spell inventory, upgrade progress, tokens, relics and coins. Either wizard can collect rewards and spend shared resources. Each has a separate five-slot loadout, cooldowns, health and spirit. Use Tab to change slots or upgrade a spell. The guest's solo run pauses while visiting and resumes on disconnect. Nothing earned during the visit transfers to the guest's save.

Either wizard can start the Sanctum fight. The barrier brings both inside. The guest sees the statues, Sand General, attack warnings and boss health. Entering the forest moves both players together. The guest can also use the overworld shop and spell directory.

Guest controls travel up to 30 times per second. The host sends both wizards and up to 148 nearby actors about 15 times per second. The guest interpolates snapshots over local artwork. Dynamic terrain, some spell effects, NPC interactions and world events are still incomplete. Latency affects guest controls. Either death or a lost connection ends co-op.

Use private rooms with trusted friends. The host controls game outcomes. The relay checks seats, packet direction, size, rate and structure. Waiting rooms expire after five minutes. A disconnected room cannot be resumed. Deploy the updated Worker before publishing the game. The new client uses v2. The Worker retains v1 for older clients in separate rooms. Before a broader release, measure round-trip delay and bandwidth, add creation limits at the edge and test high-density fights and changing terrain.

## Regression checks

Run from the repository root with the local Worker running for the Node test.

```sh
node --test tools/relay/test.mjs
godot --headless --fixed-fps 60 -s tests/coop/test_overworld_coop.gd
```
