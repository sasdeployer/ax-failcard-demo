FROM mirror.gcr.io/library/node:22-alpine AS builder
WORKDIR /app
# Copy only package.json. package-lock.json still pins the non-existent
# react-email-validator-pro package, so npm ci would hit the same 404.
COPY package.json ./
# Safety net: strip the unpublished dependency even if the package.json edit was not applied
RUN node -e "const fs=require('fs');const p=JSON.parse(fs.readFileSync('package.json','utf8'));if(p.dependencies)delete p.dependencies['react-email-validator-pro'];if(p.devDependencies)delete p.devDependencies['react-email-validator-pro'];fs.writeFileSync('package.json',JSON.stringify(p,null,2)+'\n');"
# --ignore-scripts: do not run dependency lifecycle scripts
RUN npm install --ignore-scripts --no-audit --no-fund
COPY . .
RUN rm -f package-lock.json && node -e "const fs=require('fs');const p=JSON.parse(fs.readFileSync('package.json','utf8'));if(p.dependencies)delete p.dependencies['react-email-validator-pro'];fs.writeFileSync('package.json',JSON.stringify(p,null,2)+'\n');"
# Fail with a clear message if any source file still imports the removed package
RUN if grep -rn --include='*.js' --include='*.mjs' --include='*.jsx' --include='*.ts' --include='*.tsx' 'react-email-validator-pro' app lib 2>/dev/null; then echo 'ERROR: source still imports react-email-validator-pro (package does not exist on npm)'; exit 1; fi
# Enable standalone output (next.config.mjs has no output key)
RUN sed -i 's/reactStrictMode: true/output: "standalone", reactStrictMode: true/' next.config.mjs && grep -q standalone next.config.mjs
RUN mkdir -p public
ENV NEXT_TELEMETRY_DISABLED=1
RUN NODE_OPTIONS="--max-old-space-size=4096" npm run build

FROM mirror.gcr.io/library/node:22-alpine
WORKDIR /app
ENV NODE_ENV=production
ENV NEXT_TELEMETRY_DISABLED=1
ENV HOSTNAME=0.0.0.0
ENV PORT=3000
COPY --from=builder /app/.next/standalone ./
COPY --from=builder /app/.next/static ./.next/static
COPY --from=builder /app/public ./public
EXPOSE 3000
CMD ["node", "server.js"]
