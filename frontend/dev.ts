import index from "./index.html";

const api = process.env.API_URL ?? "http://localhost:8080";
const port = Number(process.env.PORT ?? 3000);

Bun.serve({
  port,
  development: true,
  routes: {
    "/": index,
    "/api/*": (request) => {
      const url = new URL(request.url);
      return fetch(api + url.pathname + url.search, {
        method: request.method,
        headers: request.headers,
      });
    },
  },
});

console.log(`YourSpotify UI en http://localhost:${port} (API: ${api})`);
