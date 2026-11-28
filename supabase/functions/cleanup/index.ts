// Nightly: delete expired stories, then delete story/reel files nothing points to any more.
import { createClient } from 'npm:@supabase/supabase-js@2';

const admin = createClient(Deno.env.get('SUPABASE_URL')!, Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!);
const bucket = admin.storage.from('media');
const pathOf = (u: string) => decodeURIComponent(new URL(u).pathname.split('/media/')[1] ?? '');

async function listAll(prefix: string) {
  const out: { path: string; created: number }[] = [];
  const { data: top } = await bucket.list(prefix, { limit: 1000 });
  for (const f of top ?? []) {
    if (f.id !== null) continue; // a folder: one per member
    const { data: files } = await bucket.list(`${prefix}/${f.name}`, { limit: 1000 });
    for (const g of files ?? []) if (g.id !== null) out.push({ path: `${prefix}/${f.name}/${g.name}`, created: new Date(g.created_at).getTime() });
  }
  return out;
}

Deno.serve(async (req) => {
  if (req.headers.get('Authorization') !== `Bearer ${Deno.env.get('CLEANUP_SECRET')}`) return new Response('Forbidden', { status: 403 });
  const dayAgo = Date.now() - 24 * 3600 * 1000;
  await admin.from('stories').delete().lt('created_at', new Date(dayAgo).toISOString());
  const [{ data: st }, { data: rl }] = await Promise.all([admin.from('stories').select('media_url'), admin.from('reels').select('video_url')]);
  const keep = new Set([...(st ?? []).map((r) => pathOf(r.media_url)), ...(rl ?? []).map((r) => pathOf(r.video_url))]);
  const files = [...(await listAll('stories')), ...(await listAll('reels'))];
  const stale = files.filter((f) => !keep.has(f.path) && f.created < dayAgo).map((f) => f.path);
  for (let i = 0; i < stale.length; i += 100) await bucket.remove(stale.slice(i, i + 100));
  return new Response(`removed ${stale.length} files`);
});
