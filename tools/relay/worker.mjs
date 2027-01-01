import { validGame } from "./protocol.mjs"
import { DurableObject } from "cloudflare:workers"

const alphabet = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"
const finite = n => Number.isFinite(n) && Math.abs(n) <= 1e7
const label = s => typeof s === "string" && s.length <= 128
function validActor(a) {
  return Array.isArray(a) && a.length === 10 && Number.isSafeInteger(a[0]) &&
    label(a[1]) && finite(a[2]) && finite(a[3]) && label(a[4]) &&
    Number.isInteger(a[5]) && typeof a[6] === "boolean" && (a[1] === "shot" ? Number.isInteger(a[7]) && a[7] >= 0 && a[7] <= 0xffffffff : finite(a[7])) &&
    finite(a[8]) && finite(a[9])
}

function valid(data, host) {
  if (!Array.isArray(data)) return false
  if (host) return data.length >= 2 && data.length <= 160 && data.every(validActor) &&
    data.every(([id, kind], i) => i < 2 ? id === i && kind === "wizard" : id > 1 && kind !== "wizard")
  return data.length === 6 && data.every(finite) && Number.isInteger(data[4]) &&
    data[4] >= 0 && data[4] <= 7 && [0, 1].includes(data[5])
}

export default {
  fetch(request, env) {
    const path = new URL(request.url).pathname
    if (request.headers.get("Upgrade")?.toLowerCase() !== "websocket")
      return new Response("WebSocket required", {status: 426})
    const version = path.split("/")[1]
    const host = /^\/v[12]\/create$/.test(path)
    if (!host && !/^\/v[12]\/join\/[A-Z2-9]{8}$/.test(path))
      return new Response("Invalid room", {status: 400})
    const code = host ? Array.from(crypto.getRandomValues(new Uint8Array(8)),
      byte => alphabet[byte % 32]).join("") : path.split("/").pop()
    const name = new URL(request.url).searchParams.get("name") || (host ? "Host" : "Guest")
    if (!/^[\p{L}\p{N} _-]{1,16}$/u.test(name)) return new Response("Invalid name", {status: 400})
    const key = version === "v1" ? code : version + ":" + code
    return env.ROOMS.getByName(key).fetch("https://room/" + version + "/" + code + (host ? "/host" : "") +
      "?name=" + encodeURIComponent(name), request)
  }
}

// An active room owns exactly two sockets. A restart disconnects both.
export class Room extends DurableObject {
  peers = new Map()
  hostName

  fetch(request) {
    const [, version, code, role] = new URL(request.url).pathname.split("/")
    const host = role === "host"
    const validate = version === "v2" ? validGame : valid
    const [client, socket] = Object.values(new WebSocketPair())
    socket.accept()
    const response = new Response(null, {status: 101, webSocket: client})
    if (host ? this.peers.size : this.peers.size !== 1) {
      socket.close(4001, "Room unavailable")
      return response
    }
    this.peers.set(socket, Date.now())
    socket.send(JSON.stringify(code))
    const name = new URL(request.url).searchParams.get("name")
    if (host) this.hostName = name
    else for (const peer of this.peers.keys()) peer.send(JSON.stringify({names: [this.hostName, name]}))
    let count = 0
    let start = Date.now()
    const timer = setInterval(() => {
      if (!this.peers.has(socket)) clearInterval(timer)
      else if (Date.now() - this.peers.get(socket) > 15000 ||
               (this.peers.size === 1 && Date.now() - created > 300000)) this.end()
    }, 5000)
    const created = Date.now()
    socket.addEventListener("close", () => this.end())
    socket.addEventListener("error", () => this.end())
    socket.addEventListener("message", ({data}) => {
      if (!this.peers.has(socket)) return
      const now = Date.now()
      if (now - start >= 1000) { count = 0; start = now }
      if (++count > 80 || typeof data !== "string" || data.length > (host ? 48000 : 1024))
        return this.end()
      this.peers.set(socket, now)
      try {
        if (data === "ping") return socket.send('"pong"')
        if (this.peers.size !== 2 || !validate(JSON.parse(data), host)) return this.end()
        for (const peer of this.peers.keys()) if (peer !== socket) peer.send(data)
      } catch { this.end() }
    })
    return response
  }

  end() {
    for (const peer of this.peers.keys()) peer.close(4000, "Session ended")
    this.peers.clear()
  }
}
