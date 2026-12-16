/**
 * Zero-dependency Cloudflare Worker for Arangam LiveKit token generation.
 * Uses Web Crypto API (HS256) so it deploys on Cloudflare's free tier in seconds.
 */

const ROOM_CODE_REGEX = /^[a-z0-9]{3}-[a-z0-9]{4}-[a-z0-9]{3}$/;
const VALID_ROOM_TYPES = new Set([
  'classroom',
  'discussion',
  'presentation',
  'casual',
]);

function base64UrlEncode(input) {
  const bytes =
    typeof input === 'string' ? new TextEncoder().encode(input) : new Uint8Array(input);
  let binary = '';
  for (let i = 0; i < bytes.length; i++) {
    binary += String.fromCharCode(bytes[i]);
  }
  return btoa(binary).replace(/\+/g, '-').replace(/\//g, '_').replace(/=+$/, '');
}

async function signJwtHS256(payload, secret) {
  const header = { alg: 'HS256', typ: 'JWT' };
  const encodedHeader = base64UrlEncode(JSON.stringify(header));
  const encodedPayload = base64UrlEncode(JSON.stringify(payload));
  const signingInput = `${encodedHeader}.${encodedPayload}`;

  const key = await crypto.subtle.importKey(
    'raw',
    new TextEncoder().encode(secret),
    { name: 'HMAC', hash: 'SHA-256' },
    false,
    ['sign'],
  );
  const signature = await crypto.subtle.sign(
    'HMAC',
    key,
    new TextEncoder().encode(signingInput),
  );
  return `${signingInput}.${base64UrlEncode(signature)}`;
}

function corsHeaders(env) {
  return {
    'Access-Control-Allow-Origin': env.ALLOWED_ORIGINS || '*',
    'Access-Control-Allow-Methods': 'GET, POST, OPTIONS',
    'Access-Control-Allow-Headers': 'Content-Type, Authorization',
  };
}

function jsonResponse(body, status, env) {
  return new Response(JSON.stringify(body), {
    status,
    headers: {
      'Content-Type': 'application/json',
      ...corsHeaders(env),
    },
  });
}

export default {
  async fetch(request, env) {
    if (request.method === 'OPTIONS') {
      return new Response(null, { status: 204, headers: corsHeaders(env) });
    }

    const url = new URL(request.url);

    if (request.method === 'GET' && url.pathname === '/health') {
      return jsonResponse(
        {
          ok: true,
          service: 'arangam-token-worker',
          configured: Boolean(
            env.LIVEKIT_URL && env.LIVEKIT_API_KEY && env.LIVEKIT_API_SECRET,
          ),
        },
        200,
        env,
      );
    }

    if (request.method === 'POST' && url.pathname === '/api/token') {
      if (!env.LIVEKIT_URL || !env.LIVEKIT_API_KEY || !env.LIVEKIT_API_SECRET) {
        return jsonResponse(
          { error: 'LIVEKIT_URL, LIVEKIT_API_KEY, and LIVEKIT_API_SECRET are required.' },
          500,
          env,
        );
      }

      const body = await request.json();
      const roomCode = String(body.roomCode || '').trim().toLowerCase();
      const participantName = String(body.participantName || '').trim();
      const identity = String(body.identity || '').trim();
      const requestedType = String(body.roomType || 'casual').trim().toLowerCase();
      const isHost = Boolean(body.isHost);

      if (!ROOM_CODE_REGEX.test(roomCode)) {
        return jsonResponse({ error: 'Invalid meeting code format.' }, 400, env);
      }
      if (!participantName || !identity) {
        return jsonResponse(
          { error: 'participantName and identity are required.' },
          400,
          env,
        );
      }

      const roomType = VALID_ROOM_TYPES.has(requestedType) ? requestedType : 'casual';
      const isListenOnlyGuest =
        !isHost && (roomType === 'classroom' || roomType === 'presentation');
      const role = isHost ? 'host' : isListenOnlyGuest ? 'audience' : 'speaker';
      const onStage = !isListenOnlyGuest;

      const now = Math.floor(Date.now() / 1000);
      const claims = {
        iss: env.LIVEKIT_API_KEY,
        sub: identity,
        nbf: now - 10,
        exp: now + 6 * 3600,
        name: participantName,
        metadata: JSON.stringify({
          role,
          onStage,
          handRaised: false,
          roomType,
        }),
        video: {
          roomJoin: true,
          room: roomCode,
          canPublish: onStage,
          canSubscribe: true,
          canPublishData: true,
          canUpdateOwnMetadata: true,
          roomAdmin: isHost,
        },
      };

      const token = await signJwtHS256(claims, env.LIVEKIT_API_SECRET);
      return jsonResponse(
        {
          token,
          url: env.LIVEKIT_URL,
          roomCode,
          roomType,
          role,
          onStage,
        },
        200,
        env,
      );
    }

    return jsonResponse({ error: 'Not found' }, 404, env);
  },
};
