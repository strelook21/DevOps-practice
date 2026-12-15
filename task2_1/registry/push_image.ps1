<#
.SYNOPSIS
Tags a local image and pushes it to the specified registry.

.EXAMPLE
.\push-image.ps1 -Registry docker.io -Repository myteam/spring-guide-demo
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory)]
    [ValidateNotNullOrEmpty()]
    [string]$Registry,

    [Parameter(Mandatory)]
    [ValidateNotNullOrEmpty()]
    [string]$Repository,

    [ValidateNotNullOrEmpty()]
    [string]$Tag = '1.0.0',

    [ValidateNotNullOrEmpty()]
    [string]$SourceImage = 'spring-guide-demo:1.0.0'
)

$ErrorActionPreference = 'Stop'

if ($Registry -match '[/\s@]' -or ($Registry -ne 'localhost' -and $Registry -notmatch '[.:]')) {
    throw "Use a registry hostname with an optional port."
}

$docker = (Get-Command docker -CommandType Application -ErrorAction Stop | Select-Object -First 1).Source
$targetImage = "$Registry/${Repository}:$Tag"

& $docker image inspect --format '{{.Id}}' -- $SourceImage | Out-Null
if ($LASTEXITCODE -ne 0) {
    throw "Build or load the local image '$SourceImage' before pushing."
}

& $docker image tag -- $SourceImage $targetImage
if ($LASTEXITCODE -ne 0) {
    throw "Could not tag '$SourceImage' as '$targetImage'."
}

& $docker image push -- $targetImage
if ($LASTEXITCODE -ne 0) {
    throw "Could not push '$targetImage'. Check registry access and permissions."
}

Write-Output "Pushed $targetImage"
