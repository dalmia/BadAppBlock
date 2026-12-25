import { QUOTES } from './quotes.js'

const MINUTE = 60 * 1000
const INVITE_GAP = 10 * MINUTE
const SILENCE = 3 * 24 * 60 * MINUTE
const HOUR = 60 * MINUTE
const DAY = 24 * HOUR
// Caps on invite emails, so nobody can use the server to send spam.
const INVITES_PER_ADDRESS_PER_DAY = 3
const INVITES_PER_HOUR = 20
// Resend's free plan sends 100 emails a day. The owner is warned at this many.
const WARN_AT_EMAILS_PER_DAY = 80
// How long the links in the emails work.
const INVITE_TTL = 7 * DAY
const UNLOCK_TTL = DAY

const isStr = (v, max = 500) => typeof v === 'string' && v.length > 0 && v.length <= max
const isB64 = (v) => isStr(v, 4096) && /^[A-Za-z0-9_-]+$/.test(v)
// No control characters, so a name cannot add lines to an email's headers.
const isName = (v) => isStr(v, 100) && !/[\x00-\x1f\x7f]/.test(v)
const isEmail = (v) => isStr(v, 254) && /^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(v)

const esc = (s) =>
  String(s).replace(/[&<>"']/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' })[c])
// JSON that is safe inside <script>
const jsData = (v) => JSON.stringify(v).replace(/</g, '\\u003c')

const json = (body, status = 200) =>
  new Response(JSON.stringify(body), { status, headers: { 'content-type': 'application/json' } })
const fail = (status, error) => json({ error }, status)
const html = (body) => new Response(body, { headers: { 'content-type': 'text/html; charset=utf-8' } })

async function sha256(s) {
  const buf = await crypto.subtle.digest('SHA-256', new TextEncoder().encode(s))
  return [...new Uint8Array(buf)].map((b) => b.toString(16).padStart(2, '0')).join('')
}

// Both buttons open the same page, where the partner answers. A link alone never answers,
// because mail apps open links in the background to check them.
function email(heading, link, yes, no) {
  // A table, because mail apps drop the width and spacing of plain links.
  const a = (label, style, answer) =>
    `<td style="padding:0 10px 0 0"><a href="${esc(link)}?a=${answer}" style="display:block;width:140px;padding:13px 0;border-radius:10px;text-align:center;font-size:16px;font-weight:600;text-decoration:none;${style}">${label}</a></td>`
  const buttons = link
    ? `<table role="presentation" cellpadding="0" cellspacing="0" border="0"><tr>${a(yes, 'background:#2F62F0;color:#FFFFFF', 'yes')}${a(no, 'border:1px solid #2A3150;color:#F2F4FA', 'no')}</tr></table>`
    : ''
  return `<div style="background:#0E1220;color:#F2F4FA;font-family:Inter,system-ui,sans-serif;padding:32px"><h1 style="margin:0 0 22px;font-size:22px;font-weight:700;line-height:1.3;color:#F2F4FA">${esc(heading)}</h1>${buttons}</div>`
}

const stoppedSubject = (rec) => `${rec.ownerName} may have uninstalled their app blocker`
const inviteLine = (name) => `${name} is requesting you to be their accountability partner`
const unlockLine = (name) => `${name} is requesting to turn off strict mode`
const fromName = (name) => `${name} from BadAppBlock`

const STYLE = `body{margin:0;background:#0E1220;color:#F2F4FA;font-family:Inter,system-ui,sans-serif}
main{max-width:390px;margin:0 auto;min-height:100vh;box-sizing:border-box;padding:32px;display:flex;flex-direction:column;align-items:center;justify-content:center;gap:18px;text-align:center}
h1{margin:0;font-size:28px;font-weight:700;line-height:1.3}
.row{display:flex;gap:10px;width:100%}
button{flex:1;height:52px;border-radius:10px;font:600 17px Inter,system-ui,sans-serif;color:#F2F4FA;background:none;border:1px solid #2A3150}
button.blue{background:#2F62F0;border:none;color:#FFFFFF}
button:disabled{opacity:.6}
.dot{width:96px;height:96px;border-radius:48px;display:flex;align-items:center;justify-content:center}`

function page(main, script = '') {
  return `<!doctype html><html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>BadAppBlock</title><style>${STYLE}</style></head><body><main id="m">${main}</main>${script}</body></html>`
}

// The page a browser tab turns into when it hits a blocked site. The site name comes after #.
const BLOCKED_PAGE = `<!doctype html><html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>Blocked by BadAppBlock</title><style>
body{margin:0;min-height:100vh;background:#0E1220;color:#F2F4FA;font-family:Inter,system-ui,-apple-system,sans-serif;display:flex;align-items:center;justify-content:center}
main{max-width:820px;padding:64px 32px;display:flex;flex-direction:column;align-items:center;gap:28px;text-align:center}
.site{font-size:18px;font-weight:600;color:#A9B0C6}
figure{margin:24px 0 0;display:flex;flex-direction:column;gap:18px}
blockquote{margin:0;font-size:40px;font-weight:700;line-height:1.25}
figcaption{font-size:20px;font-style:italic;color:#A9B0C6}
@media (max-width:600px){blockquote{font-size:28px}}
</style></head><body><main>
<svg width="96" height="96" viewBox="140 110 232 300" role="img" aria-label="BadAppBlock shield"><path d="M256 120 L366 162 V250 C366 322 318 372 256 392 C194 372 146 322 146 250 V162 Z" fill="#2F62F0"/><path d="M196 316 L316 196" stroke="#FFFFFF" stroke-width="30" stroke-linecap="round"/></svg>
<div class="site" id="site"></div>
<figure><blockquote id="quote"></blockquote><figcaption id="author"></figcaption></figure>
</main><script>
const QUOTES = ${jsData(QUOTES)}
const site = decodeURIComponent(location.hash.slice(1)) || 'This site'
document.getElementById('site').textContent = site + ' is blocked by BadAppBlock'
const q = QUOTES[Math.floor(Math.random() * QUOTES.length)]
document.getElementById('quote').textContent = '\u201C' + q.text + '\u201D'
document.getElementById('author').textContent = q.work ? q.author + ', ' + q.work : q.author
</script></body></html>`

const answered = () => page('<h1>Already answered</h1>')
// Matches design/mockups/v1 screen 8: a grey clock and one line.
const expiredPage = () =>
  page(
    '<div class="dot" style="background:#A9B0C6"><svg width="44" height="44" viewBox="0 0 24 24" fill="none" stroke="#0E1220" stroke-width="2.6" stroke-linecap="round" role="img" aria-label="Expired"><circle cx="12" cy="12" r="8"/><path d="M12 8v4l3 2"/></svg></div><h1>This link expired</h1>',
  )
const isExpired = (item, at) =>
  item.status === 'pending' && at - (item.sentAt ?? item.createdAt) > (item.sentAt ? INVITE_TTL : UNLOCK_TTL)

// Page with two buttons. `run(yes)` in the browser returns the JSON to POST back.
function askPage(heading, yes, no, words, data, run) {
  return page(
    `<h1>${esc(heading)}</h1><div class="row"><button class="blue" id="yes">${yes}</button><button id="no">${no}</button></div>`,
    `<script>
const D = ${jsData(data)};
const b64 = (buf) => btoa(String.fromCharCode(...new Uint8Array(buf))).replace(/\\+/g, '-').replace(/\\//g, '_').replace(/=+$/, '');
const bytes = (s) => Uint8Array.from(atob(s.replace(/-/g, '+').replace(/_/g, '/')), (c) => c.charCodeAt(0));
const show = (h) => { m.innerHTML = h };
const TICK = '<svg width="48" height="48" viewBox="0 0 24 24" fill="none" stroke="#0E1220" stroke-width="3" stroke-linecap="round" stroke-linejoin="round" role="img" aria-label="Done"><path d="M5 12.5l4.5 4.5L19 7.5"/></svg>';
const CROSS = '<svg width="40" height="40" viewBox="0 0 24 24" fill="none" stroke="#0E1220" stroke-width="3" stroke-linecap="round" role="img" aria-label="No"><path d="M6 6l12 12M18 6L6 18"/></svg>';
const done = (ok) => show('<div class="dot" style="background:' + (ok ? '#3FCF8E' : '#A9B0C6') + '">' + (ok ? TICK : CROSS) + '</div><h1>' + (ok ? '${words[0]}' : '${words[1]}') + '</h1>');
const NO_PASSKEY = '<h1>This phone cannot do this. Try another browser</h1>';
const run = ${run};
if (!window.PublicKeyCredential) show(NO_PASSKEY);
async function answer(ok) {
  for (const b of document.querySelectorAll('button')) b.disabled = true;
  try {
    const body = await run(ok);
    const r = await fetch(location.href, { method: 'POST', headers: { 'content-type': 'application/json' }, body: JSON.stringify(body) });
    if (r.status === 409) return show('<h1>Already answered</h1>');
    if (r.ok) return done(ok);
  } catch (e) {
    if (e && e.message === 'no passkey') return show(NO_PASSKEY);
  }
  for (const b of document.querySelectorAll('button')) b.disabled = false;
}
yes.onclick = () => answer(true);
no.onclick = () => answer(false);
// Accept or Approve tapped in the email: ask for the fingerprint straight away.
// If the browser wants a tap first, the buttons stay on the page.
if (new URLSearchParams(location.search).get('a') === 'yes' && window.PublicKeyCredential) answer(true);
</script>`,
  )
}

const INVITE_RUN = `async (ok) => {
  if (!ok) return { action: 'decline' };
  const c = await navigator.credentials.create({ publicKey: {
    rp: { name: 'BadAppBlock', id: location.hostname },
    user: { id: crypto.getRandomValues(new Uint8Array(16)), name: D.email, displayName: D.email },
    challenge: crypto.getRandomValues(new Uint8Array(32)),
    pubKeyCredParams: [{ type: 'public-key', alg: -7 }],
    authenticatorSelection: { userVerification: 'required', residentKey: 'preferred' },
  } });
  if (!c.response.getPublicKey) throw new Error('no passkey');
  return { action: 'accept', credentialId: b64(c.rawId), publicKey: b64(c.response.getPublicKey()) };
}`

const UNLOCK_RUN = `async (ok) => {
  if (!ok) return { action: 'deny' };
  const c = await navigator.credentials.get({ publicKey: {
    challenge: bytes(D.challenge),
    allowCredentials: [{ type: 'public-key', id: bytes(D.credentialId) }],
    userVerification: 'required',
    rpId: location.hostname,
  } });
  return { action: 'approve', authenticatorData: b64(c.response.authenticatorData), clientDataJSON: b64(c.response.clientDataJSON), signature: b64(c.response.signature) };
}`

export function createApp({ kv, sendEmail: deliver, now, randomToken, alertEmail }) {
  // Tells the owner, if an address is set, that a limit is near or was hit.
  // A warning that fails to send must never fail the request that triggered it.
  async function warn(subject, body) {
    if (!alertEmail) return
    try {
      await deliver({ fromName: 'BadAppBlock', to: alertEmail, subject, html: `<p>${esc(body)}</p>` })
    } catch (e) {
      console.error('Warning email to the owner failed', e)
    }
  }

  // Sends one email and counts it, so the owner hears before Resend's daily limit is reached.
  async function sendEmail(mail) {
    await deliver(mail)
    const key = `count:sent:${Math.floor(now() / DAY)}`
    const sent = (Number(await kv.get(key)) || 0) + 1
    await kv.put(key, String(sent), { expirationTtl: 2 * 24 * 60 * 60 })
    const warned = `warned:day:${Math.floor(now() / DAY)}`
    if (sent >= WARN_AT_EMAILS_PER_DAY && !(await kv.get(warned))) {
      await kv.put(warned, '1', { expirationTtl: 2 * 24 * 60 * 60 })
      await warn('BadAppBlock: 80 of today’s 100 emails sent', 'Resend has sent 80/100 emails today. Upgrade to send more.')
    }
  }

  const load = async (key) => JSON.parse((await kv.get(key)) ?? 'null')
  const save = (id, rec) => kv.put(`device:${id}`, JSON.stringify(rec))

  // Finds the device a token belongs to, or null if the token is unknown or already answered.
  async function byToken(kind, token) {
    const id = await kv.get(`${kind}:${token}`)
    const rec = id && (await load(`device:${id}`))
    const item = rec?.[kind]
    if (item?.token !== token || item.status !== 'pending') return null
    return { id, rec, expired: isExpired(item, now()) }
  }

  // Checks deviceId and deviceSecret. The first call from a deviceId registers it.
  async function device(body) {
    if (!isStr(body.deviceId, 200) || !isStr(body.deviceSecret, 200)) return { error: fail(400, 'bad device') }
    const id = body.deviceId
    const hash = await sha256(body.deviceSecret)
    let rec = await load(`device:${id}`)
    if (!rec) {
      rec = { secretHash: hash, ownerName: '', partnerEmail: '', invite: null, partner: null, unlock: null, strict: false, lastSeen: now(), alerted: false }
      await save(id, rec)
    }
    if (rec.secretHash !== hash) return { error: fail(403, 'wrong secret') }
    return { id, rec }
  }

  async function invite(body, origin) {
    const { id, rec, error } = await device(body)
    if (error) return error
    if (rec.strict) return fail(409, 'strict mode is on')
    if (rec.invite && now() - rec.invite.sentAt < INVITE_GAP) return fail(429, 'too soon')
    if (!isName(body.ownerName?.trim())) return fail(400, 'bad name')
    if (!isEmail(body.partnerEmail)) return fail(400, 'bad email')
    const perAddress = `count:to:${body.partnerEmail.toLowerCase()}:${Math.floor(now() / DAY)}`
    const perHour = `count:all:${Math.floor(now() / HOUR)}`
    const counts = [Number(await kv.get(perAddress)) || 0, Number(await kv.get(perHour)) || 0]
    if (counts[1] >= INVITES_PER_HOUR) {
      const warned = `warned:hour:${Math.floor(now() / HOUR)}`
      if (!(await kv.get(warned))) {
        await kv.put(warned, '1', { expirationTtl: 2 * 60 * 60 })
        await warn('BadAppBlock: an invite was refused', `${INVITES_PER_HOUR}/${INVITES_PER_HOUR} invites per hour have been exhausted. Raise your limit to prevent invites being refused.`)
      }
    }
    if (counts[0] >= INVITES_PER_ADDRESS_PER_DAY || counts[1] >= INVITES_PER_HOUR) return fail(429, 'too many invites')
    const token = randomToken()
    const ownerName = body.ownerName.trim()
    const subject = inviteLine(ownerName)
    await sendEmail({ fromName: fromName(ownerName), to: body.partnerEmail, subject, html: email(subject, `${origin}/i/${token}`, 'Accept', 'Decline') })
    await kv.put(perAddress, String(counts[0] + 1), { expirationTtl: 2 * 24 * 60 * 60 })
    await kv.put(perHour, String(counts[1] + 1), { expirationTtl: 2 * 60 * 60 })
    if (rec.invite) await kv.delete(`invite:${rec.invite.token}`)
    await kv.put(`invite:${token}`, id)
    Object.assign(rec, { ownerName, partnerEmail: body.partnerEmail, invite: { token, status: 'pending', sentAt: now() }, partner: null })
    await save(id, rec)
    return json({ ok: true })
  }

  async function answerInvite(token, body) {
    const found = await byToken('invite', token)
    if (!found) return fail(409, 'already answered')
    if (found.expired) return fail(410, 'expired')
    const { id, rec } = found
    if (body.action === 'accept') {
      if (!isB64(body.credentialId) || !isB64(body.publicKey)) return fail(400, 'bad key')
      rec.partner = { credentialId: body.credentialId, publicKey: body.publicKey }
      rec.invite.status = 'accepted'
    } else if (body.action === 'decline') {
      rec.invite.status = 'declined'
    } else return fail(400, 'bad action')
    await kv.delete(`invite:${token}`)
    await save(id, rec)
    return json({ ok: true })
  }

  async function unlock(body, origin) {
    const { id, rec, error } = await device(body)
    if (error) return error
    const waiting = rec.unlock?.status === 'pending' && !isExpired(rec.unlock, now())
    if (!rec.strict || !rec.partner || waiting)
      return fail(409, 'cannot ask to unlock')
    if (!isB64(body.challenge)) return fail(400, 'bad challenge')
    const token = randomToken()
    const subject = unlockLine(rec.ownerName)
    await sendEmail({ fromName: fromName(rec.ownerName), to: rec.partnerEmail, subject, html: email(subject, `${origin}/u/${token}`, 'Approve', 'Deny') })
    if (rec.unlock) await kv.delete(`unlock:${rec.unlock.token}`)
    await kv.put(`unlock:${token}`, id)
    rec.unlock = { token, challenge: body.challenge, status: 'pending', assertion: null, createdAt: now() }
    await save(id, rec)
    return json({ ok: true })
  }

  async function answerUnlock(token, body) {
    const found = await byToken('unlock', token)
    if (!found) return fail(409, 'already answered')
    if (found.expired) return fail(410, 'expired')
    const { id, rec } = found
    if (body.action === 'approve') {
      const { authenticatorData, clientDataJSON, signature } = body
      if (![authenticatorData, clientDataJSON, signature].every(isB64)) return fail(400, 'bad assertion')
      // Stored as is. The Mac checks the signature, not the server.
      rec.unlock.assertion = { authenticatorData, clientDataJSON, signature }
      rec.unlock.status = 'approved'
      // Only now may the Mac report strict mode off without the partner being told.
      rec.mayTurnOff = true
    } else if (body.action === 'deny') {
      rec.unlock.status = 'denied'
    } else return fail(400, 'bad action')
    await kv.delete(`unlock:${token}`)
    await save(id, rec)
    return json({ ok: true })
  }

  async function status(body) {
    const { id, rec, error } = await device(body)
    if (error) return error
    if (typeof body.strict !== 'boolean') return fail(400, 'bad strict')
    // An unlock nobody answered in time: tell the Mac once, so it offers Ask to unlock again.
    if (rec.unlock && isExpired(rec.unlock, now())) rec.unlock.status = 'expired'
    const out = {
      partner: rec.invite
        ? { status: rec.invite.status, credentialId: rec.partner?.credentialId ?? null, publicKey: rec.partner?.publicKey ?? null }
        : null,
      unlock: rec.unlock ? { status: rec.unlock.status, assertion: rec.unlock.assertion } : null,
    }
    if (rec.unlock && rec.unlock.status !== 'pending') rec.unlock = null
    rec.lastSeen = now()
    if (body.strict) Object.assign(rec, { strict: true, alerted: false })
    else if (!rec.strict || rec.mayTurnOff) Object.assign(rec, { strict: false, mayTurnOff: false })
    else if (!rec.alerted && rec.partner) {
      // Strict mode went off on the Mac without an approval. Tell the partner, and keep it on here.
      await sendEmail({ fromName: fromName(rec.ownerName), to: rec.partnerEmail, subject: stoppedSubject(rec), html: email(stoppedSubject(rec)) })
      rec.alerted = true
    }
    await save(id, rec)
    return json(out)
  }

  async function showPage(kind, token) {
    const found = await byToken(kind, token)
    if (!found) return html(answered())
    if (found.expired) return html(expiredPage())
    const { rec } = found
    return html(
      kind === 'invite'
        ? askPage(inviteLine(rec.ownerName), 'Accept', 'Decline', ['Accepted', 'Declined'], { email: rec.partnerEmail }, INVITE_RUN)
        : askPage(unlockLine(rec.ownerName), 'Approve', 'Deny', ['Approved', 'Denied'], { challenge: rec.unlock.challenge, credentialId: rec.partner.credentialId }, UNLOCK_RUN),
    )
  }

  async function fetch(request) {
    const url = new URL(request.url)
    const macRoute = { '/invite': invite, '/unlock': unlock, '/status': status }[url.pathname]
    const tokenRoute = url.pathname.match(/^\/([iu])\/([A-Za-z0-9_-]+)$/)
    if (url.pathname === '/blocked' && request.method === 'GET') return html(BLOCKED_PAGE)
    if (!macRoute && !tokenRoute) return fail(404, 'not found')
    const kind = tokenRoute?.[1] === 'i' ? 'invite' : 'unlock'
    if (tokenRoute && request.method === 'GET') return showPage(kind, tokenRoute[2])
    if (request.method !== 'POST') return fail(405, 'method not allowed')
    let body
    try {
      body = await request.json()
    } catch {
      return fail(400, 'bad json')
    }
    if (!body || typeof body !== 'object') return fail(400, 'bad json')
    if (macRoute) return macRoute(body, url.origin)
    return kind === 'invite' ? answerInvite(tokenRoute[2], body) : answerUnlock(tokenRoute[2], body)
  }

  // ponytail: reads every device each hour; fine for a few thousand Macs, add an index of strict devices past that.
  async function scheduled() {
    let cursor
    do {
      const page = await kv.list({ prefix: 'device:', cursor })
      for (const { name } of page.keys) {
        const rec = await load(name)
        if (!rec?.strict || rec.alerted || !rec.partner || now() - rec.lastSeen <= SILENCE) continue
        await sendEmail({ fromName: fromName(rec.ownerName), to: rec.partnerEmail, subject: stoppedSubject(rec), html: email(stoppedSubject(rec)) })
        rec.alerted = true
        await kv.put(name, JSON.stringify(rec))
      }
      cursor = page.list_complete ? undefined : page.cursor
    } while (cursor)
  }

  return { fetch, scheduled }
}
