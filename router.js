// Typebot is two servers, the builder (editor) and the viewer (published bots),
// and an app gets one port. This listens on it and picks the server:
//
// - Bots on their own domain (NEXT_PUBLIC_VIEWER_URL differs from NEXTAUTH_URL):
//   the builder's domain goes to the builder and every other one to the viewer.
// - Everything on one domain: the viewer's API goes to the viewer, and a page or
//   file the builder doesn't have (a 404) is asked to the viewer.
const http = require("node:http");

const BUILDER = 3001;
const VIEWER = 3002;

const hostnameOf = (url) => new URL(url).hostname;
const builderHost = hostnameOf(process.env.NEXTAUTH_URL);
const isShared = process.env.NEXT_PUBLIC_VIEWER_URL.split(",").some(
  (url) => hostnameOf(url) === builderHost,
);

// The viewer's API that isn't a GET (packages/bot-engine/src/api/router.ts, the
// webhook, WhatsApp and file upload routers).
const viewerApi = [
  /^\/api\/v[12]\/sendMessage$/,
  /^\/api\/v[12]\/sessions\//,
  /^\/api\/v1\/typebots\/[^/]+\/startChat$/,
  /^\/api\/v1\/typebots\/[^/]+\/blocks\/[^/]+\/(results\/[^/]+\/executeWebhook|(web|whatsapp\/[^/]+)\/executeTestWebhook)$/,
  /^\/api\/v1\/workspaces\/[^/]+\/whatsapp\/[^/]+\/webhook$/,
  /^\/api\/v3\/generate-upload-url$/,
  /^\/api\/typebots\//,
];

const pickServer = (req) => {
  if (!isShared) {
    const host = (req.headers.host ?? "").split(":")[0].toLowerCase();
    return host === builderHost ? BUILDER : VIEWER;
  }
  const path = req.url.split("?")[0];
  return viewerApi.some((route) => route.test(path)) ? VIEWER : BUILDER;
};

const forward = (req, res, port) => {
  const upstream = http.request(
    { host: "127.0.0.1", port, method: req.method, path: req.url, headers: req.headers },
    (answer) => {
      const hasNoBody = req.method === "GET" || req.method === "HEAD";
      if (isShared && port === BUILDER && answer.statusCode === 404 && hasNoBody) {
        answer.resume();
        forward(req, res, VIEWER);
        return;
      }
      res.writeHead(answer.statusCode, answer.rawHeaders);
      answer.pipe(res);
      answer.on("error", () => res.destroy());
    },
  );
  upstream.on("error", () => {
    if (res.headersSent) return res.destroy();
    res.writeHead(503, { "content-type": "text/plain", "retry-after": "5" });
    res.end("Typebot is starting. Try again in a few seconds.\n");
  });
  res.on("close", () => upstream.destroy());
  req.pipe(upstream);
};

const server = http.createServer((req, res) => forward(req, res, pickServer(req)));
server.requestTimeout = 0; // large uploads on slow connections
server.listen(80, "0.0.0.0");
