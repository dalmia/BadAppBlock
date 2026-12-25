import { createApp } from './app.js'

// Sends through Resend (resend.com). EMAIL_FROM is in wrangler.toml, RESEND_API_KEY is a secret.
async function sendWithResend(env, { fromName, to, subject, html }) {
  const res = await fetch('https://api.resend.com/emails', {
    method: 'POST',
    headers: { Authorization: `Bearer ${env.RESEND_API_KEY}`, 'Content-Type': 'application/json' },
    body: JSON.stringify({ from: `${fromName} <${env.EMAIL_FROM}>`, to, subject, html }),
  })
  if (!res.ok) throw new Error(`Resend refused the email: ${res.status} ${await res.text()}`)
}

const appFor = (env) =>
  createApp({
    kv: env.KV,
    sendEmail: (mail) => sendWithResend(env, mail),
    alertEmail: env.ALERT_EMAIL,
    now: Date.now,
    randomToken: () =>
      btoa(String.fromCharCode(...crypto.getRandomValues(new Uint8Array(24))))
        .replace(/\+/g, '-')
        .replace(/\//g, '_'),
  })

export default {
  fetch: (request, env) => appFor(env).fetch(request),
  scheduled: (event, env, ctx) => ctx.waitUntil(appFor(env).scheduled()),
}
