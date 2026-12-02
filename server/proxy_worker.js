/**
 * Bloomi Serverless Proxy Worker
 *
 * Endpoints:
 * 1. POST /api/scan-food     - AI meal photo scanning via Gemini Vision
 * 2. POST /api/redeem-promo  - Validate & redeem promotional codes for Bloomi Premium
 *
 * Environment Variables / Secrets (Cloudflare Worker):
 * - GEMINI_API_KEY: Gemini API key for /api/scan-food
 * - PROMO_CODES_JSON: JSON map of active promo codes, e.g.
 *     {
 *       "BLOOMI100": { "plan": "lifetime", "active": true },
 *       "FRIEND30":  { "plan": "days", "days": 30, "active": true, "expiresAt": "2027-12-31T23:59:59Z", "maxUses": 100 }
 *     }
 * - Optional KV binding PROMO_KV: tracks redemption counts & per-user redemptions
 */

const CORS_HEADERS = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Methods': 'POST, OPTIONS',
  'Access-Control-Allow-Headers': 'Content-Type, Authorization',
};

function jsonResponse(body, status = 200) {
  return new Response(JSON.stringify(body), {
    status,
    headers: {
      'Content-Type': 'application/json',
      ...CORS_HEADERS,
    },
  });
}

async function handleRedeemPromo(request, env) {
  let payload;
  try {
    payload = await request.json();
  } catch {
    return jsonResponse({ valid: false, error: 'Invalid JSON request body' }, 400);
  }

  const rawCode = typeof payload?.code === 'string' ? payload.code : '';
  const code = rawCode.trim().toUpperCase();
  if (!code) {
    return jsonResponse({ valid: false, error: 'Promo code is required' }, 400);
  }

  // Optional Google ID token verification if Authorization header is provided
  let verifiedUserId = typeof payload?.userId === 'string' ? payload.userId : 'anonymous';
  const authHeader = request.headers.get('Authorization');
  if (authHeader && authHeader.startsWith('Bearer ')) {
    const idToken = authHeader.substring(7);
    const googleRes = await fetch(
      `https://oauth2.googleapis.com/tokeninfo?id_token=${encodeURIComponent(idToken)}`
    );
    if (googleRes.ok) {
      const tokenPayload = await googleRes.json();
      if (tokenPayload?.sub) {
        verifiedUserId = tokenPayload.sub;
      }
    }
  }

  let promoMap = {};
  const rawJson = env.PROMO_CODES_JSON || '';
  if (rawJson) {
    try {
      promoMap = JSON.parse(rawJson);
    } catch {
      return jsonResponse({ valid: false, error: 'Promo configuration error' }, 500);
    }
  }

  const entry = promoMap[code];
  if (!entry || entry.active === false) {
    return jsonResponse({ valid: false, error: 'Invalid or inactive promo code' }, 404);
  }

  if (entry.expiresAt) {
    const expiryMs = Date.parse(entry.expiresAt);
    if (!Number.isNaN(expiryMs) && Date.now() > expiryMs) {
      return jsonResponse({ valid: false, error: 'This promo code has expired' }, 410);
    }
  }

  // Optional Cloudflare KV enforcement for maxUses & one-redemption-per-user
  if (env.PROMO_KV) {
    const userKey = `redeemed:${code}:${verifiedUserId}`;
    const alreadyRedeemed = await env.PROMO_KV.get(userKey);
    if (alreadyRedeemed) {
      // Allow re-applying on reinstall for the same verified account
      return jsonResponse({
        valid: true,
        code,
        plan: entry.plan || 'lifetime',
        days: entry.days ?? null,
        message: 'Promo code restored for your account!',
      });
    }

    const countKey = `uses:${code}`;
    const currentUses = Number.parseInt((await env.PROMO_KV.get(countKey)) || '0', 10);
    if (typeof entry.maxUses === 'number' && currentUses >= entry.maxUses) {
      return jsonResponse({ valid: false, error: 'This promo code has reached its usage limit' }, 410);
    }

    await env.PROMO_KV.put(countKey, String(currentUses + 1));
    await env.PROMO_KV.put(userKey, new Date().toISOString());
  }

  const plan = entry.plan === 'days' ? 'days' : 'lifetime';
  const days = plan === 'days' ? Number(entry.days || 30) : null;

  return jsonResponse({
    valid: true,
    code,
    plan,
    days,
    message:
      plan === 'lifetime'
        ? 'Promo code applied! Bloomi Premium unlocked.'
        : `Promo code applied! ${days} days of Bloomi Premium unlocked.`,
  });
}

async function handleScanFood(request, env) {
  // 1. Verify Google Authorization Bearer Token
  const authHeader = request.headers.get('Authorization');
  if (!authHeader || !authHeader.startsWith('Bearer ')) {
    return jsonResponse({ error: 'Missing or invalid Authorization header' }, 401);
  }

  const idToken = authHeader.substring(7);
  // Verify token with Google's public tokeninfo endpoint
  const googleVerifyUrl = `https://oauth2.googleapis.com/tokeninfo?id_token=${encodeURIComponent(idToken)}`;
  const googleRes = await fetch(googleVerifyUrl);
  if (!googleRes.ok) {
    return jsonResponse({ error: 'Invalid Google identity token' }, 403);
  }
  await googleRes.json();

  // 2. Parse request body (JSON containing base64 image or multipart)
  const { imageBase64, mimeType = 'image/jpeg' } = await request.json();
  if (!imageBase64) {
    return jsonResponse({ error: 'Missing imageBase64 data' }, 400);
  }

  // 3. Query Gemini Vision API with structured JSON output
  const geminiApiKey = env.GEMINI_API_KEY || (typeof process !== 'undefined' ? process.env.GEMINI_API_KEY : undefined);
  if (!geminiApiKey) {
    return jsonResponse({ error: 'Server configuration error: GEMINI_API_KEY missing' }, 500);
  }

  const geminiEndpoint = `https://generativelanguage.googleapis.com/v1beta/models/gemini-1.5-flash:generateContent?key=${geminiApiKey}`;

  const systemInstruction =
    "You are an expert nutritional vision analyzer for Bloomi. Given an image of a meal, identify all food items present with estimated portion sizes in grams. Output ONLY valid JSON matching this schema:\n" +
    "{\n" +
    '  "items": [\n' +
    '    {\n' +
    '      "name": "string (common food name, e.g. Paneer Tikka, Brown Rice, Dal)",\n' +
    '      "estimatedGrams": number (portion in grams),\n' +
    '      "unit": "string (e.g. g, piece, bowl)",\n' +
    '      "confidence": number (between 0.0 and 1.0),\n' +
    '      "matchedCategory": "string (Curry, Grains, Protein, Beverage, Snack, Fruit, Salad)"\n' +
    '    }\n' +
    '  ]\n' +
    '}';

  const geminiPayload = {
    contents: [
      {
        parts: [
          { text: systemInstruction },
          {
            inline_data: {
              mime_type: mimeType,
              data: imageBase64,
            },
          },
        ],
      },
    ],
    generationConfig: {
      response_mime_type: "application/json",
      temperature: 0.2,
    },
  };

  const geminiRes = await fetch(geminiEndpoint, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify(geminiPayload),
  });

  if (!geminiRes.ok) {
    const errorText = await geminiRes.text();
    return jsonResponse({ error: 'Gemini Vision processing failed', details: errorText }, 502);
  }

  const geminiData = await geminiRes.json();
  const rawText = geminiData.candidates?.[0]?.content?.parts?.[0]?.text;
  const parsed = JSON.parse(rawText || '{"items":[]}');

  return jsonResponse(parsed, 200);
}

export default {
  async fetch(request, env) {
    if (request.method === 'OPTIONS') {
      return new Response(null, { headers: CORS_HEADERS });
    }

    const url = new URL(request.url);
    try {
      if (url.pathname === '/api/scan-food' && request.method === 'POST') {
        return await handleScanFood(request, env);
      }
      if (url.pathname === '/api/redeem-promo' && request.method === 'POST') {
        return await handleRedeemPromo(request, env);
      }
      return jsonResponse({ error: 'Endpoint not found' }, 404);
    } catch (err) {
      return jsonResponse({ error: err.message || 'Internal server error' }, 500);
    }
  },
};
