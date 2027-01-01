export class ApiError extends Error {
  constructor(status, message, details) {
    super(message);
    this.status = status;
    this.details = details;
  }
}

export function json(status, body, headers = {}) {
  return new Response(JSON.stringify(body), {
    status,
    headers: {
      'content-type': 'application/json; charset=utf-8',
      'cache-control': 'no-store',
      ...headers,
    },
  });
}

export async function readJson(req) {
  const text = await req.text();
  if (text.length > 100_000) throw new ApiError(413, 'The request is too large');
  try {
    return text ? JSON.parse(text) : {};
  } catch {
    throw new ApiError(400, 'The request body must be valid JSON');
  }
}

// Turns a database error into a friendly API error.
// messages maps a Postgres/PostgREST error code to [status, message].
export function dbFail(error, messages = {}) {
  const hit = messages[error.code];
  if (hit) throw new ApiError(hit[0], hit[1]);
  throw error;
}

// Sends each HTTP method to its handler and turns thrown errors into JSON responses.
export function route(handlers) {
  return async (req, context) => {
    try {
      if (req.method === 'OPTIONS') {
        return new Response(null, { status: 204, headers: { allow: Object.keys(handlers).join(', ') } });
      }
      const handle = handlers[req.method];
      if (!handle) throw new ApiError(405, 'Method not allowed');
      return await handle(req, context);
    } catch (err) {
      if (err instanceof ApiError) {
        return json(err.status, { error: err.message, ...(err.details ? { details: err.details } : {}) });
      }
      console.error(err);
      return json(500, { error: 'Something went wrong. Please try again.' });
    }
  };
}
