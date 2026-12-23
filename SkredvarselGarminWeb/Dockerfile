# Three stages that BuildKit runs side by side:
#   frontend: checks and builds the React app
#   backend:  restores, tests and publishes the ASP.NET app (SkipFrontend: the front end comes from the stage above)
#   final:    the ASP.NET runtime, the published app and the built front end in wwwroot
# Install/restore steps only rerun when their package files change.

FROM node:lts-slim AS frontend
# Node 25+ no longer bundles corepack.
RUN npm install -g corepack && corepack enable
WORKDIR /app/SkredvarselGarminWeb/Frontend
COPY SkredvarselGarminWeb/Frontend/package.json SkredvarselGarminWeb/Frontend/pnpm-lock.yaml SkredvarselGarminWeb/Frontend/pnpm-workspace.yaml ./
RUN corepack prepare --activate && pnpm install --frozen-lockfile
COPY SkredvarselGarminWeb/Frontend/ ./
RUN pnpm run check && pnpm run build

FROM mcr.microsoft.com/dotnet/sdk:11.0.101 AS backend
WORKDIR /app
COPY SkredvarselGarminWeb.sln ./
COPY SkredvarselGarminWeb/SkredvarselGarminWeb.csproj SkredvarselGarminWeb/
COPY SkredvarselGarminWeb.Tests/SkredvarselGarminWeb.Tests.csproj SkredvarselGarminWeb.Tests/
RUN dotnet restore
COPY . .
RUN dotnet test --no-restore -p:SkipFrontend=true
RUN dotnet publish SkredvarselGarminWeb -c Release -o publish --no-restore -p:SkipFrontend=true

# The app needs only the ASP.NET runtime, a fraction of the SDK's size.
FROM mcr.microsoft.com/dotnet/aspnet:11.0.1
EXPOSE 8080
WORKDIR /app
COPY --from=backend /app/publish ./
COPY --from=frontend /app/SkredvarselGarminWeb/Frontend/build/client ./wwwroot
ENTRYPOINT ["dotnet", "SkredvarselGarminWeb.dll", "--urls", "http://*:8080"]
