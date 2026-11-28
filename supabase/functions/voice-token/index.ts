// Gives a signed-in member a short-lived LiveKit token for one voice room.
import { createClient } from 'npm:@supabase/supabase-js@2';
import { AccessToken } from 'npm:livekit-server-sdk@2';

const cors = { 'Access-Control-Allow-Origin': '*', 'Access-Control-Allow-Headers': 'authorization, content-type, apikey, x-client-info' };

Deno.serve(async (req) => {
  if (req.method === 'OPTIONS') return new Response('ok', { headers: cors });
  const sb = createClient(Deno.env.get('SUPABASE_URL')!, Deno.env.get('SUPABASE_ANON_KEY')!, { global: { headers: { Authorization: req.headers.get('Authorization') ?? '' } } });
  const { data: { user } } = await sb.auth.getUser();
  if (!user) return new Response('Unauthorized', { status: 401, headers: cors });
  const { data: me } = await sb.from('profiles').select('name').eq('id', user.id).maybeSingle(); // RLS: null unless a member
  if (!me) return new Response('Members only', { status: 403, headers: cors });
  const { room } = await req.json();
  const { data: r } = await sb.from('rooms').select('id').eq('id', room).maybeSingle();
  if (!r) return new Response('Unknown room', { status: 404, headers: cors });
  const at = new AccessToken(Deno.env.get('LIVEKIT_API_KEY')!, Deno.env.get('LIVEKIT_API_SECRET')!, { identity: user.id, name: me.name, ttl: '2h' });
  at.addGrant({ roomJoin: true, room: r.id, canPublish: true, canSubscribe: true });
  return new Response(JSON.stringify({ token: await at.toJwt(), url: Deno.env.get('LIVEKIT_URL') }), { headers: { ...cors, 'Content-Type': 'application/json' } });
});
