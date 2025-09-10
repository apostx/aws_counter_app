Write-Host "Cleaning up..." -ForegroundColor Yellow

docker-compose down --remove-orphans --volumes 2>$null

$preserveDB = Read-Host "Preserve DynamoDB data? (y/n)"
if ($preserveDB -eq "y" -or $preserveDB -eq "Y") {
    if (Test-Path "localstack-data/cache") { Remove-Item "localstack-data/cache" -Recurse -Force }
    if (Test-Path "localstack-data/logs") { Remove-Item "localstack-data/logs" -Recurse -Force }
    if (Test-Path "localstack-data/tmp") { Remove-Item "localstack-data/tmp" -Recurse -Force }
    if (Test-Path "localstack-data/lib") { Remove-Item "localstack-data/lib" -Recurse -Force }
    Write-Host "Preserved DynamoDB data"
} else {
    if (Test-Path "localstack-data") {
        Remove-Item "localstack-data" -Recurse -Force
        Write-Host "Removed all LocalStack data"
    }
}

$removeImages = Read-Host "Remove LocalStack Docker images? (y/n)"
if ($removeImages -eq "y" -or $removeImages -eq "Y") {
    docker images localstack/localstack -q | ForEach-Object { docker rmi $_ --force 2>$null }
    Write-Host "Docker images removed"
}

$cleanDocker = Read-Host "Clean unused Docker resources? (y/n)"
if ($cleanDocker -eq "y" -or $cleanDocker -eq "Y") {
    docker system prune -f 2>$null
    Write-Host "Docker cleaned"
}

$cleanNpm = Read-Host "Clean npm dependencies? (y/n)"
if ($cleanNpm -eq "y" -or $cleanNpm -eq "Y") {
    if (Test-Path "node_modules") {
        Remove-Item "node_modules" -Recurse -Force
        Write-Host "Removed root node_modules"
    }
    if (Test-Path "package-lock.json") {
        Remove-Item "package-lock.json" -Force
        Write-Host "Removed root package-lock.json"
    }
    Get-ChildItem "aws/lambda/*/node_modules" -ErrorAction SilentlyContinue | Remove-Item -Recurse -Force
    Get-ChildItem "aws/lambda/*/package-lock.json" -ErrorAction SilentlyContinue | Remove-Item -Force
    Write-Host "Cleaned npm dependencies"
}

if (Test-Path "aws/sam/packaged-template.yml") {
    Remove-Item "aws/sam/packaged-template.yml" -Force
}

if (Test-Path "static-website/api-config.json") {
    Remove-Item "static-website/api-config.json" -Force
}

Write-Host "Cleanup complete"
