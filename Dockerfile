# Stage 1: Dependencies
FROM node:22-alpine AS deps

WORKDIR /app

RUN corepack enable

COPY app/package.json app/pnpm-lock.yaml ./
COPY app/pnpm-workspace.yaml ./

RUN pnpm install --frozen-lockfile


# Stage 2: Build application
FROM node:22-alpine AS builder

WORKDIR /app

RUN corepack enable

COPY --from=deps /app/node_modules ./node_modules
COPY app/ ./

RUN mkdir -p public

ENV NEXT_TELEMETRY_DISABLED=1

RUN pnpm build


# Stage 3: Database migration
FROM deps AS migrate

WORKDIR /app

COPY app/lib ./lib

CMD ["pnpm", "db:migrate"]


# Stage 4: Production runner
FROM node:22-alpine AS runner

WORKDIR /app

ENV NODE_ENV=production
ENV NEXT_TELEMETRY_DISABLED=1
ENV PORT=3000
ENV HOSTNAME=0.0.0.0

RUN addgroup -S nextjs && adduser -S nextjs -G nextjs

COPY --from=builder --chown=nextjs:nextjs /app/public ./public
COPY --from=builder --chown=nextjs:nextjs /app/.next/standalone ./
COPY --from=builder --chown=nextjs:nextjs /app/.next/static ./.next/static

USER nextjs

EXPOSE 3000

CMD ["node", "server.js"]
