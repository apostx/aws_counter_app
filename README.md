# AWS Counter App

Minimalist serverless counter application using AWS Lambda, DynamoDB, and S3 with LocalStack for local development.

## Features

- **Get Counter**: Retrieve current counter value
- **Increment Counter**: Increase counter by 1
- **Reset Counter**: Set counter back to 0
- **Static Website**: Simple UI hosted on S3

## Quick Start

```powershell
.\setup.ps1     # Deploy everything
.\reload.ps1    # Redeploy after changes
.\cleanup.ps1   # Clean up resources
```

## Architecture

- **Runtime**: Node.js 22.x
- **Functions**: AWS Lambda (3 functions)
- **Database**: DynamoDB (LocalStack)
- **API**: API Gateway REST API
- **Frontend**: Static website on S3
- **Local Dev**: LocalStack + Docker Compose

### Architecture Flow

```mermaid
flowchart LR
  browser["Browser"]
  apilocal["API Gateway"]
  lambda["Lambda"]
  ddblocal["DynamoDB"]
  s3["S3"]
  
  browser -->|"GET /counter"| apilocal
  browser -->|"POST /increment-counter"| apilocal
  browser -->|"POST /reset-counter"| apilocal
  apilocal -->|"get-counter"| lambda
  apilocal -->|"increment-counter"| lambda
  apilocal -->|"reset-counter"| lambda
  lambda -->|"CounterTable"| ddblocal
  browser -->|"/GET index.html"| s3
```

## Database Persistence

To keep DynamoDB data between restarts:

### Enable Persistence
1. Uncomment this line in `docker-compose.yml`:
```yaml
# - "./localstack-data:/var/lib/localstack"    # Add if persistence of state is needed
```

2. Comment out the CounterTable resource in `aws/sam/template.yml`:
```yaml
# Comment it out if already exists and persistence of state is needed
# CounterTable:
#   Type: AWS::DynamoDB::Table
#   Properties:
#     TableName: CounterTable
#     ...
```

### Keep Data During Cleanup
Answer "y" when prompted during cleanup, or comment out these lines in `cleanup.ps1`:
```powershell
if (Test-Path "localstack-data") {
    Remove-Item "localstack-data" -Recurse -Force
    Write-Host "Removed all LocalStack data"
}
```

## Endpoints

After deployment, access:
- **Website**: http://localhost:4566/counter-app-website/index.html
- **API Base**: http://localhost:4566/restapis/{api-id}/Prod/_user_request_/
  - GET `/counter` - Get current value
  - POST `/increment-counter` - Increment by 1
  - POST `/reset-counter` - Reset to 0

## File Structure

```
aws/
├── lambda/
│   ├── get-counter/         # GET /counter
│   ├── increment-counter/   # POST /increment-counter
│   └── reset-counter/       # POST /reset-counter
└── sam/
    └── template.yml         # SAM template
static-website/
├── index.html              # Frontend UI
└── api-config.json         # Generated API config
```
