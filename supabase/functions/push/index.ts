// Sends a phone push when a row is added to `notifications` (wired by a Database Webhook).
import { createClient } from 'npm:@supabase/supabase-js@2';
import { JWT } from 'npm:google-auth-library@9';

const sa = JSON.parse(Deno.env.get('FCM_SERVICE_ACCOUNT')!);
const admin = createClient(Deno.env.get('SUPABASE_URL')!, Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!);
const text: Record<string, string> = {
  like: 'liked your post', comment: 'commented on your post', reel_comment: 'commented on your reel',
  message: 'sent you a message', joined: 'joined with your invite',
};

Deno.serve(async (req) => {
  const { record } = await req.json();
  const [{ data: toks }, { data: actor }] = await Promise.all([
    admin.from('device_tokens').select('token').eq('user_id', record.user_id),
    admin.from('profiles').select('name').eq('id', record.actor).maybeSingle(),
  ]);
  if (!toks?.length) return new Response('no devices');
  const jwt = new JWT({ email: sa.client_email, key: sa.private_key, scopes: ['https://www.googleapis.com/auth/firebase.messaging'] });
  const { token } = await jwt.getAccessToken();
  await Promise.all(toks.map(async (t) => {
    const r = await fetch(`https://fcm.googleapis.com/v1/projects/${sa.project_id}/messages:send`, {
      method: 'POST',
      headers: { Authorization: `Bearer ${token}`, 'Content-Type': 'application/json' },
      body: JSON.stringify({ message: { token: t.token, notification: { title: 'Dhartiputra', body: `${actor?.name ?? 'Someone'} ${text[record.kind] ?? 'sent you a notification'}` } } }),
    });
    if (r.status === 404) await admin.from('device_tokens').delete().eq('token', t.token);
  }));
  return new Response('ok');
});
