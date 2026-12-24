param(
    [Parameter(Mandatory = $true)]
    [string]$JobName
)

# APPLICATION PATH

$AppFolder = $PSScriptRoot
$JsonFile = Join-Path $AppFolder "backupjobs.json"
$LogFolder = Join-Path $AppFolder "Logs"

# LOAD AND VALIDATE JOB

try
{
    if (-not (Test-Path -LiteralPath $JsonFile -PathType Leaf))
    {
        throw "backupjobs.json not found."
    }

    $Jobs = @(
        Get-Content -LiteralPath $JsonFile -Raw -ErrorAction Stop |
            ConvertFrom-Json -ErrorAction Stop
    )

    $MatchingJobs = @(
        $Jobs | Where-Object {
            $_.JobName -eq $JobName
        }
    )

    if ($MatchingJobs.Count -ne 1)
    {
        throw "Backup job not found or duplicated: $JobName"
    }

    $Job = $MatchingJobs[0]

    $ValidTypes = @(
        "Standard Backup",
        "Mirror Backup",
        "Versioned Backup"
    )

    if ($Job.Type -notin $ValidTypes)
    {
        throw "Unsupported backup type: $($Job.Type)"
    }

    $Source = [string]$Job.Source
    $Destination = [string]$Job.Destination

    if (-not (Test-Path -LiteralPath $Source -PathType Container))
    {
        throw "Source folder not found: $Source"
    }

    if ([string]::IsNullOrWhiteSpace($Destination))
    {
        throw "Destination folder is empty."
    }

    # VALIDATE SOURCE AND DESTINATION

    $SourcePath = [System.IO.Path]::GetFullPath($Source).TrimEnd('\')
    $DestPath = [System.IO.Path]::GetFullPath($Destination).TrimEnd('\')

    if (
        $SourcePath -eq $DestPath -or
        $DestPath.StartsWith(
            $SourcePath + '\',
            [System.StringComparison]::OrdinalIgnoreCase
        ) -or
        $SourcePath.StartsWith(
            $DestPath + '\',
            [System.StringComparison]::OrdinalIgnoreCase
        )
    )
    {
        throw "Source and destination folders must not overlap."
    }

    # CREATE LOG FOLDER

    New-Item `
        -ItemType Directory `
        -Path $LogFolder `
        -Force `
        -ErrorAction Stop | Out-Null

    $SafeName = $JobName -replace '[^a-zA-Z0-9_-]', '_'
    $Timestamp = Get-Date -Format "yyyyMMdd_HHmm"
    $LogFile = Join-Path $LogFolder "$SafeName`_$Timestamp.log"

    # STANDARD BACKUP

    if ($Job.Type -eq "Standard Backup")
    {
        $Arguments = @(
            $Source
            $Destination
            "/E"
            "/R:2"
            "/W:3"
            "/COPY:DAT"
            "/DCOPY:DAT"
            "/LOG:$LogFile"
        )

        & robocopy.exe @Arguments

        if ($LASTEXITCODE -ge 8)
        {
            throw "Standard Backup failed. Robocopy code: $LASTEXITCODE"
        }
    }

    # MIRROR BACKUP

    elseif ($Job.Type -eq "Mirror Backup")
    {
        $Arguments = @(
            $Source
            $Destination
            "/MIR"
            "/R:2"
            "/W:3"
            "/COPY:DAT"
            "/DCOPY:DAT"
            "/LOG:$LogFile"
        )

        & robocopy.exe @Arguments

        if ($LASTEXITCODE -ge 8)
        {
            throw "Mirror Backup failed. Robocopy code: $LASTEXITCODE"
        }
    }

    # VERSIONED BACKUP

    elseif ($Job.Type -eq "Versioned Backup")
    {
        # VALIDATE RETENTION DAYS

        if ($null -eq $Job.RetentionDays)
        {
            throw "RetentionDays is missing for job: $JobName"
        }

        $RetentionDays = 0

        if (-not [int]::TryParse(
            [string]$Job.RetentionDays,
            [ref]$RetentionDays
        ))
        {
            throw "Invalid RetentionDays for job: $JobName"
        }

        if ($RetentionDays -lt 0 -or $RetentionDays -gt 365)
        {
            throw "RetentionDays must be between 0 and 365."
        }

        # FIND PORTABLE 7-ZIP

        $SevenZip = Join-Path $AppFolder "7z.exe"
        $SevenZipDLL = Join-Path $AppFolder "7z.dll"

        if (-not (Test-Path -LiteralPath $SevenZip -PathType Leaf))
        {
            throw "7z.exe not found."
        }

        if (-not (Test-Path -LiteralPath $SevenZipDLL -PathType Leaf))
        {
            throw "7z.dll not found."
        }

        # CREATE DESTINATION FOLDER

        New-Item `
            -ItemType Directory `
            -Path $Destination `
            -Force `
            -ErrorAction Stop | Out-Null

        # CREATE UNIQUE ZIP FILENAME

        $BaseName = "$SafeName`_$Timestamp"
        $ZipFile = Join-Path $Destination "$BaseName.zip"

        $Counter = 1

        while (Test-Path -LiteralPath $ZipFile)
        {
            $ZipFile = Join-Path $Destination "$BaseName`_$Counter.zip"
            $Counter++
        }

        # CREATE ZIP ARCHIVE

        Push-Location -LiteralPath $Source

        try
        {
            & $SevenZip a `
                -tzip `
                -mx=5 `
                $ZipFile `
                ".\*" 2>&1 |
                Out-File -FilePath $LogFile -Encoding UTF8

            $ZipResult = $LASTEXITCODE
        }
        finally
        {
            Pop-Location
        }

        if ($ZipResult -ne 0)
        {
            throw "ZIP creation failed. Code: $ZipResult"
        }

        # VERIFY ZIP ARCHIVE

        & $SevenZip t $ZipFile 2>&1 |
            Out-File -FilePath $LogFile -Append -Encoding UTF8

        $VerifyResult = $LASTEXITCODE

        if ($VerifyResult -ne 0)
        {
            throw "ZIP verification failed: $ZipFile"
        }

        # RETENTION CLEANUP

        if ($RetentionDays -eq 0)
        {
            Add-Content -Path $LogFile `
                -Value "Retention: Forever. No ZIP files deleted."
        }
        else
        {
            $CutoffDate = (Get-Date).AddDays(-$RetentionDays)

            $Pattern = '^' +
                [regex]::Escape($SafeName) +
                '_(\d{8}_\d{4})(?:_\d+)?\.zip$'

            $BackupFiles = @(
                Get-ChildItem `
                    -LiteralPath $Destination `
                    -File `
                    -Filter "*.zip" `
                    -ErrorAction Stop
            )

            $DeletedCount = 0

            foreach ($File in $BackupFiles)
            {
                if ($File.FullName -eq $ZipFile)
                {
                    continue
                }

                if ($File.Name -notmatch $Pattern)
                {
                    continue
                }

                $BackupDate = [datetime]::MinValue

                $ValidDate = [datetime]::TryParseExact(
                    $Matches[1],
                    "yyyyMMdd_HHmm",
                    [System.Globalization.CultureInfo]::InvariantCulture,
                    [System.Globalization.DateTimeStyles]::None,
                    [ref]$BackupDate
                )

                if (-not $ValidDate)
                {
                    continue
                }

                if ($BackupDate -lt $CutoffDate)
                {
                    Remove-Item `
                        -LiteralPath $File.FullName `
                        -ErrorAction Stop

                    Add-Content -Path $LogFile `
                        -Value "Deleted old backup: $($File.Name)"

                    $DeletedCount++
                }
            }

            Add-Content -Path $LogFile `
                -Value "Retention cleanup completed. Deleted: $DeletedCount"
        }
    }

    # BACKUP COMPLETED

    Write-Host "Backup completed successfully."
    Write-Host "Job: $JobName"
    Write-Host "Type: $($Job.Type)"
    Write-Host "Log: $LogFile"

    exit 0
}
catch
{
    try
    {
        New-Item `
            -ItemType Directory `
            -Path $LogFolder `
            -Force `
            -ErrorAction Stop | Out-Null

        $ErrorLog = Join-Path $LogFolder "BackupErrors.log"

        "$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss') - $JobName - $($_.Exception.Message)" |
            Add-Content -Path $ErrorLog -ErrorAction Stop
    }
    catch
    {
        Write-Warning "Could not write backup error log."
    }

    Write-Error $_.Exception.Message
    exit 1
}
