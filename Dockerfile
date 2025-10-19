# --- Build stage ---
FROM mcr.microsoft.com/dotnet/sdk:9.0 AS build
ARG BUILD_CONFIGURATION=Release
WORKDIR /src

# Copy csproj & restore (cache-friendly)
COPY *.csproj ./
RUN dotnet restore

# Copy everything else and publish
COPY . .
RUN dotnet publish -c $BUILD_CONFIGURATION -o /app/out /p:UseAppHost=false

# --- Runtime stage ---
FROM mcr.microsoft.com/dotnet/aspnet:9.0 AS final
WORKDIR /app
COPY --from=build /app/out ./

# default port (compose maps it)
ENV ASPNETCORE_URLS=http://+:8888
EXPOSE 8888

ENTRYPOINT ["dotnet", "WolverineProject.dll"]