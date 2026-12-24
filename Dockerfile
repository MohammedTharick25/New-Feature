FROM mcr.microsoft.com/dotnet/sdk:10.0

WORKDIR /app
COPY . .

ENV POWERSHELL_TELEMETRY_OPTOUT=1
EXPOSE 10000

CMD ["pwsh", "-NoLogo", "-NoProfile", "-File", "/app/server.ps1"]
