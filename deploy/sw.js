// Cross-origin isolation for WebChuGL (from Chodash's sw.js)
// The page registers this as sw.js?coep=credentialless (Chrome) or sw.js?coep=require-corp
// (Safari and others, which do not support credentialless)
const COEP = new URL(self.location).searchParams.get("coep") || "credentialless";

self.addEventListener("install", () => self.skipWaiting());

self.addEventListener("activate", (event) =>
  event.waitUntil(self.clients.claim()),
);

self.addEventListener("fetch", (event) => {
  const request = event.request;
  if (request.cache === "only-if-cached" && request.mode !== "same-origin") {
    return;
  }
  // Page loads always ask the server, so a new upload is never hidden behind a cached copy
  const fresh = request.mode === "navigate" ? fetch(request.url, { cache: "no-cache", credentials: "include" }) : fetch(request);
  event.respondWith(
    fresh.then((response) => {
      if (response.status === 0) return response;
      if (response.redirected && request.mode === "navigate") return Response.redirect(response.url, 302);
      const headers = new Headers(response.headers);
      headers.set("Cross-Origin-Opener-Policy", "same-origin");
      headers.set("Cross-Origin-Embedder-Policy", COEP);
      headers.set("Cross-Origin-Resource-Policy", "cross-origin");
      const { body, status, statusText } = response;
      return new Response(body, { status, statusText, headers });
    }),
  );
});
