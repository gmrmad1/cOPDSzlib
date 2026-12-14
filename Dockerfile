# Debian slim (glibc), not Alpine: better-sqlite3 publishes prebuilt binaries for
# glibc only, so no python3/make/g++ and no native compile in the common case.
FROM node:22-bookworm-slim

WORKDIR /app

ENV NODE_ENV=production \
    npm_config_audit=false \
    npm_config_fund=false

COPY package*.json ./
RUN npm ci --omit=dev

# Safety net: if a prebuilt binary was unavailable for this platform, build it once
# here instead of failing at runtime. Skipped entirely when the prebuild worked.
RUN node -e "require('better-sqlite3')" \
 || (apt-get update \
     && apt-get install -y --no-install-recommends python3 make g++ \
     && npm rebuild better-sqlite3 \
     && apt-get purge -y python3 make g++ \
     && apt-get autoremove -y \
     && rm -rf /var/lib/apt/lists/*)

COPY . .

EXPOSE 3000

HEALTHCHECK --interval=30s --timeout=5s --start-period=20s --retries=3 \
  CMD node -e "fetch('http://127.0.0.1:'+(process.env.PORT||3000)+'/health').then((r) => { if (!r.ok) process.exit(1); }).catch(() => process.exit(1))"

CMD ["node", "server.js"]
