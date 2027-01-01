// v2 keeps the host authoritative. Guest commands carry choices, never prices,
// damage, inventory state or resource data to load.
const finite = n => Number.isFinite(n) && Math.abs(n) <= 1e7
const flag = b => typeof b === "boolean"
const text = s => typeof s === "string" && s.length <= 160
const list = (a, max, check) => Array.isArray(a) && a.length <= max && a.every(check)
const tuple = (a, ...checks) => Array.isArray(a) && a.length === checks.length && checks.every((test,i) => test(a[i]))
const numbers = n => a => list(a,n,finite) && a.length === n
const optional = (a, check) => Array.isArray(a) && (!a.length || check(a))
const slots = a => list(a,5,text) && a.length === 5
const uint = n => Number.isInteger(n) && n >= 0 && n <= 0xffffffff

function command(a) {
  if (!Array.isArray(a) || !a.length) return Array.isArray(a)
  if (a.length !== 2) return false
  if (a[0] === "cycle") return a[1] === 0
  if (a[0] === "slots") return slots(a[1])
  if (a[0] === "buy" || a[0] === "reroll") return uint(a[1])
  return ["upgrade","token"].includes(a[0]) && text(a[1])
}

function actor(a,i) {
  return tuple(a,uint,text,finite,finite,text,uint,flag,uint,finite,finite,text,finite,finite,finite) &&
    (i < 2 ? a[0] === i && a[1] === "wizard" : a[0] > 1 && a[1] !== "wizard")
}

function arena(s) {
  return s && typeof s === "object" && !Array.isArray(s) && (!Object.keys(s).length ||
    (tuple(s.arena,finite,finite,finite,finite,finite,uint,uint,uint,flag) &&
    tuple(s.ui,text,text) && list(s.rays,128,numbers(4)) && optional(s.transfer,numbers(4)) &&
    optional(s.star,numbers(3)) && tuple(s.attack,uint,finite,flag,flag,finite,finite) &&
    numbers(10)(s.geometry) && numbers(5)(s.impact)))
}

export function validGame(data,host) {
  if (!host) return tuple(data,finite,finite,finite,finite,uint,uint,command) &&
    data[4] <= 256 && data[5] <= 1
  const p = data?.party
  return p && !Object.hasOwn(data,"names") && list(data.actors,160,actor) &&
    data.actors.length >= 2 && arena(data.sanctum) &&
    optional(data.forest,a => tuple(a,flag,finite,finite)) &&
    slots(p.slots) && list(p.relics,128,text) && uint(p.tokens) && uint(p.coins) && text(p.station) &&
    list(p.inventory,128,item => tuple(item,text,uint,uint,uint,finite,finite)) &&
    numbers(4)(p.spirit) && Array.isArray(p.stock) && uint(p.stock[0]) && flag(p.stock[1]) &&
    list(p.stock.slice(2),32,uint)
}
