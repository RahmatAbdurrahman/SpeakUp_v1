// get-live-token: terbitkan token LiveKit short-lived untuk broadcaster/viewer.
// - is_minor terkunci dari Live Rooms & Match Partner (PRD Bagian 9 #7) — dicek
//   ulang di sini sebagai defense-in-depth (RLS baru menahan insert live_rooms,
//   endpoint ini menahan penerbitan token akses media secara langsung).
// - broadcaster diizinkan untuk host room ATAU partner sesi duet (TASK-G5).
// - viewer diizinkan hanya kalau room berstatus 'live' dan viewer tidak diblokir host.
// Tidak pakai SDK livekit-server-sdk (risiko kompatibilitas npm di Deno edge
// runtime) — JWT HS256 ditandatangani manual pakai Web Crypto, formatnya persis
// spek LiveKit access token.
import { createClient } from "npm:@supabase/supabase-js@2";

function cors() {
  return {
    "Access-Control-Allow-Origin": "*",
    "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  };
}

function json(body: unknown, status = 200) {
  return new Response(JSON.stringify(body), { status, headers: { "Content-Type": "application/json", ...cors() } });
}

function userClient(req: Request) {
  return createClient(
    Deno.env.get("SUPABASE_URL")!,
    Deno.env.get("SUPABASE_ANON_KEY")!,
    { global: { headers: { Authorization: req.headers.get("Authorization") ?? "" } } },
  );
}

function base64url(bytes: Uint8Array) {
  let binary = "";
  for (let i = 0; i < bytes.length; i++) binary += String.fromCharCode(bytes[i]);
  return btoa(binary).replace(/\+/g, "-").replace(/\//g, "_").replace(/=+$/, "");
}

async function signLiveKitToken(opts: {
  apiKey: string;
  apiSecret: string;
  identity: string;
  room: string;
  canPublish: boolean;
  ttlSeconds: number;
}) {
  const now = Math.floor(Date.now() / 1000);
  const header = { alg: "HS256", typ: "JWT" };
  const payload = {
    iss: opts.apiKey,
    sub: opts.identity,
    jti: opts.identity,
    nbf: now,
    exp: now + opts.ttlSeconds,
    video: {
      room: opts.room,
      roomJoin: true,
      canPublish: opts.canPublish,
      canSubscribe: true,
      canPublishData: true,
    },
  };
  const enc = (obj: unknown) => base64url(new TextEncoder().encode(JSON.stringify(obj)));
  const data = `${enc(header)}.${enc(payload)}`;
  const key = await crypto.subtle.importKey(
    "raw",
    new TextEncoder().encode(opts.apiSecret),
    { name: "HMAC", hash: "SHA-256" },
    false,
    ["sign"],
  );
  const sig = await crypto.subtle.sign("HMAC", key, new TextEncoder().encode(data));
  return `${data}.${base64url(new Uint8Array(sig))}`;
}

const TTL_SECONDS = 600; // token short-lived, 10 menit

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response(null, { headers: cors() });
  try {
    const { room_id, role } = await req.json();
    if (!room_id || !["broadcaster", "viewer"].includes(role)) {
      return json({ error: "room_id dan role ('broadcaster'|'viewer') wajib diisi" }, 400);
    }

    const supabase = userClient(req);
    const { data: userData, error: userErr } = await supabase.auth.getUser();
    if (userErr || !userData.user) return json({ error: "Unauthorized" }, 401);
    const uid = userData.user.id;

    const { data: profile } = await supabase.from("profiles").select("is_minor").eq("id", uid).single();
    if (profile?.is_minor) {
      return json({ error: "Akun di bawah 18 tahun tidak bisa mengakses Live Rooms / Match Partner" }, 403);
    }

    const { data: room, error: roomErr } = await supabase
      .from("live_rooms")
      .select("id, session_id, host_id, status")
      .eq("id", room_id)
      .single();
    if (roomErr || !room) return json({ error: "Room tidak ditemukan" }, 404);

    let canPublish = false;
    if (role === "broadcaster") {
      if (room.host_id === uid) {
        canPublish = true;
      } else {
        // Partner sesi duet (TASK-G5): sesi milik caller yang terhubung ke
        // session room ini lewat paired_session_id, dua arah.
        const { data: linked } = await supabase
          .from("simulation_sessions")
          .select("id, simulation_id, simulations!inner(user_id)")
          .or(`id.eq.${room.session_id},paired_session_id.eq.${room.session_id}`);
        canPublish = (linked ?? []).some((row: { simulations: { user_id: string } }) => row.simulations.user_id === uid);
      }
      if (!canPublish) return json({ error: "Tidak berwenang menjadi broadcaster di room ini" }, 403);
    } else {
      if (room.status !== "live") return json({ error: "Room belum live / masih privat" }, 403);
      const { data: blocked } = await supabase
        .from("blocks")
        .select("blocker_id")
        .eq("blocker_id", room.host_id)
        .eq("blocked_id", uid)
        .maybeSingle();
      if (blocked) return json({ error: "Kamu diblokir oleh host room ini" }, 403);
    }

    const apiKey = Deno.env.get("LIVEKIT_API_KEY");
    const apiSecret = Deno.env.get("LIVEKIT_API_SECRET");
    if (!apiKey || !apiSecret) {
      return json({ error: "LIVEKIT_API_KEY / LIVEKIT_API_SECRET belum di-set di Supabase Edge Function secrets." }, 500);
    }

    const token = await signLiveKitToken({
      apiKey,
      apiSecret,
      identity: uid,
      room: room_id,
      canPublish,
      ttlSeconds: TTL_SECONDS,
    });

    return json({ token, expires_in: TTL_SECONDS });
  } catch (e) {
    console.error("get-live-token error:", (e as Error).message);
    return json({ error: "Terjadi kesalahan internal" }, 500);
  }
});
