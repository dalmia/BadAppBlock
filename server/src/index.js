import { WorkerMailer } from 'worker-mailer'
import { createApp } from './app.js'

const appFor = (env) =>
  createApp({
    kv: env.KV,
    sendEmail: ({ to, subject, html }) =>
      WorkerMailer.send(
        {
          host: 'smtp.gmail.com',
          port: 587,
          secure: false,
          startTls: true,
          authType: 'plain',
          credentials: { username: env.GMAIL_USER, password: env.GMAIL_APP_PASSWORD },
        },
        { from: { name: 'BadAppBlock', email: env.GMAIL_USER }, to, subject, html },
      ),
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
