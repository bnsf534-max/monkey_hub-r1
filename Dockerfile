FROM node:20-alpine

WORKDIR /app

# Copy package manifest if present
COPY package*.json ./

# Install dependencies if package.json exists
RUN if [ -f package.json ]; then npm ci --omit=dev || npm install --omit=dev; fi

# Copy project files
COPY . .

# Default port for Render
ENV PORT=10000
EXPOSE 10000

# Start a lightweight server that serves static files and /api/roblox/* routes
CMD ["node", "-e", "\
const http = require('http'); \
const fs = require('fs'); \
const path = require('path'); \
const url = require('url'); \
const mime = { \
  '.html': 'text/html; charset=utf-8', \
  '.css': 'text/css; charset=utf-8', \
  '.js': 'application/javascript; charset=utf-8', \
  '.json': 'application/json; charset=utf-8', \
  '.svg': 'image/svg+xml', \
  '.png': 'image/png', \
  '.gif': 'image/gif', \
  '.woff2': 'font/woff2', \
  '.otf': 'font/otf' \
}; \
const routes = { \
  '/api/roblox/search': path.join(__dirname, 'api/roblox/search.js'), \
  '/api/roblox/user-lookup': path.join(__dirname, 'api/roblox/user-lookup.js') \
}; \
const server = http.createServer(async (req, res) => { \
  const parsed = url.parse(req.url, true); \
  const pathname = parsed.pathname; \
  if (routes[pathname] && fs.existsSync(routes[pathname])) { \
    try { \
      const mod = require(routes[pathname]); \
      const handler = typeof mod === 'function' ? mod : mod.default; \
      req.query = parsed.query; \
      await handler(req, res); \
    } catch (err) { \
      res.writeHead(500, { 'Content-Type': 'application/json' }); \
      res.end(JSON.stringify({ error: err.message })); \
    } \
    return; \
  } \
  let filePath = path.join(__dirname, pathname === '/' ? 'index.html' : pathname); \
  if (!fs.existsSync(filePath) || fs.statSync(filePath).isDirectory()) { \
    filePath = path.join(__dirname, 'index.html'); \
  } \
  const ext = path.extname(filePath).toLowerCase(); \
  res.writeHead(200, { 'Content-Type': mime[ext] || 'application/octet-stream' }); \
  fs.createReadStream(filePath).pipe(res); \
}); \
server.listen(process.env.PORT || 10000, '0.0.0.0', () => { \
  console.log('Server running on port ' + (process.env.PORT || 10000)); \
});"]
