import 'dotenv/config';
import express from 'express';
import cors from 'cors';
import {
  AccessToken,
  RoomServiceClient,
  TokenVerifier,
} from 'livekit-server-sdk';

const app = express();

const PORT = Number(process.env.PORT || 3001);
const LIVEKIT_URL = (process.env.LIVEKIT_URL || '').trim();
const LIVEKIT_API_KEY = (process.env.LIVEKIT_API_KEY || '').trim();
const LIVEKIT_API_SECRET = (process.env.LIVEKIT_API_SECRET || '').trim();
const ALLOWED_ORIGINS = (process.env.ALLOWED_ORIGINS || '*').trim();

// Convert wss:// to https:// for LiveKit's HTTP RoomServiceClient
function toHttpHost(wsUrl) {
  if (wsUrl.startsWith('wss://')) return 'https://' + wsUrl.slice(6);
  if (wsUrl.startsWith('ws://')) return 'http://' + wsUrl.slice(5);
  return wsUrl;
}

const roomService =
  LIVEKIT_URL && LIVEKIT_API_KEY && LIVEKIT_API_SECRET
    ? new RoomServiceClient(
        toHttpHost(LIVEKIT_URL),
        LIVEKIT_API_KEY,
        LIVEKIT_API_SECRET,
      )
    : null;

const tokenVerifier =
  LIVEKIT_API_KEY && LIVEKIT_API_SECRET
    ? new TokenVerifier(LIVEKIT_API_KEY, LIVEKIT_API_SECRET)
    : null;

// Configure CORS
const corsOptions =
  ALLOWED_ORIGINS === '*'
    ? { origin: true }
    : {
        origin: ALLOWED_ORIGINS.split(',').map((o) => o.trim()),
      };

app.use(cors(corsOptions));
app.use(express.json({ limit: '64kb' }));

// Valid room types and their default participant permissions
const VALID_ROOM_TYPES = new Set([
  'classroom',
  'discussion',
  'presentation',
  'casual',
]);

// Room code format: abc-defg-hij (lowercase alphanumeric)
const ROOM_CODE_REGEX = /^[a-z0-9]{3}-[a-z0-9]{4}-[a-z0-9]{3}$/;

function assertEnvConfigured(res) {
  if (!LIVEKIT_URL || !LIVEKIT_API_KEY || !LIVEKIT_API_SECRET) {
    res.status(500).json({
      error:
        'Server misconfigured: LIVEKIT_URL, LIVEKIT_API_KEY, and LIVEKIT_API_SECRET must be set in environment variables.',
    });
    return false;
  }
  return true;
}

/**
 * Determine whether a joining participant starts on stage with publish rights.
 */
function resolveInitialAccess(roomType, isHost) {
  if (isHost) {
    return { role: 'host', onStage: true, canPublish: true };
  }
  switch (roomType) {
    case 'classroom':
    case 'presentation':
      // Audience joins listen-only and can raise hand to request stage access
      return { role: 'audience', onStage: false, canPublish: false };
    case 'discussion':
    case 'casual':
    default:
      // Open rooms allow everyone to publish audio/video immediately
      return { role: 'speaker', onStage: true, canPublish: true };
  }
}

/**
 * Health check endpoint for Render / uptime monitors.
 */
app.get('/health', (_req, res) => {
  res.json({
    ok: true,
    service: 'arangam-token-server',
    configured: Boolean(LIVEKIT_URL && LIVEKIT_API_KEY && LIVEKIT_API_SECRET),
  });
});

/**
 * POST /api/token
 * Body: { roomCode, participantName, identity, roomType, isHost }
 * Returns: { token, url, roomType, role, onStage }
 */
app.post('/api/token', async (req, res) => {
  if (!assertEnvConfigured(res)) return;

  try {
    const rawCode = String(req.body.roomCode || '').trim().toLowerCase();
    const participantName = String(req.body.participantName || '').trim();
    const identity = String(req.body.identity || '').trim();
    const requestedType = String(req.body.roomType || 'casual')
      .trim()
      .toLowerCase();
    const isHost = Boolean(req.body.isHost);

    if (!ROOM_CODE_REGEX.test(rawCode)) {
      return res.status(400).json({
        error: 'Invalid meeting code format. Expected format: abc-defg-hij.',
      });
    }
    if (!participantName || participantName.length > 60) {
      return res.status(400).json({
        error: 'Display name is required (1-60 characters).',
      });
    }
    if (!identity || identity.length > 80) {
      return res.status(400).json({
        error: 'Participant identity is required.',
      });
    }

    let roomType = VALID_ROOM_TYPES.has(requestedType)
      ? requestedType
      : 'casual';

    // Check if room already exists so joining guests inherit the creator's roomType
    if (roomService) {
      try {
        const rooms = await roomService.listRooms([rawCode]);
        if (rooms.length > 0 && rooms[0].metadata) {
          const parsed = JSON.parse(rooms[0].metadata);
          if (parsed.roomType && VALID_ROOM_TYPES.has(parsed.roomType)) {
            roomType = parsed.roomType;
          }
        } else if (isHost) {
          // Initialize room metadata when host creates the meeting
          await roomService.createRoom({
            name: rawCode,
            emptyTimeout: 10 * 60,
            maxParticipants: 100,
            metadata: JSON.stringify({
              roomType,
              hostIdentity: identity,
              spotlightIdentity: null,
              createdAt: new Date().toISOString(),
            }),
          });
        }
      } catch (roomErr) {
        // Non-fatal: LiveKit auto-creates rooms on first join if createRoom fails
        console.warn('Room metadata sync warning:', roomErr.message);
      }
    }

    const access = resolveInitialAccess(roomType, isHost);

    const participantMetadata = JSON.stringify({
      role: access.role,
      onStage: access.onStage,
      handRaised: false,
      roomType,
    });

    const at = new AccessToken(LIVEKIT_API_KEY, LIVEKIT_API_SECRET, {
      identity,
      name: participantName,
      metadata: participantMetadata,
      ttl: '6h',
    });

    at.addGrant({
      roomJoin: true,
      room: rawCode,
      canPublish: access.canPublish,
      canSubscribe: true,
      canPublishData: true,
      canUpdateOwnMetadata: true,
      roomAdmin: isHost,
    });

    const token = await at.toJwt();

    res.json({
      token,
      url: LIVEKIT_URL,
      roomCode: rawCode,
      roomType,
      role: access.role,
      onStage: access.onStage,
    });
  } catch (err) {
    console.error('Token generation error:', err);
    res.status(500).json({ error: 'Failed to generate access token.' });
  }
});

/**
 * POST /api/host/action
 * Authorization: Bearer <host's LiveKit JWT>
 * Body: { roomCode, action, targetIdentity, trackSid }
 * Actions: 'mute' | 'remove' | 'promote' | 'demote' | 'spotlight'
 */
app.post('/api/host/action', async (req, res) => {
  if (!assertEnvConfigured(res)) return;
  if (!roomService || !tokenVerifier) {
    return res.status(500).json({ error: 'Room service unavailable.' });
  }

  try {
    const authHeader = String(req.headers.authorization || '');
    const bearer = authHeader.startsWith('Bearer ')
      ? authHeader.slice(7).trim()
      : '';
    if (!bearer) {
      return res.status(401).json({ error: 'Missing host authorization token.' });
    }

    const claims = await tokenVerifier.verify(bearer);
    const roomCode = String(req.body.roomCode || '').trim().toLowerCase();
    const action = String(req.body.action || '').trim().toLowerCase();
    const targetIdentity = String(req.body.targetIdentity || '').trim();
    const trackSid = String(req.body.trackSid || '').trim();

    if (!claims.video?.roomAdmin || claims.video?.room !== roomCode) {
      return res.status(403).json({ error: 'Host privileges required for this room.' });
    }

    if (action === 'mute') {
      if (!targetIdentity) {
        return res.status(400).json({ error: 'targetIdentity is required.' });
      }
      if (trackSid) {
        await roomService.mutePublishedTrack(roomCode, targetIdentity, trackSid, true);
      } else {
        const participant = await roomService.getParticipant(roomCode, targetIdentity);
        for (const track of participant.tracks || []) {
          if (track.type === 0 || track.type === 'AUDIO') {
            await roomService.mutePublishedTrack(roomCode, targetIdentity, track.sid, true);
          }
        }
      }
      return res.json({ ok: true, action: 'mute', targetIdentity });
    }

    if (action === 'remove') {
      if (!targetIdentity) {
        return res.status(400).json({ error: 'targetIdentity is required.' });
      }
      await roomService.removeParticipant(roomCode, targetIdentity);
      return res.json({ ok: true, action: 'remove', targetIdentity });
    }

    if (action === 'promote' || action === 'demote') {
      if (!targetIdentity) {
        return res.status(400).json({ error: 'targetIdentity is required.' });
      }
      const onStage = action === 'promote';
      const participant = await roomService.getParticipant(roomCode, targetIdentity);
      let existingMeta = {};
      try {
        existingMeta = participant.metadata ? JSON.parse(participant.metadata) : {};
      } catch (_) {
        existingMeta = {};
      }
      const nextMeta = JSON.stringify({
        ...existingMeta,
        role: onStage ? 'speaker' : 'audience',
        onStage,
        handRaised: false,
      });

      await roomService.updateParticipant(roomCode, targetIdentity, {
        metadata: nextMeta,
        permission: {
          canPublish: onStage,
          canSubscribe: true,
          canPublishData: true,
          canUpdateMetadata: true,
        },
      });
      return res.json({ ok: true, action, targetIdentity, onStage });
    }

    if (action === 'spotlight') {
      const rooms = await roomService.listRooms([roomCode]);
      let meta = {};
      if (rooms.length > 0 && rooms[0].metadata) {
        try {
          meta = JSON.parse(rooms[0].metadata);
        } catch (_) {
          meta = {};
        }
      }
      meta.spotlightIdentity = targetIdentity || null;
      await roomService.updateRoomMetadata(roomCode, JSON.stringify(meta));
      return res.json({
        ok: true,
        action: 'spotlight',
        spotlightIdentity: meta.spotlightIdentity,
      });
    }

    return res.status(400).json({ error: `Unknown host action: ${action}` });
  } catch (err) {
    console.error('Host action error:', err);
    res.status(500).json({ error: err.message || 'Host action failed.' });
  }
});

app.listen(PORT, () => {
  console.log(`Arangam token server listening on port ${PORT}`);
});
