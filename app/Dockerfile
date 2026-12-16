FROM node:18-alpine

WORKDIR /usr/src/app

COPY package*.json ./
RUN npm ci --omit=dev && npm install --no-save aws-sdk

COPY . .

ENV APP_PORT=80
EXPOSE 80

CMD ["node", "index.js"]
