param(
    [switch]$WebsiteOnly = $false,
    [string]$BucketName = "counter-app-website"
)

if ($WebsiteOnly) {
    Write-Host "Updating website..." -ForegroundColor Green
    if (Test-Path "static-website") {
        docker cp "static-website/." localstack-main:/tmp/website/
        docker exec localstack-main awslocal s3 sync /tmp/website s3://$BucketName/
        Write-Host "Website updated: http://localhost:4566/$BucketName/index.html"
    } else {
        Write-Host "Error: static-website folder not found" -ForegroundColor Red
        exit 1
    }
    exit 0
}

Write-Host "Installing dependencies..." -ForegroundColor Green
if (-not (Test-Path "node_modules")) {
    npm install
}

Write-Host "Starting LocalStack deployment..." -ForegroundColor Green

docker-compose down --remove-orphans 2>$null
docker-compose up -d localstack

Start-Sleep -Seconds 15

$healthy = $false
for ($i = 1; $i -le 15; $i++) {
    try {
        $health = Invoke-WebRequest -Uri "http://localhost:4566/_localstack/health" -TimeoutSec 5 -ErrorAction SilentlyContinue
        if ($health -and $health.StatusCode -eq 200) {
            $healthy = $true
            break
        }
    } catch { }
    
    if ($i -lt 15) {
        Start-Sleep -Seconds 2
    }
}

if (-not $healthy) {
    Write-Host "Error: LocalStack failed to start" -ForegroundColor Red
    exit 1
}

$env:AWS_ACCESS_KEY_ID = "test"
$env:AWS_SECRET_ACCESS_KEY = "test" 
$env:AWS_DEFAULT_REGION = "us-east-1"

docker exec localstack-main awslocal s3 mb s3://sam-deployment-bucket 2>$null

$currentPath = (Get-Location).Path
$templatePath = Join-Path $currentPath "aws\sam\template.yml"
$outputTemplate = Join-Path $currentPath "aws\sam\packaged-template.yml"

docker exec localstack-main awslocal cloudformation package --template-file /workspace/aws/sam/template.yml --s3-bucket sam-deployment-bucket --output-template-file /workspace/aws/sam/packaged-template.yml 2>$null

docker exec localstack-main awslocal cloudformation deploy --template-file /workspace/aws/sam/packaged-template.yml --stack-name counter-app-stack --capabilities CAPABILITY_IAM 2>$null

Start-Sleep -Seconds 5

$outputs = docker exec localstack-main awslocal cloudformation describe-stacks --stack-name counter-app-stack --query 'Stacks[0].Outputs' --output json 2>$null | ConvertFrom-Json

if ($outputs) {
    Write-Host "Stack deployed successfully"
    
    $apiId = ($outputs | Where-Object { $_.OutputKey -eq "RestApiId" }).OutputValue
    if ($apiId) {
        $apiConfig = @{
            apiId = $apiId
            baseUrl = "http://localhost:4566/restapis/{apiId}/Prod/_user_request_"
            endpoints = @{
                counter = "/counter"
                increment = "/increment-counter"
                reset = "/reset-counter"
            }
        }
        
        $configJson = $apiConfig | ConvertTo-Json -Depth 3
        $configJson = $configJson -replace "`r`n", "`n"
        [System.IO.File]::WriteAllText("static-website/api-config.json", $configJson, [System.Text.Encoding]::UTF8)
        
        Write-Host "URLs:"
        Write-Host "  Counter: http://localhost:4566/restapis/$apiId/Prod/_user_request_/counter"
        Write-Host "  Increment: http://localhost:4566/restapis/$apiId/Prod/_user_request_/increment-counter"
        Write-Host "  Reset: http://localhost:4566/restapis/$apiId/Prod/_user_request_/reset-counter"
    } else {
        Write-Host "Warning: Could not extract API ID"
    }
} else {
    Write-Host "Error: Failed to get stack outputs" -ForegroundColor Red
}

Write-Host ""
Write-Host "Deploying website..."

docker exec localstack-main awslocal s3 mb s3://$BucketName 2>$null
docker exec localstack-main awslocal s3 website s3://$BucketName --index-document index.html 2>$null

if (Test-Path "static-website") {
    docker exec localstack-main mkdir -p /tmp/website 2>$null
    docker cp "static-website/." localstack-main:/tmp/website/
    docker exec localstack-main awslocal s3 sync /tmp/website s3://$BucketName/ --delete 2>$null
    
    Write-Host "Website deployed: http://localhost:4566/$BucketName/index.html"
} else {
    Write-Host "Warning: static-website folder not found"
}

Write-Host ""
Write-Host "Setup complete"
