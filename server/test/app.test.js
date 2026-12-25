import { test } from 'node:test'
import assert from 'node:assert/strict'
import { createApp } from '../src/app.js'

const HOUR = 60 * 60 * 1000
const DAY = 24 * HOUR
const MAC = { deviceId: 'mac-1', deviceSecret: 'secret-1' }

function setup({ alertEmail, ownerMailFails } = {}) {
  const store = new Map()
  const kv = {
    get: async (k) => store.get(k) ?? null,
    put: async (k, v) => void store.set(k, v),
    delete: async (k) => void store.delete(k),
    list: async ({ prefix }) => ({
      keys: [...store.keys()].filter((k) => k.startsWith(prefix)).map((name) => ({ name })),
      list_complete: true,
    }),
  }
  const sent = []
  let time = 1_700_000_000_000
  let n = 0
  const app = createApp({
    kv,
    sendEmail: async (m) => {
      if (ownerMailFails && m.to === alertEmail) throw new Error('Resend refused')
      sent.push(m)
    },
    now: () => time,
    randomToken: () => `tok${++n}`,
    alertEmail,
  })
  const call = (path, body, method = 'POST') =>
    app.fetch(
      new Request(`https://bab.test${path}`, {
        method,
        headers: { 'content-type': 'application/json' },
        body: body === undefined ? undefined : JSON.stringify(body),
      }),
    )
  const record = () => JSON.parse(store.get(`device:${MAC.deviceId}`))
  const linkIn = (mail) => new URL(mail.html.match(/href="([^"]+)"/)[1]).pathname
  const invite = (extra = {}) =>
    call('/invite', { ...MAC, ownerName: 'Aman', partnerEmail: 'pat@example.com', ...extra })
  const accept = async () => {
    await invite()
    return call(linkIn(sent.at(-1)), { action: 'accept', credentialId: 'cred-1', publicKey: 'key-1' })
  }
  const status = (strict) => call('/status', { ...MAC, strict })
  const strictWithPartner = async () => {
    await accept()
    await status(true)
  }
  return { app, store, sent, call, record, linkIn, invite, accept, status, strictWithPartner, advance: (ms) => (time += ms), now: () => time }
}

test('an invite sends one email to the partner with a link to the invite page', async () => {
  const s = setup()
  const res = await s.invite()
  assert.equal(res.status, 200)
  assert.deepEqual(await res.json(), { ok: true })
  assert.equal(s.sent.length, 1)
  assert.equal(s.sent[0].to, 'pat@example.com')
  assert.equal(s.sent[0].subject, 'Aman is requesting you to be their accountability partner')
  assert.equal(s.sent[0].fromName, 'Aman from BadAppBlock')
  assert.equal(s.linkIn(s.sent[0]), '/i/tok1')
  assert.match(s.sent[0].html, />Accept</)
  assert.match(s.sent[0].html, />Decline</)
  assert.match(s.sent[0].html, /href="[^"]*\/i\/tok1\?a=yes"[^>]*>Accept</)
  assert.match(s.sent[0].html, /href="[^"]*\/i\/tok1\?a=no"[^>]*>Decline</)
  assert.equal(s.record().invite.status, 'pending')
})

test('the device secret is stored only as a hash', async () => {
  const s = setup()
  await s.invite()
  assert.ok(![...s.store.values()].some((v) => v.includes('secret-1')))
  assert.match(s.record().secretHash, /^[0-9a-f]{64}$/)
})

test('a second invite within 10 minutes is refused with 429', async () => {
  const s = setup()
  await s.invite()
  s.advance(9 * 60 * 1000)
  assert.equal((await s.invite()).status, 429)
  assert.equal(s.sent.length, 1)
})

test('a new invite after 10 minutes works and the old link stops working', async () => {
  const s = setup()
  await s.invite()
  s.advance(10 * 60 * 1000)
  assert.equal((await s.invite()).status, 200)
  assert.equal(s.linkIn(s.sent[1]), '/i/tok2')
  assert.equal((await s.call('/i/tok1', { action: 'decline' })).status, 409)
  assert.match(await (await s.call('/i/tok1', undefined, 'GET')).text(), /Already answered/)
})

test('an invite is refused with 409 while strict mode is on', async () => {
  const s = setup()
  await s.strictWithPartner()
  s.advance(HOUR)
  assert.equal((await s.invite()).status, 409)
})

test('an invite to something that is not an email is refused with 400', async () => {
  const s = setup()
  assert.equal((await s.invite({ partnerEmail: 'not-an-email' })).status, 400)
  assert.equal(s.sent.length, 0)
})

test('a call with the wrong device secret is refused with 403', async () => {
  const s = setup()
  await s.invite()
  const res = await s.call('/status', { deviceId: 'mac-1', deviceSecret: 'wrong', strict: false })
  assert.equal(res.status, 403)
})

test('the invite page shows the heading with Accept and Decline', async () => {
  const s = setup()
  await s.invite()
  const res = await s.call('/i/tok1', undefined, 'GET')
  assert.match(res.headers.get('content-type'), /text\/html/)
  const page = await res.text()
  assert.match(page, /Aman is requesting you to be their accountability partner/)
  assert.match(page, />Accept</)
  assert.match(page, />Decline</)
})

test('accept saves the partner key and the invite link cannot be used again', async () => {
  const s = setup()
  assert.equal((await s.accept()).status, 200)
  assert.deepEqual(s.record().partner, { credentialId: 'cred-1', publicKey: 'key-1' })
  assert.equal(s.record().invite.status, 'accepted')
  assert.equal((await s.call('/i/tok1', { action: 'decline' })).status, 409)
  assert.equal(s.record().invite.status, 'accepted')
  const page = await (await s.call('/i/tok1', undefined, 'GET')).text()
  assert.match(page, /Already answered/)
  assert.doesNotMatch(page, />Accept</)
})

test('accept without a key is refused with 400', async () => {
  const s = setup()
  await s.invite()
  assert.equal((await s.call('/i/tok1', { action: 'accept' })).status, 400)
  assert.equal(s.record().invite.status, 'pending')
})

test('decline marks the invite declined and the status call reports it', async () => {
  const s = setup()
  await s.invite()
  assert.equal((await s.call('/i/tok1', { action: 'decline' })).status, 200)
  assert.equal(s.record().partner, null)
  const body = await (await s.status(false)).json()
  assert.equal(body.partner.status, 'declined')
})

test('an unknown invite link shows Already answered', async () => {
  const s = setup()
  assert.match(await (await s.call('/i/nope', undefined, 'GET')).text(), /Already answered/)
})

test('unlock is refused with 409 when strict mode is off', async () => {
  const s = setup()
  await s.accept()
  assert.equal((await s.call('/unlock', { ...MAC, challenge: 'abc' })).status, 409)
})

test('unlock is refused with 409 without an accepted partner', async () => {
  const s = setup()
  await s.invite()
  await s.status(true)
  assert.equal((await s.call('/unlock', { ...MAC, challenge: 'abc' })).status, 409)
  assert.equal(s.sent.length, 1)
})

test('unlock emails the partner a link to the unlock page', async () => {
  const s = setup()
  await s.strictWithPartner()
  assert.equal((await s.call('/unlock', { ...MAC, challenge: 'chal-1' })).status, 200)
  const mail = s.sent.at(-1)
  assert.equal(mail.to, 'pat@example.com')
  assert.equal(mail.subject, 'Aman is requesting to turn off strict mode')
  assert.equal(mail.fromName, 'Aman from BadAppBlock')
  assert.equal(s.linkIn(mail), '/u/tok2')
  const page = await (await s.call('/u/tok2', undefined, 'GET')).text()
  assert.match(page, /Aman is requesting to turn off strict mode/)
  assert.match(page, />Approve</)
  assert.match(page, />Deny</)
  assert.match(page, /chal-1/)
  assert.match(page, /cred-1/)
})

test('a second unlock while one is pending is refused with 409', async () => {
  const s = setup()
  await s.strictWithPartner()
  await s.call('/unlock', { ...MAC, challenge: 'chal-1' })
  assert.equal((await s.call('/unlock', { ...MAC, challenge: 'chal-2' })).status, 409)
})

test('approve stores the assertion and the status call returns it only once', async () => {
  const s = setup()
  await s.strictWithPartner()
  await s.call('/unlock', { ...MAC, challenge: 'chal-1' })
  const assertion = { authenticatorData: 'ad', clientDataJSON: 'cd', signature: 'sig' }
  assert.equal((await s.call('/u/tok2', { action: 'approve', ...assertion })).status, 200)
  assert.equal((await s.call('/u/tok2', { action: 'deny' })).status, 409)

  const first = await (await s.status(true)).json()
  assert.deepEqual(first.unlock, { status: 'approved', assertion })
  assert.deepEqual(first.partner, { status: 'accepted', credentialId: 'cred-1', publicKey: 'key-1' })
  const second = await (await s.status(true)).json()
  assert.equal(second.unlock, null)
})

test('the status call shows a pending unlock and keeps it', async () => {
  const s = setup()
  await s.strictWithPartner()
  await s.call('/unlock', { ...MAC, challenge: 'chal-1' })
  assert.deepEqual((await (await s.status(true)).json()).unlock, { status: 'pending', assertion: null })
  assert.deepEqual((await (await s.status(true)).json()).unlock, { status: 'pending', assertion: null })
})

test('deny marks the unlock denied and a new unlock can be asked straight away', async () => {
  const s = setup()
  await s.strictWithPartner()
  await s.call('/unlock', { ...MAC, challenge: 'chal-1' })
  assert.equal((await s.call('/u/tok2', { action: 'deny' })).status, 200)
  assert.deepEqual((await (await s.status(true)).json()).unlock, { status: 'denied', assertion: null })
  assert.match(await (await s.call('/u/tok2', undefined, 'GET')).text(), /Already answered/)
  assert.equal((await s.call('/unlock', { ...MAC, challenge: 'chal-2' })).status, 200)
})

test('the blocker stopped email is sent once after 3 days of silence and not before', async () => {
  const s = setup()
  await s.strictWithPartner()
  const before = s.sent.length
  s.advance(71 * HOUR)
  await s.app.scheduled()
  assert.equal(s.sent.length, before)

  s.advance(2 * HOUR)
  await s.app.scheduled()
  assert.equal(s.sent.length, before + 1)
  assert.equal(s.sent.at(-1).to, 'pat@example.com')
  assert.equal(s.sent.at(-1).subject, 'Aman may have uninstalled their app blocker')
  assert.equal(s.sent.at(-1).fromName, 'Aman from BadAppBlock')
  assert.doesNotMatch(s.sent.at(-1).html, /href=/)

  s.advance(HOUR)
  await s.app.scheduled()
  assert.equal(s.sent.length, before + 1)
})

test('after the Mac checks in again the blocker stopped email can be sent again', async () => {
  const s = setup()
  await s.strictWithPartner()
  s.advance(73 * HOUR)
  await s.app.scheduled()
  const after = s.sent.length
  await s.status(true)
  s.advance(73 * HOUR)
  await s.app.scheduled()
  assert.equal(s.sent.length, after + 1)
})

test('no blocker stopped email is sent when strict mode is off', async () => {
  const s = setup()
  await s.accept()
  await s.status(false)
  const before = s.sent.length
  s.advance(73 * HOUR)
  await s.app.scheduled()
  assert.equal(s.sent.length, before)
})

test('a name with a script tag is escaped in emails and pages', async () => {
  const s = setup()
  await s.invite({ ownerName: '<script>alert(1)</script>' })
  const mail = s.sent[0]
  assert.doesNotMatch(mail.html, /<script>alert/)
  assert.match(mail.html, /&lt;script&gt;alert\(1\)&lt;\/script&gt;/)
  const page = await (await s.call('/i/tok1', undefined, 'GET')).text()
  assert.doesNotMatch(page, /<script>alert/)
  assert.match(page, /&lt;script&gt;alert/)
})

test('an email with a script tag cannot break out of the page script', async () => {
  const s = setup()
  await s.invite({ partnerEmail: 'a</script><script>x@b.co' })
  const page = await (await s.call('/i/tok1', undefined, 'GET')).text()
  assert.equal(page.split('</script>').length - 1, 1)
})

test('an unknown route is 404 and a wrong method is 405', async () => {
  const s = setup()
  assert.equal((await s.call('/nope', {})).status, 404)
  assert.equal((await s.call('/invite', undefined, 'GET')).status, 405)
  assert.equal((await s.call('/i/tok1', undefined, 'PUT')).status, 405)
})

test('a body that is not JSON is refused with 400', async () => {
  const s = setup()
  const res = await s.app.fetch(new Request('https://bab.test/status', { method: 'POST', body: '{' }))
  assert.equal(res.status, 400)
})

test('a fourth invite to the same address in one day is refused with 429, even from new Macs', async () => {
  const s = setup()
  for (let i = 1; i <= 3; i++) {
    const res = await s.call('/invite', { deviceId: `mac-${i}`, deviceSecret: 's', ownerName: 'A', partnerEmail: 'pat@example.com' })
    assert.equal(res.status, 200)
  }
  const res = await s.call('/invite', { deviceId: 'mac-4', deviceSecret: 's', ownerName: 'A', partnerEmail: 'PAT@example.com' })
  assert.equal(res.status, 429)
  assert.equal(s.sent.length, 3)
  s.advance(25 * HOUR)
  assert.equal((await s.call('/invite', { deviceId: 'mac-5', deviceSecret: 's', ownerName: 'A', partnerEmail: 'pat@example.com' })).status, 200)
})

test('more than 20 emails in one hour from all Macs together are refused with 429', async () => {
  const s = setup()
  for (let i = 1; i <= 20; i++) {
    const res = await s.call('/invite', { deviceId: `mac-${i}`, deviceSecret: 's', ownerName: 'A', partnerEmail: `p${i}@example.com` })
    assert.equal(res.status, 200)
  }
  const res = await s.call('/invite', { deviceId: 'mac-21', deviceSecret: 's', ownerName: 'A', partnerEmail: 'p21@example.com' })
  assert.equal(res.status, 429)
  assert.equal(s.sent.length, 20)
})

test('a name with a line break is refused with 400 and no email is sent', async () => {
  const s = setup()
  const res = await s.invite({ ownerName: 'Aman\r\nBcc: x@example.com' })
  assert.equal(res.status, 400)
  assert.equal(s.sent.length, 0)
})

test('turning strict mode off without an approval emails the partner once and keeps it on at the server', async () => {
  const s = setup()
  await s.strictWithPartner()
  const before = s.sent.length
  await s.status(false)
  assert.equal(s.sent.length, before + 1)
  assert.equal(s.sent.at(-1).subject, 'Aman may have uninstalled their app blocker')
  assert.equal(s.record().strict, true)
  await s.status(false)
  assert.equal(s.sent.length, before + 1)
  assert.equal((await s.invite()).status, 409)
})

test('after an approval the Mac can turn strict mode off with no email', async () => {
  const s = setup()
  await s.strictWithPartner()
  await s.call('/unlock', { ...MAC, challenge: 'chal-1' })
  await s.call('/u/tok2', { action: 'approve', authenticatorData: 'ad', clientDataJSON: 'cd', signature: 'sig' })
  await s.status(true)
  const before = s.sent.length
  await s.status(false)
  assert.equal(s.sent.length, before)
  assert.equal(s.record().strict, false)
})

test('a page opened from the email Accept button asks for the fingerprint on load', async () => {
  const s = setup()
  await s.invite()
  const page = await (await s.call('/i/tok1?a=yes', undefined, 'GET')).text()
  assert.match(page, /get\('a'\) === 'yes'/)
  assert.match(page, />Accept</)
})

test('the blocked page names BadAppBlock and holds every checked quote', async () => {
  const s = setup()
  const res = await s.call('/blocked', undefined, 'GET')
  assert.equal(res.status, 200)
  assert.match(res.headers.get('content-type'), /text\/html/)
  const page = await res.text()
  assert.match(page, /is blocked by BadAppBlock/)
  assert.match(page, /Lucius Annaeus Seneca/)
  assert.match(page, /Amelia Earhart/)
  assert.match(page, /location\.hash/)
})

test('an invite link stops working after 7 days and its page says it expired', async () => {
  const s = setup()
  await s.invite()
  s.advance(7 * 24 * HOUR + 1)
  assert.match(await (await s.call('/i/tok1', undefined, 'GET')).text(), /This link expired/)
  assert.equal((await s.call('/i/tok1', { action: 'accept', credentialId: 'c', publicKey: 'k' })).status, 410)
  assert.equal(s.record().partner, null)
})

test('an invite link still works just before 7 days', async () => {
  const s = setup()
  await s.invite()
  s.advance(7 * 24 * HOUR - 1000)
  assert.equal((await s.call('/i/tok1', { action: 'decline' })).status, 200)
})

test('an unlock link stops working after 24 hours and an Approve is refused', async () => {
  const s = setup()
  await s.strictWithPartner()
  await s.call('/unlock', { ...MAC, challenge: 'chal-1' })
  s.advance(24 * HOUR + 1)
  assert.match(await (await s.call('/u/tok2', undefined, 'GET')).text(), /This link expired/)
  const res = await s.call('/u/tok2', { action: 'approve', authenticatorData: 'ad', clientDataJSON: 'cd', signature: 'sig' })
  assert.equal(res.status, 410)
  assert.equal(s.record().unlock.status, 'pending')
})

test('after an unlock expires the Mac is told once and can ask again', async () => {
  const s = setup()
  await s.strictWithPartner()
  await s.call('/unlock', { ...MAC, challenge: 'chal-1' })
  assert.equal((await s.call('/unlock', { ...MAC, challenge: 'chal-2' })).status, 409)
  s.advance(24 * HOUR + 1)
  assert.deepEqual((await (await s.status(true)).json()).unlock, { status: 'expired', assertion: null })
  assert.equal((await (await s.status(true)).json()).unlock, null)
  assert.equal((await s.call('/unlock', { ...MAC, challenge: 'chal-3' })).status, 200)
})

const warnings = (s) => s.sent.filter((m) => m.to === 'owner@example.com')

test('the owner is warned once when the 80th email of the day is sent', async () => {
  const s = setup({ alertEmail: 'owner@example.com' })
  s.advance(DAY - (s.now() % DAY) + HOUR) // start of a fresh day
  for (let i = 1; i <= 85; i++) {
    if (i % 20 === 1 && i > 1) s.advance(HOUR) // stay under the hourly invite limit
    const res = await s.call('/invite', { deviceId: `mac-${i}`, deviceSecret: 's', ownerName: 'A', partnerEmail: `p${i}@example.com` })
    assert.equal(res.status, 200)
    assert.equal(warnings(s).length, i >= 80 ? 1 : 0)
  }
  assert.equal(warnings(s)[0].subject, 'BadAppBlock: 80 of today’s 100 emails sent')
  assert.equal(warnings(s)[0].fromName, 'BadAppBlock')
  assert.equal(warnings(s)[0].html, '<p>Resend has sent 80/100 emails today. Upgrade to send more.</p>')
})

test('the owner is warned once an hour when an invite is refused for the hourly limit', async () => {
  const s = setup({ alertEmail: 'owner@example.com' })
  const inviteFrom = (i) => s.call('/invite', { deviceId: `mac-${i}`, deviceSecret: 's', ownerName: 'A', partnerEmail: `p${i}@example.com` })
  for (let i = 1; i <= 20; i++) await inviteFrom(i)
  assert.equal((await inviteFrom(21)).status, 429)
  assert.equal((await inviteFrom(22)).status, 429)
  assert.equal(warnings(s).length, 1)
  assert.equal(warnings(s)[0].subject, 'BadAppBlock: an invite was refused')
  assert.equal(warnings(s)[0].html, '<p>20/20 invites per hour have been exhausted. Raise your limit to prevent invites being refused.</p>')
  s.advance(HOUR)
  for (let i = 23; i <= 42; i++) await inviteFrom(i)
  assert.equal((await inviteFrom(43)).status, 429)
  assert.equal(warnings(s).length, 2)
})

test('no warning is sent when no owner address is set', async () => {
  const s = setup()
  for (let i = 1; i <= 21; i++) await s.call('/invite', { deviceId: `mac-${i}`, deviceSecret: 's', ownerName: 'A', partnerEmail: `p${i}@example.com` })
  assert.equal(s.sent.length, 20)
})

test('an invite still works when the warning email to the owner fails', async () => {
  const s = setup({ alertEmail: 'owner@example.com', ownerMailFails: true })
  const inviteFrom = (i) => s.call('/invite', { deviceId: `mac-${i}`, deviceSecret: 's', ownerName: 'A', partnerEmail: `p${i}@example.com` })
  s.advance(DAY - (s.now() % DAY) + HOUR)
  for (let i = 1; i <= 80; i++) {
    if (i % 20 === 1 && i > 1) s.advance(HOUR)
    assert.equal((await inviteFrom(i)).status, 200)
  }
  for (let i = 81; i <= 100; i++) await inviteFrom(i)
  assert.equal((await inviteFrom(101)).status, 429)
})
