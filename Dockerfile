# Keep both stages on Node 24: the locked JWT dependencies require SlowBuffer.
FROM node:24-trixie AS builder

# Install Yarn Classic explicitly, replacing any version bundled with Node.
RUN npm install --global --force yarn@1.22.22

# Create app directory
WORKDIR /usr/src/app

# Install app dependencies
COPY package.json yarn.lock ./

RUN yarn install --frozen-lockfile

COPY . .

RUN yarn build

FROM node:24-trixie-slim

# This stage has its own filesystem and also needs Yarn Classic.
RUN npm install --global --force yarn@1.22.22

# This stage has its own filesystem and also needs Yarn Classic.
RUN npm install --global --force yarn@1.22.22

# Install pdflatex for LaTeX PDF compilation
RUN apt-get update && apt-get install -y --no-install-recommends \
    texlive-latex-base \
    texlive-latex-extra \
    texlive-fonts-recommended \
    && rm -rf /var/lib/apt/lists/*

ENV NODE_ENV=production
USER node

# Create app directory
WORKDIR /usr/src/app

# Install app dependencies
COPY package.json yarn.lock ./
COPY src/html src/html
COPY migrations ./migrations
COPY config ./config

RUN yarn install --production --frozen-lockfile

# Catch runtime dependency incompatibilities before publishing the image.
RUN node -e "require('jsonwebtoken'); require('passport-jwt')"

COPY --from=builder /usr/src/app/dist ./dist

CMD [ "node", "dist/main.js" ]
