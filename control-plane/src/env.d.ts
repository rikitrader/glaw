/// <reference types="astro/client" />
/// <reference types="@cloudflare/workers-types" />

// Bindings and vars from wrangler.local.jsonc (and the deployed wrangler config).
// All are optional because route handlers check for presence at runtime.
declare namespace Cloudflare {
  interface Env {
    APP_ENV?: string;
    CONTROL_PLANE_MODE?: string;
    CONTROL_PLANE_API_TOKEN?: string;
    GLAW_AUDIT_SIGNING_SECRET?: string;
    GLAW_AUDIT_SIGNING_KEY_ID?: string;
    GLAW_DB?: D1Database;
    GLAW_OBJECTS?: R2Bucket;
    GLAW_JOBS?: Queue;
    SESSION?: KVNamespace;
  }
}
