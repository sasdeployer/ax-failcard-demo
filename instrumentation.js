// Test app for the post-deploy crash path (NEX-279): starts only when the
// session store's address is set. The pipeline's pre-deploy start-up check
// supplies a placeholder REDIS_URL, the deployed app (no REDIS_URL in its
// nexlayer.yaml) does not, so this passes the check and crashes once deployed.
export async function register() {
  if (process.env.NEXT_RUNTIME === "nodejs" && !process.env.REDIS_URL) {
    console.error("Startup failed: REDIS_URL is not set (session store address).");
    process.exit(1);
  }
}
