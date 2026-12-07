// Small wrapper around fetch() for the Users API.
// It turns failed requests into messages that help with debugging the
// containers, instead of failing silently or only in the browser console.

// Set at BUILD time (see .env for `pnpm dev` and ARG VITE_API_URL in the Dockerfile)
const API_URL = import.meta.env.VITE_API_URL

export class ApiError extends Error {
  status?: number

  constructor(message: string, status?: number) {
    super(message)
    this.name = 'ApiError'
    this.status = status
  }
}

export async function apiFetch<T>(path: string, init?: RequestInit): Promise<T> {
  let response: Response
  try {
    response = await fetch(`${API_URL}${path}`, {
      ...init,
      headers: { 'Content-Type': 'application/json', ...init?.headers },
    })
  } catch {
    // fetch() only throws when no HTTP response arrived at all
    throw new ApiError(
      `Backend not reachable at "${API_URL}". Is it running and is the port published? ` +
        '(When the frontend runs on another origin, the backend must also allow it via CORS.)',
    )
  }

  // 502/503/504 come from nginx: the frontend container is fine, but it cannot reach the backend
  if ([502, 503, 504].includes(response.status)) {
    throw new ApiError(
      `Backend not reachable through the proxy (HTTP ${response.status}). ` +
        'Is the backend container running and on the same Docker network as the frontend?',
      response.status,
    )
  }

  if (!response.ok) {
    const body = await response.json().catch(() => null)
    const detail = typeof body?.detail === 'string' ? body.detail : 'Request failed'
    throw new ApiError(`${detail} (HTTP ${response.status})`, response.status)
  }

  return (await response.json()) as T
}

export function errorText(error: unknown): string {
  return error instanceof Error ? error.message : String(error)
}
