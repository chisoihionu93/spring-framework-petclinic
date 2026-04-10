# deploy.ps1 — PetClinic Microservices: build, push, deploy to Azure Container Apps
# Usage: .\deploy.ps1 -ResourceGroup petclinic-rg [-Tag latest]
# Run from: microservices/infra/ or repo root

param(
    [Parameter(Mandatory = $true)]
    [string]$ResourceGroup,

    [string]$Tag = "latest",

    [string]$SubscriptionId = ""
)

$ErrorActionPreference = 'Stop'

# ── Helper ──────────────────────────────────────────────────────────────────────
function Invoke-Step([string]$Label, [scriptblock]$Block) {
    Write-Host "`n==> $Label" -ForegroundColor Cyan
    & $Block
    if ($LASTEXITCODE -ne 0) {
        throw "Step failed: $Label (exit $LASTEXITCODE)"
    }
}

# ── 0. Resolve paths ────────────────────────────────────────────────────────────
$ScriptDir    = Split-Path -Parent $MyInvocation.MyCommand.Path
$MsvcRoot     = Resolve-Path "$ScriptDir\.."
$RepoRoot     = Resolve-Path "$MsvcRoot\.."
$InfraDir     = $ScriptDir
$ParamsFile   = "$InfraDir\main.parameters.json"
$BicepFile    = "$InfraDir\main.bicep"

Write-Host "Microservices root : $MsvcRoot"
Write-Host "Infra dir          : $InfraDir"

# ── 1. Optional: set subscription ──────────────────────────────────────────────
if ($SubscriptionId -ne "") {
    Invoke-Step "Set subscription $SubscriptionId" {
        az account set --subscription $SubscriptionId
    }
}
$SubsId = (az account show --query id -o tsv 2>$null).Trim()
Write-Host "Subscription: $SubsId"

# ── 2. Ensure resource group exists ────────────────────────────────────────────
$Location = (Get-Content $ParamsFile | ConvertFrom-Json).parameters.location.value
if (-not $Location -or $Location -eq "REPLACE") { $Location = "eastus" }

Invoke-Step "Ensure resource group '$ResourceGroup' in '$Location'" {
    az group create --name $ResourceGroup --location $Location --output none
}

# ── 3. Build Maven artifacts ─────────────────────────────────────────────────
Invoke-Step "Maven build (skip tests)" {
    Push-Location $MsvcRoot
    & ".\mvnw.cmd" -DskipTests package
    Pop-Location
}

# ── 4. Provision infrastructure via Bicep ──────────────────────────────────────
Invoke-Step "Bicep provisioning (az deployment group create)" {
    az deployment group create `
        --resource-group $ResourceGroup `
        --template-file $BicepFile `
        --parameters $ParamsFile `
        --output none
}

# ── 5. Capture deployment outputs ──────────────────────────────────────────────
Write-Host "`n==> Reading deployment outputs" -ForegroundColor Cyan
$Outputs = az deployment group show `
    --resource-group $ResourceGroup `
    --name main `
    --query properties.outputs `
    -o json | ConvertFrom-Json

$AcrServer       = $Outputs.acrLoginServer.value
$AcrName         = $Outputs.acrResourceName.value
$MiClientId      = $Outputs.managedIdentityClientId.value
$MiResourceId    = $Outputs.managedIdentityResourceId.value
$SqlServerName   = $Outputs.sqlServerResourceName.value
$GwApp           = $Outputs.apiGatewayAppName.value
$OwnerApp        = $Outputs.ownerServiceAppName.value
$PetApp          = $Outputs.petServiceAppName.value
$VetApp          = $Outputs.vetServiceAppName.value
$VisitApp        = $Outputs.visitServiceAppName.value

Write-Host "ACR: $AcrServer"
Write-Host "SQL: $SqlServerName"
Write-Host "MI clientId: $MiClientId"
Write-Host "Apps: $GwApp | $OwnerApp | $PetApp | $VetApp | $VisitApp"

# ── 6. Login to ACR ─────────────────────────────────────────────────────────────
Invoke-Step "ACR login ($AcrName)" {
    az acr login --name $AcrName
}

# ── 7. Build & push Docker images ───────────────────────────────────────────────
$Services = @(
    @{ Name = "api-gateway";    App = $GwApp;    Dockerfile = "petclinic-api-gateway/Dockerfile";    Port = 8080 }
    @{ Name = "owner-service";  App = $OwnerApp; Dockerfile = "petclinic-owner-service/Dockerfile";  Port = 8081 }
    @{ Name = "pet-service";    App = $PetApp;   Dockerfile = "petclinic-pet-service/Dockerfile";    Port = 8082 }
    @{ Name = "vet-service";    App = $VetApp;   Dockerfile = "petclinic-vet-service/Dockerfile";    Port = 8084 }
    @{ Name = "visit-service";  App = $VisitApp; Dockerfile = "petclinic-visit-service/Dockerfile";  Port = 8083 }
)

foreach ($svc in $Services) {
    $ImageTag = "$AcrServer/$($svc.Name):$Tag"
    Invoke-Step "Build & push $($svc.Name) → $ImageTag" {
        Push-Location $MsvcRoot
        docker build -t $ImageTag -f $svc.Dockerfile .
        docker push $ImageTag
        Pop-Location
    }
}

# ── 8. Update container apps with real images and correct ports ─────────────────
foreach ($svc in $Services) {
    $ImageTag = "$AcrServer/$($svc.Name):$Tag"
    Invoke-Step "Update '$($svc.App)' → image: $ImageTag, port: $($svc.Port)" {
        az containerapp update `
            --name $svc.App `
            --resource-group $ResourceGroup `
            --image $ImageTag `
            --output none

        az containerapp ingress update `
            --name $svc.App `
            --resource-group $ResourceGroup `
            --target-port $svc.Port `
            --output none
    }
}

# ── 9. Service Connector: link each backend app to its SQL database ─────────────
$DbConnections = @(
    @{ App = $OwnerApp; Db = "ownerdb"; Conn = "ownerdb-conn" }
    @{ App = $PetApp;   Db = "petdb";   Conn = "petdb-conn"   }
    @{ App = $VetApp;   Db = "vetdb";   Conn = "vetdb-conn"   }
    @{ App = $VisitApp; Db = "visitdb"; Conn = "visitdb-conn" }
)

foreach ($c in $DbConnections) {
    Invoke-Step "Service Connector: $($c.App) → $($c.Db)" {
        az containerapp connection create sql `
            --connection $c.Conn `
            --resource-group $ResourceGroup `
            --name $c.App `
            --tg $ResourceGroup `
            --server $SqlServerName `
            --database $c.Db `
            --client-type springBoot `
            --user-identity client-id=$MiClientId subs-id=$SubsId `
            -y

        Write-Host "`n--- Connection env vars for $($c.App) ---"
        az containerapp connection show `
            --resource-group $ResourceGroup `
            --name $c.App `
            --connection $c.Conn `
            --query configurations `
            -o json
    }
}

# ── 10. Patch DATASOURCE_URL env vars (Service Connector uses SPRING_* prefix) ──
# Service Connector for springBoot sets SPRING_DATASOURCE_URL;
# our apps read DATASOURCE_URL. Map them explicitly here.
foreach ($c in $DbConnections) {
    Invoke-Step "Patch DATASOURCE_URL env var for $($c.App)" {
        # Retrieve the JDBC URL that Service Connector injected
        $ConnJson = az containerapp connection show `
            --resource-group $ResourceGroup `
            --name $c.App `
            --connection $c.Conn `
            --query configurations `
            -o json | ConvertFrom-Json

        $SpringUrl = ($ConnJson | Where-Object { $_.name -like "SPRING_DATASOURCE_URL" }).value
        if (-not $SpringUrl) {
            $SpringUrl = ($ConnJson | Where-Object { $_.name -like "*URL*" -or $_.name -like "*CONNECTION*" }).value | Select-Object -First 1
        }

        if ($SpringUrl) {
            az containerapp update `
                --name $c.App `
                --resource-group $ResourceGroup `
                --set-env-vars "DATASOURCE_URL=$SpringUrl" `
                --set-env-vars "DATASOURCE_DRIVER=com.microsoft.sqlserver.jdbc.SQLServerDriver" `
                --output none
            Write-Host "  Set DATASOURCE_URL=$SpringUrl"
        } else {
            Write-Warning "  Could not find URL in Service Connector output for $($c.App). Check manually."
        }
    }
}

# ── 11. Check app logs ──────────────────────────────────────────────────────────
Write-Host "`n==> Waiting 30s for apps to stabilize..." -ForegroundColor Cyan
Start-Sleep -Seconds 30

foreach ($svc in $Services) {
    Write-Host "`n--- Logs: $($svc.App) ---" -ForegroundColor Yellow
    az containerapp logs show `
        --name $svc.App `
        --resource-group $ResourceGroup `
        --tail 20 `
        --output table 2>$null
}

# ── 12. Print public URL ────────────────────────────────────────────────────────
$GwFqdn = az containerapp show `
    --name $GwApp `
    --resource-group $ResourceGroup `
    --query properties.configuration.ingress.fqdn `
    -o tsv

Write-Host "`n======================================================" -ForegroundColor Green
Write-Host " Deployment complete!" -ForegroundColor Green
Write-Host " API Gateway URL: https://$GwFqdn" -ForegroundColor Green
Write-Host " Backend services: internal-only (no public ports)" -ForegroundColor Green
Write-Host "======================================================`n" -ForegroundColor Green
