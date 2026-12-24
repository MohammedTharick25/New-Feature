# Northstar Service Operations

A compact operations dashboard for thirty days of service usage. It puts traffic, error rate, estimated spend, and service health in one view. The page defaults to the latest seven days and compares that window with the seven days immediately before it.

## Run

Requires Windows PowerShell 5.1 or PowerShell 7. From this folder:

```powershell
powershell -ExecutionPolicy Bypass -File .\server.ps1
```

Open [http://localhost:5173](http://localhost:5173). Press Ctrl+C in the terminal to stop the server.

## Deploy on Render

The repository includes a Dockerfile. In Render, create a **New → Web Service**, connect this Git repository, select the branch to deploy, and set **Language** to **Docker**. Keep the Dockerfile path as `./Dockerfile`, then create the service. The app reads Render's `PORT` setting and listens on all interfaces. You can use `/api/usage` as the health check path.

Render publishes the service at an `onrender.com` URL and can redeploy it when you push updates to the selected branch.

## Use

- Choose 7, 14, or 30 days, or enter a custom start and end date.
- Compare request volume, weighted error rate, and spend against the immediately preceding window of the same length.
- Filter every dashboard section by service and search the service register by name or region.
- When an earlier equal-length period is outside the source data, the comparison is marked as unavailable.

## Data decisions

- Service identifiers are trimmed and lowercased, so `Payments-API` joins the canonical `payments-api` service.
- Exact duplicate observations are removed using all record fields after service normalization. Rows on the same day with different measurements remain visible.
- Missing `p95_ms` values remain missing and are excluded from latency averages.
- Negative costs are treated as invalid and excluded from spend totals. The source file is left intact.
- Error rate is calculated as total errors divided by total requests, rather than averaging daily percentages.
- The attention callout identifies the service with the highest weighted error rate in the selected window.

## Check data handling

```powershell
powershell -ExecutionPolicy Bypass -File .\tests.ps1
```

## One thing I’d change

I’d add an alert history so an operator can see when a service first crossed its normal error-rate range, rather than only seeing its current position in the selected window.
