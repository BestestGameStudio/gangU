import assert from "node:assert/strict"
import { once } from "node:events"
import { test } from "node:test"

const base = "ws://127.0.0.1:8787/v1/"
const next = async socket => JSON.parse((await once(socket, "message"))[0].data)

test("two seats, names, input, projectile snapshots and invalid messages", {timeout: 5000}, async t => {
  const host = new WebSocket(base + "create?name=Host")
  t.after(() => host.close())
  const code = await next(host)
  assert.match(code, /^[A-Z2-9]{8}$/)
  const paired = next(host)
  const guest = new WebSocket(base + "join/" + code + "?name=Guest")
  t.after(() => guest.close())
  const messages = []
  guest.onmessage = e => messages.push(JSON.parse(e.data))
  assert.deepEqual(await paired, {names: ["Host", "Guest"]})
  const third = new WebSocket(base + "join/" + code)
  assert.equal((await once(third, "close"))[0].code, 4001)
  assert.deepEqual(messages, [code, {names: ["Host", "Guest"]}])
  const input = [1, 0, 100, 200, 1, 0]
  guest.send(JSON.stringify(input))
  assert.deepEqual(await next(host), input)
  const state = [0, 1].map(id => [id, "wizard", 50, 30, "idle_down", 0, false, 100, 100, 0])
  state.push([42, "shot", 150, 120, "fire", 0, false, 0xff771aff, 9, 0])
  host.send(JSON.stringify(state))
  assert.deepEqual(await next(guest), state)
  guest.send(JSON.stringify(state))
  assert.equal((await once(host, "close"))[0].code, 4000)
})
